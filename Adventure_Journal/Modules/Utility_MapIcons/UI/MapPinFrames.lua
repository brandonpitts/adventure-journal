-- ============================================================================
-- Utility_MapIcons - UI/MapPinFrames.lua
-- The pin frames on the World Map canvas: building one, placing it at its
-- map position, and scaling every pin against the map's zoom.
-- ============================================================================
local addonName, parent = ...
local ns = parent.MapIcons or {} ; parent.MapIcons = ns

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local _G = _G
local CreateFrame = CreateFrame
local math = math
local ipairs = ipairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Constants = ns.Constants

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MapPinProvider = ns.MapPinProvider

--- Creates a single map pin frame parented to WorldMapFrame's canvas.
function MapPinProvider:CreatePinFrame()
    local pin = CreateFrame("Button", nil, _G.WorldMapFrame:GetCanvas())
    pin:SetSize(Constants.PIN.SIZE, Constants.PIN.SIZE)
    pin:RegisterForClicks("LeftButtonUp", "RightButtonUp")

    -- Base Atlas Texture (Dungeon blue swirl)
    local texture = pin:CreateTexture(nil, "ARTWORK")
    texture:SetAllPoints()
    texture:SetAtlas(Constants.ATLAS.DUNGEON)
    pin.Texture = texture

    -- Hover Highlight Texture
    local highlight = pin:CreateTexture(nil, "OVERLAY")
    highlight:SetAllPoints()
    highlight:SetAtlas(Constants.ATLAS.DUNGEON)
    highlight:SetBlendMode("ADD")
    highlight:Hide()
    pin.Highlight = highlight

    pin:SetScript("OnMouseDown", function(pinFrame)
        pinFrame.downX, pinFrame.downY = _G.GetCursorPosition()
    end)

    pin:SetScript("OnClick", function(pinFrame)
        if pinFrame.downX and pinFrame.downY then
            local upX, upY = _G.GetCursorPosition()
            local distance = math.abs(upX - pinFrame.downX) + math.abs(upY - pinFrame.downY)
            pinFrame.downX, pinFrame.downY = nil, nil
            -- If cursor moved more than 8 pixels, user was panning the map, not clicking the pin
            if distance > 8 then
                return
            end
        end

        parent.GameApi:PlaySound("CLICK")

        if pinFrame.pinData and pinFrame.pinData.instanceKey then
            parent.Links:OpenInstance(pinFrame.pinData.instanceKey)
        end
    end)

    pin:SetScript("OnEnter", function(pinFrame)
        pinFrame.Highlight:Show()
        MapPinProvider:ShowTooltip(pinFrame)
    end)

    pin:SetScript("OnLeave", function(pinFrame)
        pinFrame.Highlight:Hide()
        MapPinProvider:HideTooltip()
    end)

    return pin
end

--- Positions a pin on the WorldMap canvas according to its percentage coordinates.
function MapPinProvider:PositionPin(pin)
    if not pin.pinData then
        return
    end
    local canvas = _G.WorldMapFrame:GetCanvas()
    local scale = pin:GetScale()

    local x, y = pin.pinData.x, pin.pinData.y

    pin:ClearAllPoints()
    pin:SetPoint("CENTER", canvas, "TOPLEFT", (canvas:GetWidth() * x) / scale, -(canvas:GetHeight() * y) / scale)
end

--- Rescales all active pins inversely to the canvas zoom level so icons remain crisp.
function MapPinProvider:UpdatePinScale()
    local desiredScale = Constants.PIN.POI_SCALE / _G.WorldMapFrame:GetCanvasScale()

    for _, pin in ipairs(self.activePins) do
        pin:SetScale(desiredScale)
        self:PositionPin(pin)
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.MapPinProvider)
