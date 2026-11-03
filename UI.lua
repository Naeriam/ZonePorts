local _, ns = ...
local L = ns.L

local ROW_H = 22
local INDENT = 14
local PLUS = "Interface\\Buttons\\UI-PlusButton-Up"
local MINUS = "Interface\\Buttons\\UI-MinusButton-Up"
local GREEN = "|cff33ff33"
local GREY = "|cff888888"

-------------------------------------------------------
-- Entry button (secure, shared with the world map panel)
-------------------------------------------------------
local function EntryOnEnter(self)
    local e = self.entry
    if not e then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if e.kind == "toy" then
        GameTooltip:SetToyByItemID(e.id)
    elseif e.kind == "item" then
        GameTooltip:SetItemByID(e.id)
    else
        GameTooltip:SetSpellByID(e.id)
    end
    GameTooltip:AddLine(" ")
    if e.zoneName then
        GameTooltip:AddLine(e.contName .. " > " .. e.zoneName, 0.4, 0.8, 1)
        if e.learned then GameTooltip:AddLine(L.LEARNED, 0.6, 0.6, 0.6) end
    elseif not e.dyn then
        GameTooltip:AddLine(L.UNKNOWN_TIP, 1, 0.82, 0.2, true)
    end
    if e.kind == "item" and e.equippable and not e.inBank and not C_Item.IsEquippedItem(e.id) then
        GameTooltip:AddLine(L.EQUIP_FIRST, 1, 0.82, 0.2, true)
    end
    GameTooltip:AddLine(L.LEFT_CLICK, 0.7, 0.7, 0.7)
    if not self.isRandom then GameTooltip:AddLine(L.RIGHT_CLICK, 0.7, 0.7, 0.7) end
    GameTooltip:Show()
end

local function EntryPreClick(self, button)
    if InCombatLockdown() or button ~= "LeftButton" then return end
    local e = self.entry
    if e and e.kind == "item" and e.equippable and not e.inBank and not C_Item.IsEquippedItem(e.id) then
        if ns:SnapshotGear(e.id) then ns.Print(L.EQUIPPING:format(e.name)) end
    end
end

local function EntryOnClick(self, button, down)
    if down or InCombatLockdown() then return end
    if button == "RightButton" and self.entry and not self.isRandom then
        local key = self.entry.key
        ns.db.favorites[key] = (not ns.db.favorites[key]) or nil
        ns:Refresh()
    end
end

function ns.CreateEntryButton(parent)
    local b = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
    b:SetHeight(ROW_H)
    b:RegisterForClicks("AnyUp", "AnyDown")

    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetSize(18, 18)
    b.icon:SetPoint("LEFT", 2, 0)

    b.cd = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    b.cd:SetPoint("RIGHT", -4, 0)

    b.star = b:CreateTexture(nil, "OVERLAY")
    b.star:SetSize(14, 14)
    b.star:SetPoint("RIGHT", b.cd, "LEFT", -2, 0)
    b.star:SetAtlas("PetJournal-FavoritesIcon")

    b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    b.text:SetPoint("LEFT", b.icon, "RIGHT", 6, 0)
    b.text:SetPoint("RIGHT", b.star, "LEFT", -4, 0)
    b.text:SetJustifyH("LEFT")
    b.text:SetWordWrap(false)

    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.12)

    b:SetScript("OnEnter", EntryOnEnter)
    b:SetScript("OnLeave", GameTooltip_Hide)
    b:HookScript("PreClick", EntryPreClick)
    b:HookScript("OnClick", EntryOnClick)
    return b
end

