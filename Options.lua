local _, ns = ...
local L = ns.L

local cf

local function CreateCheckbox(parent, label, get, set, anchor)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(26, 26)
    cb:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, anchor == parent.top and 0 or -4)
    local text = cb:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    text:SetPoint("LEFT", cb, "RIGHT", 4, 1)
    text:SetText(label)
    cb:SetScript("OnShow", function(self) self:SetChecked(get()) end)
    cb:SetScript("OnClick", function(self) set(self:GetChecked()) end)
    return cb
end

-- Checkbox bound to a boolean in ZonePortsDB
local function Option(parent, label, key, anchor)
    return CreateCheckbox(parent, label,
        function() return ns.db[key] end,
        function(v)
            ns.db[key] = v
            ns:Refresh()
        end, anchor)
end

local function CreateOptionsFrame()
    cf = CreateFrame("Frame", "ZonePortsOptionsFrame", UIParent, "BasicFrameTemplateWithInset")
    cf:SetSize(440, 290)
    cf:SetPoint("CENTER")
    cf:SetFrameStrata("DIALOG")
    cf:SetMovable(true)
    cf:EnableMouse(true)
    cf:SetClampedToScreen(true)
    cf:RegisterForDrag("LeftButton")
    cf:SetScript("OnDragStart", cf.StartMoving)
    cf:SetScript("OnDragStop", cf.StopMovingOrSizing)
    cf:Hide()
    tinsert(UISpecialFrames, cf:GetName()) -- Close with ESC
    cf.TitleText:SetText("Zone |cFF66CCFFPorts|r - " .. L.OPTIONS)

    cf.top = CreateFrame("Frame", nil, cf)
    cf.top:SetSize(1, 1)
    cf.top:SetPoint("TOPLEFT", 14, -30)

    local cb = Option(cf, L.OPT_PORTALS, "showPortals", cf.top)
    cb = Option(cf, L.OPT_BANK, "showBank", cb)
    cb = Option(cf, L.OPT_RANDOM, "randomHearth", cb)
    cb = Option(cf, L.OPT_RESTORE, "autoRestore", cb)
    cb = Option(cf, L.OPT_LEARN, "learn", cb)
    cb = Option(cf, L.OPT_MAP, "mapPanel", cb)
    cb = CreateCheckbox(cf, L.OPT_MINIMAP,
        function() return not ns.db.minimap.hide end,
        function(v)
            ns.db.minimap.hide = not v
            if ns.Minimap_Update then ns.Minimap_Update() end
        end, cb)

    local forget = CreateFrame("Button", nil, cf, "UIPanelButtonTemplate")
    forget:SetSize(260, 24)
    forget:SetPoint("TOPLEFT", cb, "BOTTOMLEFT", 4, -10)
    forget:SetText(L.OPT_FORGET)
    forget:SetScript("OnClick", function()
        wipe(ns.db.learned)
        ns.Print(L.FORGOTTEN)
        ns:Refresh()
    end)
end

function ns.Options_Toggle()
    if not cf then CreateOptionsFrame() end
    cf:SetShown(not cf:IsShown())
end
