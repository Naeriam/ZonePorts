local ADDON_NAME, ns = ...
local L = ns.L

-------------------------------------------------------
-- Defaults (stored in ZonePortsDB, shared by the account)
-------------------------------------------------------
local DEFAULTS = {
    showPortals  = true,  -- mage portals
    showBank     = true,  -- items in the bank, greyed out
    randomHearth = true,  -- "random hearthstone" row
    autoRestore  = true,  -- re-equip previous gear after teleporting
    learn        = true,  -- learn destinations in game
    mapPanel     = true,  -- panel on the world map
    mapCollapsed = false, -- world map panel minimized to its title bar
    -- mapPos = { x, y }: offset from the map's bottom right corner (nil = default)
    minimap      = { hide = false, angle = 200 },
    favorites    = {},    -- [key] = true
    learned      = {},    -- [key] = uiMapID (or list of uiMapIDs)
    detected     = {},    -- [key] = true: found by description, not in Data.lua
    open         = {},    -- [headerID] = true/false (collapsed state)
}

local db
ns.entries = {}   -- teleports the player owns (rebuilt by Scan)
ns.byKey = {}     -- key -> entry
local spellToKey = {}  -- spellID cast by the entry -> key (to learn destinations)
local dataSpells = {}  -- spell IDs present in Data.lua
local dataItems = {}   -- item/toy IDs present in Data.lua
ns.autoFound = {}      -- itemID -> { kind, home } found by description
local waitingItems, waitingSpells = {}, {} -- data the game is still loading

local function Print(msg)
    print("|cFF66CCFF[ZonePorts]|r " .. msg)
end
ns.Print = Print

local function IsSecret(v)
    return issecretvalue and issecretvalue(v)
end

local function CopyDefaults(src, dst)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

-------------------------------------------------------
-- Map helpers
-------------------------------------------------------
local mapInfoCache = {}

function ns.MapInfo(id)
    if type(id) ~= "number" then return nil end
    local info = mapInfoCache[id]
    if info == nil then
        info = C_Map.GetMapInfo(id) or false
        mapInfoCache[id] = info
    end
    return info or nil
end

-- Continent uiMapID that contains this map (nil if none)
function ns.ContinentOf(mapID)
    local info, guard = ns.MapInfo(mapID), 0
    while info and guard < 20 do
        if info.mapType == Enum.UIMapType.Continent then return info.mapID end
        if info.mapType <= Enum.UIMapType.World or not info.parentMapID or info.parentMapID == 0 then
            return nil
        end
        info, guard = ns.MapInfo(info.parentMapID), guard + 1
    end
end

-- Climb from sub-zones, dungeons and floors to the zone level
function ns.ZoneOf(mapID)
    local info, guard = ns.MapInfo(mapID), 0
    while info and info.mapType > Enum.UIMapType.Zone and info.parentMapID and info.parentMapID ~= 0 and guard < 20 do
        local parent = ns.MapInfo(info.parentMapID)
        if not parent or parent.mapType < Enum.UIMapType.Continent then break end
        info, guard = parent, guard + 1
    end
    return info and info.mapID
end

-- Is mapID inside areaID (or the same map)?
function ns.IsInside(mapID, areaID)
    local info, guard = ns.MapInfo(mapID), 0
    while info and guard < 20 do
        if info.mapID == areaID then return true end
        if not info.parentMapID or info.parentMapID == 0 then return false end
        info, guard = ns.MapInfo(info.parentMapID), guard + 1
    end
    return false
end

function ns.PlayerZone()
    local m = C_Map.GetBestMapForUnit("player")
    return m and ns.ZoneOf(m)
end

-- Destination written in Data.lua: a uiMapID, HOME/ANY, a list of uiMapIDs
-- (multi-destination) or nil. Faction tables are resolved here.
function ns.DataMap(d)
    local map = d.map
    if type(map) == "table" and (map.Alliance or map.Horde) then
        map = map[UnitFactionGroup("player")]
    end
    return map
