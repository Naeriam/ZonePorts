local _, ns = ...

-------------------------------------------------------
-- Hovering a row of the world map panel lights up the
-- destination zone on the map (same glow the game shows
-- under the cursor) and drops a marker with the icon.
-------------------------------------------------------
local MAX_TARGETS = 4 -- multi-destination teleports
local GRID = 7        -- sample points per side to find a zone's middle

local overlay
local marks = {}
local spotCache = {} -- "target:shown" -> { x, y } or false

local function Canvas()
    return WorldMapFrame and WorldMapFrame.GetCanvas and WorldMapFrame:GetCanvas()
end

-- The map shown at this point, or one of its children, is the target?
local function HitsTarget(shown, target, x, y)
    local info = C_Map.GetMapInfoAtPosition(shown, x, y)
    return info and (info.mapID == target or ns.IsInside(info.mapID, target))
end

-- A point inside the target zone, near its middle (zones aren't rectangles,
-- so sample its bounding box and keep the hit closest to the average)
local function FindSpot(target, shown)
    local key = target .. ":" .. shown
    if spotCache[key] ~= nil then return spotCache[key] or nil end
    local spot = false
    local minX, maxX, minY, maxY = C_Map.GetMapRectOnMap(target, shown)
    if minX and maxX > minX and maxY > minY then
        local hits, sx, sy = {}, 0, 0
        for i = 1, GRID do
            for j = 1, GRID do
                local x = minX + (maxX - minX) * (i - 0.5) / GRID
                local y = minY + (maxY - minY) * (j - 0.5) / GRID
                if HitsTarget(shown, target, x, y) then
                    hits[#hits + 1] = { x, y }
                    sx, sy = sx + x, sy + y
                end
            end
        end
        if #hits > 0 then
            local cx, cy, best, bestD = sx / #hits, sy / #hits, nil, math.huge
            for _, h in ipairs(hits) do
                local d = (h[1] - cx) ^ 2 + (h[2] - cy) ^ 2
                if d < bestD then best, bestD = h, d end
            end
            spot = { best[1], best[2], glow = true }
        else
            -- Not clickable on this map (e.g. a small city): mark the middle
            spot = { (minX + maxX) / 2, (minY + maxY) / 2 }
        end
    end
    spotCache[key] = spot
    return spot or nil
end

local function CreateMark()
    local m = {}
    m.glow = overlay:CreateTexture(nil, "ARTWORK")
    m.glow:SetBlendMode("ADD")

    m.pin = CreateFrame("Frame", nil, overlay)
    -- Round icon, same layout as the minimap button
    m.pin:SetSize(31, 31)
    m.pin:SetFrameLevel(overlay:GetFrameLevel() + 10)
    m.ring = m.pin:CreateTexture(nil, "BACKGROUND")
    m.ring:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    m.ring:SetSize(20, 20)
    m.ring:SetPoint("TOPLEFT", 7, -5)
    m.icon = m.pin:CreateTexture(nil, "ARTWORK")
    m.icon:SetSize(20, 20)
    m.icon:SetPoint("TOPLEFT", 7, -5)
    m.icon:SetMask("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    m.border = m.pin:CreateTexture(nil, "OVERLAY")
    m.border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    m.border:SetSize(53, 53)
    m.border:SetPoint("TOPLEFT")

    -- Gentle bounce so the marker is easy to spot
    local anim = m.pin:CreateAnimationGroup()
    anim:SetLooping("BOUNCE")
    local t = anim:CreateAnimation("Translation")
    t:SetOffset(0, 8)
    t:SetDuration(0.45)
    t:SetSmoothing("IN_OUT")
    m.anim = anim
    return m
end

local function HideMarks()
    for _, m in ipairs(marks) do
        m.glow:Hide()
        m.anim:Stop()
        m.pin:Hide()
    end
end

-- Same maths as Blizzard's MapHighlightPinMixin:Refresh
local function PlaceGlow(tex, shown, x, y, width, height)
    local fileID, atlas, pctX, pctY, texX, texY, childX, childY = C_Map.GetMapHighlightInfoAtPosition(shown, x, y)
    if not ((fileID and fileID > 0) or atlas) then return false end
    tex:ClearAllPoints()
    tex:SetTexCoord(0, pctX, 0, pctY)
    if atlas then
        tex:SetAtlas(atlas, true, "TRILINEAR")
        tex:SetPoint("CENTER", overlay, "CENTER",
            ((childX + 0.5 * texX) - 0.5) * width, -((childY + 0.5 * texY) - 0.5) * height)
    else
        if texX <= 0 or texY <= 0 then return false end
        tex:SetTexture(fileID, nil, nil, "TRILINEAR")
        tex:SetSize(texX * width, texY * height)
        tex:SetPoint("TOPLEFT", overlay, "TOPLEFT", childX * width, -childY * height)
    end
    tex:Show()
    return true
end

function ns.MapHighlight_Show(e)
    if not e or not e.maps or InCombatLockdown() then return end
    local canvas = Canvas()
    local shown = WorldMapFrame:IsShown() and WorldMapFrame:GetMapID()
    if not canvas or not shown then return end

    if not overlay then
        overlay = CreateFrame("Frame", nil, canvas)
        overlay:SetAllPoints(canvas)
        overlay:EnableMouse(false)
    end
    overlay:SetFrameLevel(canvas:GetFrameLevel() + 2000)
    local width, height = canvas:GetWidth(), canvas:GetHeight()
    -- Keep the marker the same size on screen whatever the zoom
    local scale = 1 / (canvas:GetEffectiveScale() / UIParent:GetEffectiveScale())

    HideMarks()
    local n, seen = 0, {}
    for _, m in ipairs(e.maps) do
        if n >= MAX_TARGETS then break end
        -- Climb from the destination to the zone drawn on the shown map
        local target, info = m, ns.MapInfo(m)
        while info and info.parentMapID and info.parentMapID ~= shown and info.parentMapID ~= 0 do
            target, info = info.parentMapID, ns.MapInfo(info.parentMapID)
        end
        if target ~= shown and not seen[target] and info and info.parentMapID == shown then
            seen[target] = true
            local spot = FindSpot(target, shown)
            if spot then
                n = n + 1
                local mk = marks[n] or CreateMark()
                marks[n] = mk
                if spot.glow then PlaceGlow(mk.glow, shown, spot[1], spot[2], width, height) end
                mk.pin:SetScale(scale)
                mk.pin:ClearAllPoints()
                mk.pin:SetPoint("BOTTOM", overlay, "TOPLEFT", spot[1] * width / scale, -spot[2] * height / scale)
                mk.icon:SetTexture(e.icon)
                mk.pin:Show()
                mk.anim:Play()
            end
        end
    end
    overlay:SetShown(n > 0)
end

function ns.MapHighlight_Hide()
    if overlay then
        HideMarks()
        overlay:Hide()
    end
end