-- Only call out of combat
function ns.SetEntryButton(b, e, showZone, isRandom)
    b.entry, b.isRandom = e, isRandom
    b.icon:SetTexture(e.icon)
    b.icon:SetDesaturated(e.inBank and true or false)

    local label = isRandom and L.RANDOM_HEARTH or e.name
    local extras = {}
    if showZone and e.zoneName then extras[#extras + 1] = e.zoneName end
    if e.random then extras[#extras + 1] = L.RANDOM_SPOT end
    if e.portal then extras[#extras + 1] = L.PORTAL end
    if e.inBank then extras[#extras + 1] = L.IN_BANK end
    if #extras > 0 then label = label .. " " .. GREY .. "(" .. table.concat(extras, ", ") .. ")|r" end
    if e.inBank then
        label = GREY .. label .. "|r"
    elseif e.maps and ns.currentZone and ns.Contains(e.maps, ns.currentZone) then
        label = GREEN .. label .. "|r"
    end
    b.text:SetText(label)
    b.star:SetShown(not isRandom and ns.db.favorites[e.key] and true or false)

    b:SetAttribute("type1", nil)
    b:SetAttribute("toy", nil)
    b:SetAttribute("item", nil)
    b:SetAttribute("spell", nil)
    if e.inBank then return end
    if e.kind == "toy" then
        b:SetAttribute("type1", "toy")
        b:SetAttribute("toy", e.id)
    elseif e.kind == "item" then
        b:SetAttribute("type1", "item")
        b:SetAttribute("item", "item:" .. e.id)
    else
        b:SetAttribute("type1", "spell")
        b:SetAttribute("spell", C_Spell.GetSpellName(e.id) or e.id)
    end
end

function ns.UpdateEntryCooldown(b)
    local e = b.entry
    local left = e and not e.inBank and ns.GetCooldown(e)
    b.cd:SetText(left and ns.FormatTime(left) or "")
end

-------------------------------------------------------
-- Build the tree: favorites, home, variable, continents
-- (zones inside), and teleports still to discover
-------------------------------------------------------
local function ByName(a, b) return a.name < b.name end

local function EntrySort(a, b)
    if (a.portal or false) ~= (b.portal or false) then return not a.portal end
    return a.name < b.name
end

local function BuildRows(filter)
    local db = ns.db
    local rows = {}
    local f = filter and filter ~= "" and filter:lower() or nil

    local function has(s) return s and s:lower():find(f, 1, true) end
    local function match(e)
        return not f or has(e.name) or has(e.zoneName) or has(e.contName)
    end
    local function header(id, text, count, level, default)
        local open
        if f then open = true
        elseif db.open[id] == nil then open = default
        else open = db.open[id] end
        rows[#rows + 1] = { header = true, id = id, text = text, count = count, level = level, open = open }
        return open
    end
    local function entry(e, level, showZone, isRandom)
        rows[#rows + 1] = { entry = e, level = level, showZone = showZone, isRandom = isRandom }
    end

    local here = ns.currentZone
    local hereCont = here and ns.ContinentOf(here)

    local favs, home, cosmetic, any, unknown, conts = {}, {}, {}, {}, {}, {}
    for _, e in ipairs(ns.entries) do
        if match(e) then
            if db.favorites[e.key] then favs[#favs + 1] = e end
            if e.dyn == ns.HOME then
                if e.cosmetic then cosmetic[#cosmetic + 1] = e else home[#home + 1] = e end
            elseif e.dyn == ns.ANY then
                any[#any + 1] = e
            elseif e.map then
                -- Multi-destination teleports show up in every zone they reach
                for _, m in ipairs(e.maps) do
                    local cid = ns.ContinentOf(m) or m
                    local c = conts[cid]
                    if not c then
                        local ci = ns.MapInfo(cid)
                        c = { id = cid, name = ci and ci.name or L.OTHER, zones = {}, n = 0 }
                        conts[cid] = c
                    end
                    local z = c.zones[m]
                    if not z then
                        z = { id = m, name = ns.MapInfo(m).name, list = {} }
                        c.zones[m] = z
                    end
                    z.list[#z.list + 1] = e
                    c.n = c.n + 1
                end
            else
                unknown[#unknown + 1] = e
            end
        end
    end

    if #favs > 0 then
        table.sort(favs, ByName)
        if header("fav", L.FAVORITES, #favs, 0, true) then
            for _, e in ipairs(favs) do entry(e, 1, true) end
        end
    end

    if #home + #cosmetic > 0 then
        local bind = GetBindLocation()
        local title = bind and bind ~= "" and L.HOME:format(bind) or L.HOME_UNKNOWN
        if header("home", title, #home + #cosmetic, 0, true) then
            if db.randomHearth and not f then
                -- Chosen once per opening; pick again only if it is gone
                local pick = ns.randomHearth and ns.byKey[ns.randomHearth.key]
                if not pick or pick.inBank then pick = ns:PickRandomHearth() end
                if pick then entry(pick, 1, false, true) end
            end
            table.sort(home, ByName)
            for _, e in ipairs(home) do entry(e, 1) end
            if #cosmetic > 0 then
                table.sort(cosmetic, ByName)
                if header("cosmetic", L.COSMETIC, #cosmetic, 1, false) then
                    for _, e in ipairs(cosmetic) do entry(e, 2) end
                end
            end
        end
    end

    if #any > 0 then
        table.sort(any, ByName)
        if header("any", L.ANYWHERE, #any, 0, true) then
            for _, e in ipairs(any) do entry(e, 1) end
        end
    end

    local order = {}
    for i, id in ipairs(ns.CONTINENT_ORDER) do order[id] = i end
    local clist = {}
    for _, c in pairs(conts) do clist[#clist + 1] = c end
    table.sort(clist, function(a, b)
        local oa, ob = order[a.id] or 1000, order[b.id] or 1000
        if oa ~= ob then return oa < ob end
        return a.name < b.name
    end)
    for _, c in ipairs(clist) do
        local isHere = c.id == hereCont
        local text = isHere and (GREEN .. c.name .. "|r") or c.name
        if header("c" .. c.id, text, c.n, 0, isHere) then
            local zones = {}
            for _, z in pairs(c.zones) do zones[#zones + 1] = z end
            table.sort(zones, ByName)
            for _, z in ipairs(zones) do
                local ztext = z.id == here and (GREEN .. z.name .. " <|r") or z.name
                if header("z" .. z.id, ztext, #z.list, 1, true) then
                    table.sort(z.list, EntrySort)
                    for _, e in ipairs(z.list) do entry(e, 2) end
                end
            end
        end
    end

    if #unknown > 0 then
        table.sort(unknown, ByName)
        if header("unknown", L.UNKNOWN, #unknown, 0, true) then
            for _, e in ipairs(unknown) do entry(e, 1) end
        end
    end
    return rows
end

-------------------------------------------------------
-- Main window
-------------------------------------------------------
local frame, scroll, content, search, hereText, emptyText, ticker
local headerPool, entryPool = {}, {}

local function HeaderOnClick(self)
    if InCombatLockdown() then return end
    ns.db.open[self.hid] = not self.isOpen
    ns.UI_Update()
end

local function CreateHeader(parent)
    local h = CreateFrame("Button", nil, parent)
    h:SetHeight(ROW_H)
    h.toggle = h:CreateTexture(nil, "ARTWORK")
    h.toggle:SetSize(14, 14)
    h.toggle:SetPoint("LEFT", 2, 0)
    h.text = h:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    h.text:SetPoint("LEFT", h.toggle, "RIGHT", 4, 0)
    h.text:SetPoint("RIGHT", -4, 0)
    h.text:SetJustifyH("LEFT")
    h.text:SetWordWrap(false)
    local hl = h:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 0.82, 0, 0.08)
    h:SetScript("OnClick", HeaderOnClick)
    return h
end

local function Render(rows)
    for _, h in ipairs(headerPool) do h:Hide() end
    for _, b in ipairs(entryPool) do b:Hide() b.entry = nil end
    local width = scroll:GetWidth()
    content:SetWidth(width)
    local nh, ne = 0, 0
    for i, r in ipairs(rows) do
        local w
        if r.header then
            nh = nh + 1
            w = headerPool[nh] or CreateHeader(content)
            headerPool[nh] = w
            w.hid, w.isOpen = r.id, r.open
            w.toggle:SetTexture(r.open and MINUS or PLUS)
            w.text:SetFontObject(r.level == 0 and "GameFontNormalLarge" or "GameFontNormal")
            w.text:SetText(r.text .. " " .. GREY .. "(" .. r.count .. ")|r")
        else
            ne = ne + 1
            w = entryPool[ne] or ns.CreateEntryButton(content)
            entryPool[ne] = w
            ns.SetEntryButton(w, r.entry, r.showZone, r.isRandom)
            ns.UpdateEntryCooldown(w)
        end
        local indent = r.level * INDENT
        w:ClearAllPoints()
        w:SetPoint("TOPLEFT", content, "TOPLEFT", indent, -(i - 1) * ROW_H)
        w:SetWidth(width - indent)
        w:Show()
    end
    content:SetHeight(math.max(1, #rows * ROW_H))

    if #rows == 0 then
        emptyText:SetText(search:GetText() ~= "" and L.NO_MATCH or L.NONE)
        emptyText:Show()
    else
        emptyText:Hide()
    end
end

local function UpdateCooldowns()
    for _, b in ipairs(entryPool) do
        if b:IsShown() then ns.UpdateEntryCooldown(b) end
    end
end

local function CreateMainFrame()
    frame = CreateFrame("Frame", "ZonePortsFrame", UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(360, 560)
    local pos = ns.db.pos
    if pos then
        frame:SetPoint(pos.point, UIParent, pos.rel, pos.x, pos.y)
    else
        frame:SetPoint("CENTER")
    end
    frame:SetFrameStrata("HIGH")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, rel, x, y = self:GetPoint()
        ns.db.pos = { point = point, rel = rel, x = x, y = y }
    end)
    frame:Hide()
    tinsert(UISpecialFrames, frame:GetName()) -- Close with ESC
    frame.TitleText:SetText("Zone |cFF66CCFFPorts|r")

    search = CreateFrame("EditBox", nil, frame, "SearchBoxTemplate")
    search:SetSize(250, 20)
    search:SetPoint("TOPLEFT", 16, -30)
    search:SetAutoFocus(false)
    search.Instructions:SetText(L.SEARCH)
    search:HookScript("OnTextChanged", function() ns.UI_Update() end)

    local gear = CreateFrame("Button", nil, frame)
    gear:SetSize(20, 20)
    gear:SetPoint("LEFT", search, "RIGHT", 12, 0)
    gear:SetNormalTexture("Interface\\Buttons\\UI-OptionsButton")
    gear:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    gear:SetScript("OnClick", function() if ns.Options_Toggle then ns.Options_Toggle() end end)
    gear:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L.OPTIONS)
        GameTooltip:Show()
    end)
    gear:SetScript("OnLeave", GameTooltip_Hide)

    hereText = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hereText:SetPoint("TOPLEFT", search, "BOTTOMLEFT", -4, -6)
    hereText:SetPoint("RIGHT", -16, 0)
    hereText:SetJustifyH("LEFT")

    scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 10, -76)
    scroll:SetPoint("BOTTOMRIGHT", -30, 10)
    content = CreateFrame("Frame", nil, scroll)
    content:SetSize(1, 1)
    scroll:SetScrollChild(content)

    emptyText = frame:CreateFontString(nil, "ARTWORK", "GameFontDisable")
    emptyText:SetPoint("TOP", scroll, "TOP", 0, -20)
    emptyText:Hide()

    frame:SetScript("OnShow", function()
        ns.randomHearth = nil -- a new random hearthstone each time the window opens
        ns:Scan()
        ns.UI_Update()
        ticker = C_Timer.NewTicker(1, UpdateCooldowns)
    end)
    frame:SetScript("OnHide", function()
        if ticker then ticker:Cancel() ticker = nil end
    end)
end

function ns.UI_Update()
    if not frame or not frame:IsShown() or InCombatLockdown() then return end
    ns.currentZone = ns.PlayerZone()
    local info = ns.MapInfo(ns.currentZone)
    hereText:SetText(info and L.YOU_ARE_IN:format(GREEN .. info.name .. "|r") or "")
    Render(BuildRows(search:GetText()))
end

function ns.UI_Toggle()
    if InCombatLockdown() then return end
    if not frame then CreateMainFrame() end
    frame:SetShown(not frame:IsShown())
end

function ns.UI_Hide()
    if frame and frame:IsShown() then frame:Hide() end
end
