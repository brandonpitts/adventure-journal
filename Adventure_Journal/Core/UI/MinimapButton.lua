-- ============================================================================
-- Adventure Journal - Core/UI/MinimapButton.lua
-- Native circular minimap launcher button, perimeter drag math, and tooltip.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local math = math
local CreateFrame = CreateFrame
local Minimap = Minimap
local UIParent = UIParent
local GameTooltip = GameTooltip
local GetCursorPosition = GetCursorPosition
local Constants = ns.Constants

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles

--- Calculates the cursor's angle (in degrees) relative to the Minimap center.
--- @return number|nil
local function computeCursorAngleOnMinimap()
    if not Minimap or not GetCursorPosition or not UIParent then
        return nil
    end

    local mx, my = Minimap:GetCenter()
    if not mx or not my then
        return nil
    end

    local cx, cy = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale() or 1
    cx = cx / scale
    cy = cy / scale

    return math.deg(math.atan2(cy - my, cx - mx))
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MinimapButton = {
    button = nil,
}

--- Creates and initializes the circular minimap button on `Minimap`.
function MinimapButton:Init()
    if self.button or not Minimap then
        return
    end

    local button = CreateFrame("Button", "AdventureJournalMinimapButton", Minimap)
    button:SetSize(Constants.MINIMAP.SIZE, Constants.MINIMAP.SIZE)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel((Minimap:GetFrameLevel() or 0) + 8)
    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")

    self:CreateVisualLayers(button)
    self:SetupScripts(button)

    self.button = button
    self:UpdatePosition()
    self:RefreshVisibility()
end

--- Builds the background circle, book icon, bronze tracking border, and hover glow.
--- @param button Button
function MinimapButton:CreateVisualLayers(button)
    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(Constants.MINIMAP.ICON_SIZE, Constants.MINIMAP.ICON_SIZE)
    bg:SetPoint("CENTER")
    bg:SetTexture(Styles.ASSETS.MINIMAP_BG)
    button.Background = bg

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(Constants.MINIMAP.ICON_SIZE, Constants.MINIMAP.ICON_SIZE)
    icon:SetPoint("CENTER")
    icon:SetTexture(Styles.ASSETS.JOURNAL_ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    button.Icon = icon

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(Constants.MINIMAP.BORDER_SIZE, Constants.MINIMAP.BORDER_SIZE)
    border:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
    border:SetTexture(Styles.ASSETS.MINIMAP_BORDER)
    button.Border = border

    button:SetHighlightTexture(Styles.ASSETS.MINIMAP_HIGHLIGHT, "ADD")
end

--- Attaches click, drag, and tooltip handlers to `button`.
--- @param button Button
function MinimapButton:SetupScripts(button)
    button:SetScript("OnClick", function(_, mouseButton)
        if mouseButton == "RightButton" then
            ns.GameApi:PlaySound("CLICK")
            ns.Core:OpenSettings()
            return
        end

        ns.Core:Toggle()
    end)

    button:SetScript("OnDragStart", function(btn)
        btn:SetScript("OnUpdate", function()
            local angle = computeCursorAngleOnMinimap()
            if angle then
                ns.Settings:Set("minimap", "angle", angle)
                self:UpdatePosition()
            end
        end)
    end)

    button:SetScript("OnDragStop", function(btn)
        btn:SetScript("OnUpdate", nil)
    end)

    button:SetScript("OnEnter", function(btn)
        GameTooltip:SetOwner(btn, "ANCHOR_LEFT")
        Styles:TooltipLine(GameTooltip, Constants.TITLE, "GOLD")

        local Templates = ns.Templates
        local boundKey = ns.KeybindManager:GetCurrentBindingText()
        if boundKey then
            Styles:TooltipLine(GameTooltip, Templates:BaseText("minimapToggleBound", boundKey), "TOOLTIP_HINT")
        else
            Styles:TooltipLine(GameTooltip, Templates:BaseText("minimapToggle"), "TOOLTIP_HINT")
        end

        Styles:TooltipLine(GameTooltip, Templates:BaseText("minimapSettings"), "TOOLTIP_HINT")
        Styles:TooltipLine(GameTooltip, Templates:BaseText("minimapDrag"), "TOOLTIP_HINT")
        GameTooltip:Show()
    end)

    button:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
end

--- Positions the button along the Minimap's circular perimeter at the saved angle.
function MinimapButton:UpdatePosition()
    if not self.button then
        return
    end

    local angleRad = math.rad(ns.Settings:Get("minimap", "angle"))
    local radius = (math.max(Minimap:GetWidth(), Minimap:GetHeight()) * 0.5) + Constants.MINIMAP.RADIUS_OFFSET

    self.button:ClearAllPoints()
    self.button:SetPoint(
        "CENTER",
        Minimap,
        "CENTER",
        math.cos(angleRad) * radius,
        math.sin(angleRad) * radius
    )
end

--- Shows or hides the button by the saved `minimap.show` setting.
function MinimapButton:RefreshVisibility()
    if not self.button then
        return
    end
    local shouldShow = ns.Settings:Get("minimap", "show") == true
    self.button:SetShown(shouldShow)
    if shouldShow then
        self:UpdatePosition()
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.MinimapButton = MinimapButton

