-- ============================================================================
-- Adventure Journal - Core/UI/MainFrame.lua
-- The top-level 800x496 window (ButtonFrameTemplate): creating it, its place, its close button, showing
-- and hiding it, and its tabs. MainFrameLayout.lua adds dragging, the open and close scripts, the header and
-- canvas; MainFrameStates.lua the empty and reload-required pages.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local tinsert = tinsert
local tremove = tremove
local CreateFrame = CreateFrame
local UIParent = UIParent
local UISpecialFrames = UISpecialFrames
local ButtonFrameTemplate_HideButtonBar = ButtonFrameTemplate_HideButtonBar
local Constants = ns.Constants

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local FRAME_NAME = "JournalBaseMainFrame"

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MainFrame = {
    frame = nil,
    hasOpenedOnce = false,
    -- Counts the window's closes; pages that reset what they remember on each open compare against it
    closeCount = 0,
}

--- Initializes the `JournalBaseMainFrame` window.
function MainFrame:Init()
    if self.frame then
        return
    end

    local frame = CreateFrame("Frame", FRAME_NAME, UIParent, "ButtonFrameTemplate")
    frame:SetSize(Constants.WINDOW.WIDTH, Constants.WINDOW.HEIGHT)
    frame:SetFrameStrata("HIGH")
    frame:SetToplevel(true)
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:Hide()

    ButtonFrameTemplate_HideButtonBar(frame)
    frame:SetTitle(Constants.TITLE)
    self.frame = frame

    self:SetPortraitIcon(ns.UI.Styles.ASSETS.JOURNAL_PORTRAIT)
    self:RestorePosition()
    self:SetupCloseButton(frame)
    self:SetupDragAndLifecycle(frame)
    self:SetupHeaderAndCanvas(frame)
    self:SetupEmptyState(frame.ContentCanvas)
    self:SetupReloadPromptState(frame.ContentCanvas)

    ns.UI.TabBar:Init(frame)

    tinsert(UISpecialFrames, FRAME_NAME)

    self:OnModulesChanged()
end

--- Runs `fn` with the window off the Escape list (UISpecialFrames), so a Blizzard panel opening in it (which
--- closes every window on that list) leaves the window open.
function MainFrame:KeepOpenWhile(fn)
    local index
    for i, name in ipairs(UISpecialFrames) do
        if name == FRAME_NAME then
            index = i
        end
    end
    if index then
        tremove(UISpecialFrames, index)
    end
    fn()
    if index then
        tinsert(UISpecialFrames, index, FRAME_NAME)
    end
end

function MainFrame:IsInitialized()
    return self.frame ~= nil
end

--- Sets the top-left circular portrait texture on the window frame.
--- @param texturePath string|nil
function MainFrame:SetPortraitIcon(texturePath)
    if not self.frame then
        return
    end

    self.frame:SetPortraitToAsset(texturePath)
end

--- Restores the saved window anchor point from `Settings`, or centers the window.
function MainFrame:RestorePosition()
    if not self.frame then
        return
    end
    self.frame:ClearAllPoints()
    local saved = ns.Settings:Get("window", "point")
    if saved and saved.point and saved.relativePoint and saved.x and saved.y then
        self.frame:SetPoint(saved.point, UIParent, saved.relativePoint, saved.x, saved.y)
    else
        self.frame:SetPoint("CENTER", UIParent, "CENTER", Constants.WINDOW.DEFAULT_OFFSET_X,
            Constants.WINDOW.DEFAULT_OFFSET_Y)
    end
end

--- Adds the window's close button: Forever's ButtonFrameTemplate has none, so it uses the template the Character
--- window's comes from (UIPanelCloseButtonDefaultAnchors: its size and top-right place). Closing plays the close sound
--- through the window's OnHide.
--- @param frame Frame
function MainFrame:SetupCloseButton(frame)
    local closeButton = CreateFrame("Button", nil, frame, "UIPanelCloseButtonDefaultAnchors")
    closeButton:SetScript("OnClick", function()
        frame:Hide()
    end)
    frame.CloseButton = closeButton
end

--- @return Frame|nil
function MainFrame:GetHeaderBar()
    return self.frame and self.frame.HeaderBar
end

--- @return Frame|nil
function MainFrame:GetContentCanvas()
    return self.frame and self.frame.ContentCanvas
end

--- Refreshes tabs whenever modules or their sort order change.
function MainFrame:OnModulesChanged()
    if not self.frame then
        return
    end
    local modules = ns.ModuleRegistry:GetOrderedModules()
    ns.UI.TabBar:RefreshTabs(modules)

    local activeModule = ns.ModuleRegistry:GetActiveModule()
    if activeModule then
        self:SetEmptyStateVisible(false)
        self:SetReloadPromptVisible(activeModule.isUnloaded == true, activeModule.title)
        self:SelectTabByModuleId(activeModule.id)
    else
        self:SetReloadPromptVisible(false)
        self:SetEmptyStateVisible(true)
        self:ClearTabSelection()
    end
end

--- @param moduleId string
function MainFrame:SelectTabByModuleId(moduleId)
    ns.UI.TabBar:SelectModule(moduleId)
end

--- Clears bottom tab selection when no module tab is active.
function MainFrame:ClearTabSelection()
    ns.UI.TabBar:ClearSelection()
end

function MainFrame:Show()
    if not self.frame then
        self:Init()
    end
    self.frame:Show()
end

function MainFrame:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

function MainFrame:Toggle()
    if not self.frame then
        self:Init()
    end
    self.frame:SetShown(not self.frame:IsShown())
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.MainFrame = MainFrame

