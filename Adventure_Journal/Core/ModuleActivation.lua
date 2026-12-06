-- ============================================================================
-- Adventure Journal - Core/ModuleActivation.lua
-- Switching between tabs: which module is active, opening one (its canvas
-- built on first use), its home page, the window focusing a module, and
-- passing the search box's text to the active module.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local CreateFrame = CreateFrame

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local ModuleRegistry = ns.ModuleRegistry

--- @return table|nil
function ModuleRegistry:GetActiveModule()
    if not self.activeModuleId then
        return nil
    end
    return self.modulesById[self.activeModuleId]
end

--- Opens the tab the player used last (saved across sessions) while it is still enabled and loaded;
--- otherwise the first enabled module (e.g. Dungeons). With every module disabled, deactivates all views.
function ModuleRegistry:ActivateDefaultModule()
    local lastId = ns.Settings:Get("window", "lastModuleId")
    local lastModule = lastId and self.modulesById[lastId]
    if lastModule and not lastModule.isUtility and not lastModule.isUnloaded
        and not ns.Settings:IsModuleDisabled(lastId) then
        self:ActivateModule(lastId)
        return
    end

    -- The first enabled non-utility module (e.g. Dungeons)
    local ordered = self:GetOrderedModules()
    for _, module in ipairs(ordered) do
        if not module.isUtility then
            self:ActivateModule(module.id)
            return
        end
    end
    if #ordered > 0 then
        self:ActivateModule(ordered[1].id)
        return
    end

    self:DeactivateAll()
end

--- Deactivates all module views and displays the empty state if all modules are disabled.
function ModuleRegistry:DeactivateAll()
    local current = self:GetActiveModule()
    if current then
        self:SafeInvoke(current, "OnDeactivate")
        if current.canvas then
            current.canvas:Hide()
        end
    end

    self.activeModuleId = nil
    ns.Settings:Set("window", "lastModuleId", nil)

    if not ns.UI.MainFrame or not ns.UI.MainFrame:IsInitialized() then
        return
    end

    local mainFrame = ns.UI.MainFrame
    local headerBar = mainFrame:GetHeaderBar()
    if headerBar then
        headerBar:ResetBreadcrumbs(nil)
    end

    mainFrame:SetPortraitIcon(ns.UI.Styles.ASSETS.JOURNAL_PORTRAIT)
    mainFrame:SetReloadPromptVisible(false)
    mainFrame:SetEmptyStateVisible(true)
    mainFrame:ClearTabSelection()
end

--- Activates the specified module tab, lazily initializing its canvas on first view.
--- If the module was unloaded and re-enabled during the current session without a `/reload`,
--- displays the `"Reload Required to Enable This"` prompt on the module page.
--- @param moduleId string
--- @return boolean
function ModuleRegistry:ActivateModule(moduleId)
    local target = self.modulesById[moduleId]
    if not target or (target.isUtility and not target.hasTab) or ns.Settings:IsModuleDisabled(moduleId)
        or not ns.UI.MainFrame or not ns.UI.MainFrame:IsInitialized() then
        return false
    end

    local current = self:GetActiveModule()
    if current and current.id ~= target.id then
        self:SafeInvoke(current, "OnDeactivate")
        if current.canvas then
            current.canvas:Hide()
        end
    end

    self.activeModuleId = target.id
    ns.Settings:Set("window", "lastModuleId", target.id)

    local mainFrame = ns.UI.MainFrame
    local headerBar = mainFrame:GetHeaderBar()

    mainFrame:SetPortraitIcon(target.icon)
    mainFrame:SetEmptyStateVisible(false)

    if target.isUnloaded then
        if headerBar then
            headerBar:ResetBreadcrumbs(nil)
        end
        mainFrame:SetReloadPromptVisible(true, target.title)
        mainFrame:SelectTabByModuleId(target.id)
        return true
    end

    mainFrame:SetReloadPromptVisible(false)

    if headerBar then
        headerBar:ResetBreadcrumbs(function()
            self:ShowModuleHome(target)
        end)
    end

    if not target.isInitialized then
        local parentCanvas = mainFrame:GetContentCanvas()
        local moduleCanvas = CreateFrame("Frame", nil, parentCanvas)
        moduleCanvas:SetAllPoints(parentCanvas)
        target.canvas = moduleCanvas
        target.isInitialized = true
        self:SafeInvoke(target, "OnInitialize", moduleCanvas, headerBar)
    end

    if target.canvas then
        target.canvas:Show()
    end

    self:SafeInvoke(target, "OnActivate", target.canvas, headerBar)
    mainFrame:SelectTabByModuleId(target.id)
    return true
end

--- Shows a module's root page (`OnHome`, or `OnActivate` for modules without one).
--- @param module table|nil
function ModuleRegistry:ShowModuleHome(module)
    if not module or not module.isInitialized then
        return
    end
    local headerBar = ns.UI.MainFrame and ns.UI.MainFrame:GetHeaderBar()
    local method = module.OnHome and "OnHome" or "OnActivate"
    self:SafeInvoke(module, method, module.canvas, headerBar)
end

--- Shows the active module's root page.
function ModuleRegistry:ShowActiveModuleHome()
    self:ShowModuleHome(self:GetActiveModule())
end

--- Activates the first enabled module that wants focus when the window opens
--- (for example, Dungeons while the player is inside a dungeon).
--- @return boolean focused
function ModuleRegistry:FocusModuleForWindowShow()
    for _, module in ipairs(self:GetOrderedModules()) do
        if not module.isUnloaded and self:SafeInvoke(module, "WantsWindowFocus") == true
            and self:ActivateModule(module.id) then
            self:SafeInvoke(module, "OnWindowFocus")
            return true
        end
    end
    return false
end

--- Dispatches a search query from the header search box to the active module.
--- @param queryText string
function ModuleRegistry:DispatchSearch(queryText)
    local active = self:GetActiveModule()
    if not active then
        return
    end
    self:SafeInvoke(active, "OnSearch", queryText or "")
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.ModuleRegistry)
