local _, ns = ...
local L = ns.L

-------------------------------------------------------
-- World map panel: teleports whose destination is inside
-- the map being shown. Parented to UIParent (not to the
-- world map) so the Blizzard map is never tainted.
-------------------------------------------------------
local MAX_ROWS = 12
local ROW_H = 22
local WIDTH = 240
local panel, title, more, header, toggleIcon
local rows = {}

local function ShownMapID()
    return WorldMapFrame and WorldMapFrame:IsShown() and WorldMapFrame:GetMapID()
end

local function CreatePanel()
    panel = CreateFrame("Frame", "ZonePortsMapPanel", UIParent, "BackdropTemplate")
    panel:SetFrameStrata("DIALOG")
    panel:SetWidth(WIDTH)
    panel:SetBackdrop({
        bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    panel:SetBackdropColor(0, 0, 0, 0.85)
    panel:Hide()

    -- Title bar: click it (or the +/- icon) to minimize/expand
    header = CreateFrame("Button", nil, panel)
    header:SetPoint("TOPLEFT", 4, -4)
    header:SetPoint("TOPRIGHT", -4, -4)
    header:SetHeight(18)
    header:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")

    toggleIcon = header:CreateTexture(nil, "ARTWORK")
    toggleIcon:SetSize(14, 14)
    toggleIcon:SetPoint("LEFT", 4, 0)

    title = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", toggleIcon, "RIGHT", 4, 0)
    title:SetPoint("RIGHT", -4, 0)
    title:SetJustifyH("LEFT")

    header:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    header:SetScript("OnClick", function(_, button)
        if InCombatLockdown() then return end
        if button == "RightButton" then
            ns.db.mapPos = nil -- back to the default corner
        else
            ns.db.mapCollapsed = not ns.db.mapCollapsed
        end
        ns.MapPanel_Update()
    end)
    header:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns.db.mapCollapsed and L.MAP_EXPAND or L.MAP_MINIMIZE)
        GameTooltip:AddLine(L.MAP_DRAG, 0.7, 0.7, 0.7)
        GameTooltip:AddLine(L.MAP_RESET, 0.7, 0.7, 0.7)
        GameTooltip:Show()
    end)

    -- Drag the title bar to move the panel; the position is kept relative
    -- to the bottom right corner of the map
    panel:SetMovable(true)
    panel:SetClampedToScreen(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function()
        if InCombatLockdown() then return end
        GameTooltip_Hide()
        panel:StartMoving()
    end)
    header:SetScript("OnDragStop", function()
        panel:StopMovingOrSizing()
        panel:SetUserPlaced(false) -- we keep the position ourselves
        local sc = WorldMapFrame.ScrollContainer
        local ratio = sc:GetEffectiveScale() / panel:GetEffectiveScale()
        local right, bottom = panel:GetRight(), panel:GetBottom()
        local scRight, scBottom = sc:GetRight(), sc:GetBottom()
        if right and scRight then
            ns.db.mapPos = { x = right - scRight * ratio, y = bottom - scBottom * ratio }
        end
        ns.MapPanel_Update()
    end)
    header:SetScript("OnLeave", GameTooltip_Hide)

    more = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    more:SetJustifyH("LEFT")
end

function ns.MapPanel_Hide()
    ns.MapHighlight_Hide()
    if panel and panel:IsShown() then panel:Hide() end
end

function ns.MapPanel_Update()
    if InCombatLockdown() then return end
    ns.MapHighlight_Hide() -- the map or the list changed
    local mapID = ShownMapID()
    if not mapID or not ns.db or not ns.db.mapPanel then
        ns.MapPanel_Hide()
        return
    end

    local list = {}
    for _, e in ipairs(ns.entries) do
        if e.map and not e.inBank then
            for _, m in ipairs(e.maps) do
                if ns.IsInside(m, mapID) then
                    list[#list + 1] = e
                    break
                end
            end
        end
    end
    if #list == 0 then
        ns.MapPanel_Hide()
        return
    end
    table.sort(list, function(a, b)
        if (a.portal or false) ~= (b.portal or false) then return not a.portal end
        if a.zoneName ~= b.zoneName then return a.zoneName < b.zoneName end
        return a.name < b.name
    end)

    if not panel then CreatePanel() end
    panel:ClearAllPoints()
    -- Bottom right by default: the bottom left corner is where coordinate
    -- addons usually draw
    local pos = ns.db.mapPos
    panel:SetPoint("BOTTOMRIGHT", WorldMapFrame.ScrollContainer, "BOTTOMRIGHT",
        pos and pos.x or -8, pos and pos.y or 8)
    title:SetText(L.MAP_TITLE .. " |cff888888(" .. #list .. ")|r")

    if ns.db.mapCollapsed then
        -- Only the title bar, as narrow as its text
        toggleIcon:SetTexture("Interface\\Buttons\\UI-PlusButton-Up")
        for i = 1, #rows do rows[i]:Hide() end
        more:Hide()
        panel:SetWidth(math.min(WIDTH, title:GetStringWidth() + 40))
        panel:SetHeight(26)
        panel:Show()
        return
    end
    toggleIcon:SetTexture("Interface\\Buttons\\UI-MinusButton-Up")
    panel:SetWidth(WIDTH)

    local shown = math.min(#list, MAX_ROWS)
    for i = 1, shown do
        local b = rows[i]
        if not b then
            b = ns.CreateEntryButton(panel)
            b:HookScript("OnEnter", function(self) ns.MapHighlight_Show(self.entry) end)
            b:HookScript("OnLeave", function() ns.MapHighlight_Hide() end)
            rows[i] = b
        end
        -- Show the zone only when the map covers several zones
        ns.SetEntryButton(b, list[i], not ns.Contains(list[i].maps, mapID))
        ns.UpdateEntryCooldown(b)
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", panel, "TOPLEFT", 6, -24 - (i - 1) * ROW_H)
        b:SetPoint("RIGHT", panel, "RIGHT", -6, 0)
        b:Show()
    end
    for i = shown + 1, #rows do rows[i]:Hide() end

    local height = 30 + shown * ROW_H
    if #list > MAX_ROWS then
        more:SetText(L.MORE:format(#list - MAX_ROWS))
        more:ClearAllPoints()
        more:SetPoint("TOPLEFT", panel, "TOPLEFT", 10, -26 - shown * ROW_H)
        more:Show()
        height = height + 14
    else
        more:Hide()
    end
    panel:SetHeight(height)
    panel:Show()
    -- Keep the zone lit if the list refreshed under the mouse
    for i = 1, shown do
        if rows[i]:IsMouseOver() then ns.MapHighlight_Show(rows[i].entry) end
    end
end

function ns.MapPanel_Init()
    if not WorldMapFrame then return end
    WorldMapFrame:HookScript("OnShow", function() ns.MapPanel_Update() end)
    WorldMapFrame:HookScript("OnHide", function() ns.MapPanel_Hide() end)
    hooksecurefunc(WorldMapFrame, "OnMapChanged", function() ns.MapPanel_Update() end)
end