end

local function Contains(list, value)
    for _, v in ipairs(list) do
        if v == value then return true end
    end
    return false
end
ns.Contains = Contains

-------------------------------------------------------
-- Ownership helpers
-------------------------------------------------------
local function IsKnownSpell(id)
    if IsPlayerSpell and IsPlayerSpell(id) then return true end
    if C_SpellBook and C_SpellBook.IsSpellKnown and C_SpellBook.IsSpellKnown(id) then return true end
    if IsSpellKnown and IsSpellKnown(id) then return true end
    return false
end

local function ItemCounts(id)
    local bags = C_Item.GetItemCount(id, false, false, false, false) or 0
    local all = C_Item.GetItemCount(id, true, false, true, true) or bags
    return bags, all
end

local function EntryInfo(kind, id)
    if kind == "toy" then
        local _, name, icon = C_ToyBox.GetToyInfo(id)
        if not name then
            name, icon = C_Item.GetItemNameByID(id), icon or C_Item.GetItemIconByID(id)
        end
        return name, icon
    elseif kind == "item" then
        return C_Item.GetItemNameByID(id), C_Item.GetItemIconByID(id)
    else
        return C_Spell.GetSpellName(id), C_Spell.GetSpellTexture(id)
    end
end

-------------------------------------------------------
-- Scan: build the list of teleports the player owns
-------------------------------------------------------
local function AddEntry(d, auto)
    local kind = d.toy and "toy" or d.item and "item" or "spell"
    local id = d.toy or d.item or d.spell
    local key = kind .. ":" .. id
    if ns.byKey[key] then return end

    local owned, inBank, equipped, equippable
    if kind == "toy" then
        owned = PlayerHasToy(id) and C_ToyBox.IsToyUsable(id) ~= false
    elseif kind == "item" then
        local bags, all = ItemCounts(id)
        equipped = C_Item.IsEquippedItem(id)
        owned = bags > 0 or equipped
        if not owned and all > 0 and db.showBank then
            owned, inBank = true, true
        end
        local invType = C_Item.GetItemInventoryTypeByID(id)
        equippable = invType and invType > 0
    else
        owned = IsKnownSpell(id)
    end
    if not owned then return end
    if d.portal and not db.showPortals then return end

    local name, icon = EntryInfo(kind, id)
    local loading = false
    if not name then
        loading = true
        if kind ~= "spell" then C_Item.RequestLoadItemDataByID(id) end
        name = "#" .. id
    end

    -- Destinations: one map, several maps (multi-destination) or HOME/ANY
    local map = ns.DataMap(d)
    local dyn = (map == ns.HOME or map == ns.ANY) and map or nil
    local maps, learned = {}, nil
    if not dyn then
        local list = type(map) == "table" and { unpack(map) } or { map }
        learned = not d.portal and db.learned[key] or nil
        if learned then
            local extra = type(learned) == "table" and learned or { learned }
            if type(map) == "table" then
                for _, m in ipairs(extra) do list[#list + 1] = m end -- multi: add zones
            else
                list = extra -- single: what was learned wins
            end
        end
        for _, m in pairs(list) do
            if ns.MapInfo(m) then
                if d.random then m = ns.ContinentOf(m) or m end
                if not Contains(maps, m) then maps[#maps + 1] = m end
            end
        end
    end

    local e = {
        key = key, kind = kind, id = id, name = name, icon = icon or 134400,
        maps = maps, map = maps[1], dyn = dyn, portal = d.portal, random = d.random,
        inBank = inBank, equipped = equipped, equippable = equippable,
        cosmetic = (dyn == ns.HOME and kind == "toy"), auto = auto,
        learned = learned and true or nil, data = d,
    }
    if e.map then
        local names = {}
        for _, m in ipairs(maps) do names[#names + 1] = ns.MapInfo(m).name end
        e.zoneName = table.concat(names, ", ")
        e.continent = ns.ContinentOf(e.map) or e.map
        local ci = ns.MapInfo(e.continent)
        e.contName = ci and ci.name or L.OTHER
    end
    ns.entries[#ns.entries + 1] = e
    ns.byKey[key] = e

    local spellID = id
    if kind ~= "spell" then spellID = select(2, C_Item.GetItemSpell(id)) end
    if spellID then spellToKey[spellID] = key end
    return loading
end

-- Teleports Blizzard adds in spellbook flyouts (mage teleports, Hero's Path)
-- show up even before Data.lua knows them. A flyout counts as a teleport
-- flyout when at least one of its spells is already in Data.lua.
local function ScanFlyouts()
    if not (C_SpellBook and C_SpellBook.GetNumSpellBookSkillLines and GetFlyoutInfo) then return end
    local bank = Enum.SpellBookSpellBank.Player
    for line = 1, C_SpellBook.GetNumSpellBookSkillLines() do
        local info = C_SpellBook.GetSpellBookSkillLineInfo(line)
        if info and info.numSpellBookItems then
            for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
                local item = C_SpellBook.GetSpellBookItemInfo(slot, bank)
                if item and item.itemType == Enum.SpellBookItemType.Flyout then
                    local flyoutID = item.actionID
                    local _, _, numSlots, known = GetFlyoutInfo(flyoutID)
                    if known and numSlots then
                        local spells, isTeleport = {}, false
                        for s = 1, numSlots do
                            local spellID, _, isKnown = GetFlyoutSlotInfo(flyoutID, s)
                            if spellID then
                                if dataSpells[spellID] then isTeleport = true end
                                if isKnown then spells[#spells + 1] = spellID end
                            end
                        end
                        if isTeleport then
                            for _, spellID in ipairs(spells) do
                                if not dataSpells[spellID] then AddEntry({ spell = spellID }, true) end
                            end
                        end
                    end
                end
            end
        end
    end
end

-------------------------------------------------------
-- Auto-detection by description: any toy, bag item or
-- equipped item you own whose spell description talks
-- about teleporting shows up, even if Data.lua doesn't
-- know it yet (its destination is learned on first use).
-------------------------------------------------------
-- Lowercase, plain-text fragments of the game's own descriptions
local TELEPORT_WORDS = {
    enUS = { "teleport", "returns you", "recalls you", "to return to", "transports you", "whisked away to", "pickup to the nearest" },
    esES = { "teletransport", "te devuelve", "te lleva a", "te transporta", "para volver a", "para regresar a" },
    esMX = { "teletransport", "te devuelve", "te lleva a", "te transporta", "para volver a", "para regresar a" },
    deDE = { "teleportiert", "teleport", "bringt euch zurück", "zurückzukehren" },
    frFR = { "téléporte", "vous ramène", "vous renvoie", "vous transporte" },
    itIT = { "teletrasport", "ti riporta" },
    ptBR = { "teleporta", "leva você", "retorna você" },
    ruRU = { "телепорт", "переносит вас", "возвращает вас" },
    koKR = { "순간이동" },
    zhCN = { "传送" },
    zhTW = { "傳送" },
}
-- Hearthstone-like descriptions mention the innkeeper
local HOME_WORDS = {
    enUS = { "innkeeper" }, esES = { "posadero" }, esMX = { "posadero" }, deDE = { "gastwirt" },
    frFR = { "aubergiste" }, itIT = { "locandier" }, ptBR = { "estalajadeir" }, ruRU = { "трактирщик" },
    koKR = { "여관주인" }, zhCN = { "旅店老板" }, zhTW = { "旅店老闆" },
}
local locale = GetLocale()
local tpWords = TELEPORT_WORDS[locale] or TELEPORT_WORDS.enUS
local homeWords = HOME_WORDS[locale] or HOME_WORDS.enUS
local descCache = {}  -- spellID -> "tp" | "home" | false
local autoChecked = {} -- itemID -> true (already looked at this session)

local function HasAny(text, words)
    for _, w in ipairs(words) do
        if text:find(w, 1, true) then return true end
    end
    return false
end

-- nil = description not loaded yet (asked the game to load it)
local function Classify(spellID)
    local c = descCache[spellID]
    if c ~= nil then return c end
    local desc = C_Spell.GetSpellDescription(spellID)
    if not desc or desc == "" then
        if C_Spell.RequestLoadSpellData then C_Spell.RequestLoadSpellData(spellID) end
        waitingSpells[spellID] = true
        return nil
    end
    desc = desc:lower()
    local bind = GetBindLocation()
    if HasAny(desc, homeWords) or (bind and bind ~= "" and desc:find(bind:lower(), 1, true)) then
        c = "home"
    elseif HasAny(desc, tpWords) or HasAny(desc, TELEPORT_WORDS.enUS) then
        c = "tp"
    else
        c = false
    end
    descCache[spellID] = c
    return c
end
ns.Classify = Classify

local function CheckAuto(kind, itemID)
    if not itemID or autoChecked[itemID] or dataItems[itemID] or (ns.NOT_TELEPORT or {})[itemID] then return end
    if kind == "toy" and not PlayerHasToy(itemID) then
        autoChecked[itemID] = true -- re-checked when a new toy is learned
        return
    end
    local _, spellID = C_Item.GetItemSpell(itemID)
    if not spellID then
        if not C_Item.IsItemDataCachedByID(itemID) then
            waitingItems[itemID] = true
            C_Item.RequestLoadItemDataByID(itemID)
        else
            autoChecked[itemID] = true -- no use effect
        end
        return
    end
    local c = Classify(spellID)
    if c == nil then return end -- try again when the description loads
    autoChecked[itemID] = true
    if c then ns.autoFound[itemID] = { kind = kind, home = (c == "home") } end
end

local function ScanAuto()
    if not ns.TOY_IDS then return end
    for _, toyID in ipairs(ns.TOY_IDS) do CheckAuto("toy", toyID) end
    -- New toys after a patch (not in ToyList.lua yet), as far as the toy box filter shows them
    for i = 1, C_ToyBox.GetNumFilteredToys() do CheckAuto("toy", C_ToyBox.GetToyFromIndex(i)) end
    for bag = 0, NUM_TOTAL_EQUIPPED_BAG_SLOTS or 5 do
        for slot = 1, C_Container.GetContainerNumSlots(bag) do
            CheckAuto("item", C_Container.GetContainerItemID(bag, slot))
        end
    end
    for slot = 1, 19 do CheckAuto("item", GetInventoryItemID("player", slot)) end

    for itemID, found in pairs(ns.autoFound) do
        local d = { [found.kind] = itemID, map = found.home and ns.HOME or nil }
        AddEntry(d, true)
        db.detected[found.kind .. ":" .. itemID] = found.home and "HOME" or true
    end
end

-- A new toy or a bag change may bring new candidates
function ns:ResetAutoToys()
    for itemID in pairs(autoChecked) do
        if not ns.autoFound[itemID] then autoChecked[itemID] = nil end
    end
end

function ns:Scan()
    wipe(ns.entries)
    wipe(ns.byKey)
    wipe(spellToKey)
    local loading = false
    for _, d in ipairs(ns.DATA) do
        if AddEntry(d) then loading = true end
    end
    local ok, err = pcall(ScanFlyouts)
    if not ok then ns.flyoutError = err end
    ok, err = pcall(ScanAuto)
    if not ok then ns.autoError = err end
    ns.loadingItems = loading
end

-------------------------------------------------------
-- Refresh (debounced, never in combat)
-------------------------------------------------------
local refreshQueued, dirty = false, false

function ns:Refresh()
    if InCombatLockdown() then dirty = true return end
    dirty = false
    ns:Scan()
    if ns.UI_Update then ns.UI_Update() end
    if ns.MapPanel_Update then ns.MapPanel_Update() end
end

function ns:RequestRefresh(delay)
    if refreshQueued then return end
    refreshQueued = true
    C_Timer.After(delay or 0.3, function()
        refreshQueued = false
        ns:Refresh()
    end)
end

-------------------------------------------------------
-- Cooldowns
-------------------------------------------------------
function ns.GetCooldown(e)
    local start, duration
    if e.kind == "spell" then
        local cd = C_Spell.GetSpellCooldown(e.id)
        if cd then start, duration = cd.startTime, cd.duration end
    else
        start, duration = C_Container.GetItemCooldown(e.id)
    end
    if IsSecret(start) or IsSecret(duration) then return nil end
    if start and duration and start > 0 and duration > 1.5 then
        local left = start + duration - GetTime()
        if left > 0 then return left end
    end
end

function ns.FormatTime(sec)
    if sec >= 3600 then return string.format("%dh", math.ceil(sec / 3600)) end
    if sec >= 60 then return string.format("%dm", math.ceil(sec / 60)) end
    return string.format("%ds", math.ceil(sec))
end

-------------------------------------------------------
-- Random hearthstone
-------------------------------------------------------
function ns:PickRandomHearth()
    local pool = {}
    for _, e in ipairs(ns.entries) do
        if (e.cosmetic or e.key == "item:6948") and not e.inBank then pool[#pool + 1] = e end
    end
    ns.randomHearth = #pool > 1 and pool[math.random(#pool)] or nil
    return ns.randomHearth
end

-------------------------------------------------------
-- Equippable teleport items: remember the gear they
-- replace and put it back after teleporting
-------------------------------------------------------
local SLOTS_BY_INVTYPE = {
    [1] = { 1 }, [2] = { 2 }, [3] = { 3 }, [4] = { 4 }, [5] = { 5 }, [20] = { 5 },
    [6] = { 6 }, [7] = { 7 }, [8] = { 8 }, [9] = { 9 }, [10] = { 10 },
    [11] = { 11, 12 }, [12] = { 13, 14 }, [16] = { 15 }, [19] = { 19 },
    [13] = { 16, 17 }, [17] = { 16, 17 }, [21] = { 16 }, [22] = { 17 },
    [14] = { 17 }, [23] = { 17 }, [15] = { 16 },
}
local Equip = (C_Item and C_Item.EquipItemByName) or EquipItemByName
local restoreQueue = {} -- itemID -> { [slot] = { id, link } }
local restorePending = false

function ns:SnapshotGear(itemID)
    if restoreQueue[itemID] then return false end
    local slots = SLOTS_BY_INVTYPE[C_Item.GetItemInventoryTypeByID(itemID) or 0]
    if not slots then return false end
    local snap = {}
    for _, slot in ipairs(slots) do
        snap[slot] = { id = GetInventoryItemID("player", slot), link = GetInventoryItemLink("player", slot) }
    end
    restoreQueue[itemID] = snap
    return true
end

local function DoRestore(itemID)
    local snap = restoreQueue[itemID]
    if not snap then return end
    restoreQueue[itemID] = nil
    local delay = 0
    for slot, prev in pairs(snap) do
        local cur = GetInventoryItemID("player", slot)
        if prev.link and cur ~= prev.id and (cur == itemID or cur == nil) then
            C_Timer.After(delay, function()
                if not InCombatLockdown() then Equip(prev.link, slot) end
            end)
            delay = delay + 0.4
        end
    end
    if delay > 0 then Print(L.RESTORED) end
end

function ns:RestoreGear(itemID)
    if not db.autoRestore then restoreQueue[itemID] = nil return end
    if InCombatLockdown() then restorePending = true return end
    DoRestore(itemID)
end

function ns:RestoreAll()
    for itemID in pairs(restoreQueue) do DoRestore(itemID) end
end

-------------------------------------------------------
-- Learning destinations
-------------------------------------------------------
local pending -- { key, from, t }

local function CheckLanding(afterLoading)
    if not pending then return end
    if GetTime() - pending.t > 60 then pending = nil return end
    local here = ns.PlayerZone()
    if not here then return end
    if not afterLoading and here == pending.from then return end

    local p = pending
    pending = nil
    local e = ns.byKey[p.key]
    if not e then return end
    if e.kind == "item" then ns:RestoreGear(e.id) end
    if not db.learn or e.dyn or e.portal then return end

    local m, dataMap = here, ns.DataMap(e.data)
    local function norm(x)
        if e.random and type(x) == "number" then return ns.ContinentOf(x) or x end
        return x
    end
    m = norm(m)
    local info = ns.MapInfo(m)

    -- Multi-destination: remember extra zones it can take you to
    if type(dataMap) == "table" then
        for _, x in ipairs(dataMap) do
            if norm(x) == m then return end
        end
        local list = type(db.learned[e.key]) == "table" and db.learned[e.key] or {}
        if Contains(list, m) then return end
        list[#list + 1] = m
        db.learned[e.key] = list
        Print(L.LEARNED_MSG:format(e.name, info and info.name or m))
        ns:RequestRefresh()
        return
    end

    -- Single destination: only store what differs from Data.lua
    dataMap = norm(dataMap)
    local value = (m ~= dataMap) and m or nil
    if db.learned[e.key] ~= value then
        db.learned[e.key] = value
        if not e.map then Print(L.LEARNED_MSG:format(e.name, info and info.name or m)) end
        ns:RequestRefresh()
    end
end

local function OnSpellSucceeded(spellID)
    if IsSecret(spellID) then return end
    local key = spellToKey[spellID]
    if not key then return end
    pending = { key = key, from = ns.PlayerZone(), t = GetTime() }
    C_Timer.After(4, function() CheckLanding(false) end)
    C_Timer.After(12, function() CheckLanding(false) end)
end

-------------------------------------------------------
-- /zoneports check
-------------------------------------------------------
local function MapLabel(m)
    if type(m) == "table" then
        local parts = {}
        for _, x in ipairs(m) do parts[#parts + 1] = MapLabel(x) end
        return table.concat(parts, " / ")
    end
    local info = ns.MapInfo(m)
    return info and (info.name .. " (" .. m .. ")") or tostring(m)
end

function ns:Check()
    ns:Scan()
    Print(L.CHECK_HEADER)
    local problems = 0
    for _, d in ipairs(ns.DATA) do
        local maps = type(d.map) == "table" and d.map or { d.map }
        for _, m in pairs(maps) do
            if type(m) == "number" and not ns.MapInfo(m) then
                local kind = d.toy and "toy" or d.item and "item" or "spell"
                print(L.CHECK_BADMAP:format(m, kind .. ":" .. (d.toy or d.item or d.spell)))
                problems = problems + 1
            end
        end
    end
    for key, m in pairs(db.learned) do
        local e = ns.byKey[key]
        local dataMap = e and ns.DataMap(e.data)
        if dataMap ~= m then
            print(L.CHECK_LEARNED:format(e and e.name or key, dataMap and MapLabel(dataMap) or "-", MapLabel(m)))
            problems = problems + 1
        end
    end
    for _, e in ipairs(ns.entries) do
        if e.auto then
            print(L.CHECK_AUTO:format(e.name, e.key .. (e.dyn == ns.HOME and ", HOME" or "")))
            problems = problems + 1
        end
    end
    if problems == 0 then print(L.CHECK_OK) end
end

-------------------------------------------------------
-- Public toggles (key binding, compartment, slash)
-------------------------------------------------------
function ZonePorts_Toggle()
    if InCombatLockdown() then Print(L.COMBAT) return end
    if ns.UI_Toggle then ns.UI_Toggle() end
end

function ZonePorts_OnAddonCompartmentClick(_, button)
    if button == "RightButton" then
        if ns.Options_Toggle then ns.Options_Toggle() end
    else
        ZonePorts_Toggle()
    end
end

SLASH_ZONEPORTS1 = "/zoneports"
SLASH_ZONEPORTS2 = "/zp"
SlashCmdList.ZONEPORTS = function(msg)
    msg = strtrim((msg or ""):lower())
    if msg == "config" or msg == "options" then
        if ns.Options_Toggle then ns.Options_Toggle() end
    elseif msg == "check" then
        ns:Check()
    elseif msg == "restore" then
        ns:RestoreAll()
    elseif msg == "help" then
        Print(L.HELP)
    else
        ZonePorts_Toggle()
    end
end

-------------------------------------------------------
-- Events
-------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_LOGIN")
f:RegisterEvent("PLAYER_REGEN_DISABLED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")
f:RegisterEvent("SPELLS_CHANGED")
f:RegisterEvent("TOYS_UPDATED")
f:RegisterEvent("NEW_TOY_ADDED")
f:RegisterEvent("BAG_UPDATE_DELAYED")
f:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
f:RegisterEvent("HEARTHSTONE_BOUND")
f:RegisterEvent("ZONE_CHANGED_NEW_AREA")
f:RegisterEvent("ITEM_DATA_LOAD_RESULT")
f:RegisterEvent("SPELL_DATA_LOAD_RESULT")
f:RegisterEvent("LOADING_SCREEN_DISABLED")
f:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")

f:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON_NAME then return end
        ZonePortsDB = ZonePortsDB or {}
        CopyDefaults(DEFAULTS, ZonePortsDB)
        db = ZonePortsDB
        ns.db = db
        for _, d in ipairs(ns.DATA) do
            if d.spell then dataSpells[d.spell] = true end
            if d.toy or d.item then dataItems[d.toy or d.item] = true end
        end
        f:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        ns:Scan()
        if ns.Minimap_Init then ns.Minimap_Init() end
        if ns.MapPanel_Init then ns.MapPanel_Init() end
        Print(L.LOADED)
    elseif event == "PLAYER_REGEN_DISABLED" then
        -- Secure buttons can't be shown, hidden or changed in combat
        if ns.UI_Hide then ns.UI_Hide() end
        if ns.MapPanel_Hide then ns.MapPanel_Hide() end
    elseif event == "PLAYER_REGEN_ENABLED" then
        if restorePending then
            restorePending = false
            ns:RestoreAll()
        end
        if dirty then ns:RequestRefresh(0.5)
        elseif ns.MapPanel_Update then ns.MapPanel_Update() end
    elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
        local _, _, spellID = ...
        OnSpellSucceeded(spellID)
    elseif event == "LOADING_SCREEN_DISABLED" then
        C_Timer.After(1, function() CheckLanding(true) end)
        ns:RequestRefresh(1)
    elseif event == "ITEM_DATA_LOAD_RESULT" then
        local itemID = ...
        if (dataItems[itemID] and ns.loadingItems) or waitingItems[itemID] then
            waitingItems[itemID] = nil
            ns:RequestRefresh(0.5)
        end
    elseif event == "SPELL_DATA_LOAD_RESULT" then
        local spellID = ...
        if waitingSpells[spellID] then
            waitingSpells[spellID] = nil
            ns:RequestRefresh(0.5)
        end
    elseif event == "NEW_TOY_ADDED" or event == "HEARTHSTONE_BOUND" then
        if event == "HEARTHSTONE_BOUND" then wipe(descCache) end
        ns:ResetAutoToys()
        ns:RequestRefresh()
    else
        ns:RequestRefresh()
    end
end)
