-- ============================================================================
-- Adventure Journal - Core/UI/MainFrameStates.lua
-- The pages the window shows instead of a tab: "no modules are active", and
-- "reload to enable this" for a tab whose module was turned on this session.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local CreateFrame = CreateFrame
local ReloadUI = ReloadUI

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MainFrame = ns.UI.MainFrame

--- Initializes the empty state fallback on parentCanvas if no modules are enabled.
--- @param parentCanvas Frame
function MainFrame:SetupEmptyState(parentCanvas)
    local empty = CreateFrame("Frame", nil, parentCanvas)
    empty:SetAllPoints(parentCanvas)
    local text = empty:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    text:SetPoint("CENTER", empty, "CENTER", 0, 0)
    text:SetText(ns.Templates:BaseText("noModules"))
    empty.text = text
    empty:Hide()
    self.frame.EmptyState = empty
end

--- @param isVisible boolean
function MainFrame:SetEmptyStateVisible(isVisible)
    if not self.frame or not self.frame.EmptyState then
        return
    end
    self.frame.EmptyState:SetShown(isVisible)
end

--- Initializes the reload-required prompt shown when a user enables an unloaded module tab before `/reload`.
--- @param parentCanvas Frame
function MainFrame:SetupReloadPromptState(parentCanvas)
    local prompt = CreateFrame("Frame", nil, parentCanvas)
    prompt:SetAllPoints(parentCanvas)

    local title = prompt:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("CENTER", prompt, "CENTER", 0, 22)
    Styles:TextColor(title, "GOLD")
    prompt.title = title

    local subText = prompt:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    subText:SetPoint("TOP", title, "BOTTOM", 0, -10)
    subText:SetWidth(420)
    subText:SetJustifyH("CENTER")
    Styles:TextColor(subText, "PAGE_SUBTITLE")
    prompt.subText = subText

    local reloadBtn = CreateFrame("Button", nil, prompt, "UIPanelButtonTemplate")
    reloadBtn:SetSize(120, 26)
    reloadBtn:SetPoint("TOP", subText, "BOTTOM", 0, -18)
    reloadBtn:SetText(ns.Templates:BaseText("reloadButton"))
    reloadBtn:SetScript("OnClick", function()
        ns.GameApi:PlaySound("CLICK")
        ReloadUI()
    end)
    prompt.reloadBtn = reloadBtn

    prompt:Hide()
    self.frame.ReloadPromptState = prompt
end

--- Shows or hides the reload-required prompt on the active module page.
--- @param isVisible boolean
--- @param moduleTitle string|nil
function MainFrame:SetReloadPromptVisible(isVisible, moduleTitle)
    if not self.frame or not self.frame.ReloadPromptState then
        return
    end
    local prompt = self.frame.ReloadPromptState
    if isVisible then
        local Templates = ns.Templates
        prompt.title:SetText(Templates:BaseText("reloadTitle"))
        if moduleTitle and moduleTitle ~= "" then
            prompt.subText:SetText(Templates:BaseText("reloadModule", moduleTitle))
        else
            prompt.subText:SetText(Templates:BaseText("reloadUnnamed"))
        end
    end
    prompt:SetShown(isVisible)
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.MainFrame)
