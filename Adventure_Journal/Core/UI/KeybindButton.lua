-- ============================================================================
-- Adventure Journal - Core/UI/KeybindButton.lua
-- Reusable combat-safe interactive keybind recorder button widget.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local CreateFrame = CreateFrame
local Mixin = Mixin
local GameTooltip = GameTooltip
local InCombatLockdown = InCombatLockdown
local Constants = ns.Constants

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles

--- Applies the native dark keybind box backdrop matching Blizzard's Keybindings UI.
local function applyKeybindBackdrop(button)
    button:SetBackdrop({
        bgFile = Styles.ASSETS.WHITE_8X8,
        edgeFile = Styles.ASSETS.TOOLTIP_BORDER,
        edgeSize = 10,
        insets = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    button:SetBackdropColor(Styles:Color("KEYBIND_FILL"))
    button:SetBackdropBorderColor(Styles:Color("KEYBIND_BORDER"))
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local KeybindButtonMixin = {}

--- Initializes the keybind button state and event scripts.
--- Note: Binds on `OnKeyUp` so the key press used to record the binding does not
--- immediately trigger the newly bound Journal toggle action on the same press.
function KeybindButtonMixin:Init()
    self:SetSize(Constants.SETTINGS.KEYBIND_BUTTON_WIDTH, Constants.SETTINGS.KEYBIND_BUTTON_HEIGHT)
    self:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    applyKeybindBackdrop(self)

    local text = self:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", self, "LEFT", 8, 0)
    text:SetPoint("RIGHT", self, "RIGHT", -8, 0)
    text:SetJustifyH("CENTER")
    self.Text = text

    self.isCapturing = false
    self.pendingBind = nil

    self:SetScript("OnClick", self.OnClick)
    self:SetScript("OnKeyDown", self.OnKeyDown)
    self:SetScript("OnKeyUp", self.OnKeyUp)
    self:SetScript("OnHide", self.StopCapture)
    self:SetScript("OnEnter", self.OnEnter)
    self:SetScript("OnLeave", self.OnLeave)

    -- Keep keyboard capture disabled until clicked so WASD movement is never blocked.
    self.isCapturing = false
    self.pendingBind = nil
    self:EnableKeyboard(false)
    self:Refresh()
end

--- Exits listening mode and restores normal keyboard propagation.
function KeybindButtonMixin:StopCapture()
    if not self.isCapturing and not self.pendingBind then
        return
    end
    self.isCapturing = false
    self.pendingBind = nil
    self:EnableKeyboard(false)
    -- Keyboard propagation can't change in combat; with the keyboard off it no longer matters
    if not InCombatLockdown() then
        self:SetPropagateKeyboardInput(true)
    end
    self:Refresh()
end

function KeybindButtonMixin:OnClick(mouseButton)
    if InCombatLockdown() then
        ns.GameApi:ShowCombatError()
        return
    end

    if mouseButton == "RightButton" then
        local ok, err = ns.KeybindManager:ClearBindings()
        if not ok and err then
            ns.Core:Print(err)
        end
        self:StopCapture()
        return
    end

    if self.isCapturing then
        self:StopCapture()
        return
    end

    self.isCapturing = true
    self.pendingBind = nil
    self:EnableKeyboard(true)
    self:SetPropagateKeyboardInput(false)
    self:Refresh()
end

function KeybindButtonMixin:OnKeyDown(key)
    if not self.isCapturing then
        return
    end
    if key == "ESCAPE" then
        self:StopCapture()
        return
    end
    if ns.KeybindManager:IsModifierKey(key) then
        return
    end

    local combo = ns.KeybindManager:BuildKeyCombo(key)
    self.pendingBind = { combo = combo, key = key }
end

function KeybindButtonMixin:OnKeyUp(key)
    if not self.isCapturing or not self.pendingBind or key ~= self.pendingBind.key then
        return
    end
    local combo = self.pendingBind.combo
    local ok, err = ns.KeybindManager:BindKey(combo)
    if not ok and err then
        ns.Core:Print(err)
    else
        ns.GameApi:PlaySound("CHECKBOX_ON")
    end
    self:StopCapture()
end

function KeybindButtonMixin:OnEnter()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    Styles:TooltipLine(GameTooltip, "Toggle Journal Keybind", "GOLD")
    Styles:TooltipLine(GameTooltip, "<Left-click to bind a key>", "TOOLTIP_HINT")
    Styles:TooltipLine(GameTooltip, "<Right-click to clear the binding>", "TOOLTIP_HINT")
    Styles:TooltipLine(GameTooltip, "Press Escape to cancel.", "WHITE")
    GameTooltip:Show()
end

function KeybindButtonMixin:OnLeave()
    GameTooltip:Hide()
end

--- Updates the button text and border color to reflect the current binding state.
function KeybindButtonMixin:Refresh()
    local boundText = ns.KeybindManager:GetCurrentBindingText()
    if self.isCapturing then
        self.Text:SetText("Press a key...")
        Styles:TextColor(self.Text, "GOLD")
        self:SetBackdropBorderColor(Styles:Color("KEYBIND_BORDER_ACTIVE"))
    elseif boundText then
        self.Text:SetText(boundText)
        Styles:TextColor(self.Text, "WHITE")
        self:SetBackdropBorderColor(Styles:Color("KEYBIND_BORDER"))
    else
        self.Text:SetText("Not Bound")
        Styles:TextColor(self.Text, "KEYBIND_UNBOUND")
        self:SetBackdropBorderColor(Styles:Color("KEYBIND_BORDER"))
    end
end

local KeybindButton = {}

--- Factory method to create a new KeybindButton widget inside `parent`.
--- @param parent Frame
--- @return Button
function KeybindButton:Create(parent)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    Mixin(button, KeybindButtonMixin)
    button:Init()
    return button
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.KeybindButton = KeybindButton

