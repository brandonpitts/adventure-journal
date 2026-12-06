-- ============================================================================
-- Adventure Journal - Core/ModuleLoading.lua
-- Turning modules on and off: a disabled module is unloaded from memory (at
-- login, or the moment it is turned off); one turned back on loads on the
-- next /reload.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local collectgarbage = collectgarbage

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local ModuleRegistry = ns.ModuleRegistry

--- Immediately unloads a module's data tables, event frames, and UI controllers from memory,
--- marking it as unloaded so re-enabling requires a UI `/reload`.
--- @param moduleId string
--- @param skipGC boolean|nil
function ModuleRegistry:UnloadModule(moduleId, skipGC)
    local module = self.modulesById[moduleId]
    if not module or module.isUnloaded then
        return
    end

    self:SafeInvoke(module, "OnUnload")

    if module.canvas then
        module.canvas:Hide()
    end

    module.canvas = nil
    module.isInitialized = false
    module.isUnloaded = true
    module.OnInitialize = nil
    module.OnActivate = nil
    module.OnDeactivate = nil
    module.OnSearch = nil
    module.OnHome = nil
    module.WantsWindowFocus = nil
    module.OnWindowFocus = nil
    module.OnUnload = nil

    if not skipGC and collectgarbage then
        collectgarbage("collect")
    end
end

--- Purges all disabled modules from memory at `ADDON_LOADED` time so disabled modules
--- consume zero runtime memory until the user re-enables them and executes a `/reload`.
function ModuleRegistry:PurgeDisabledModules()
    local purgedAny = false
    for _, module in ipairs(self.orderedModules) do
        if ns.Settings:IsModuleDisabled(module.id) and not module.isUnloaded then
            self:UnloadModule(module.id, true)
            purgedAny = true
        end
    end
    if purgedAny and collectgarbage then
        collectgarbage("collect")
    end
end

--- Enables or disables an installed module. Disabling a module immediately unloads its data
--- and UI from memory; re-enabling an unloaded module stages it for the next UI `/reload`.
--- @param moduleId string
--- @param isEnabled boolean
function ModuleRegistry:SetModuleEnabled(moduleId, isEnabled)
    local module = self.modulesById[moduleId]
    if not module then
        return
    end

    ns.Settings:SetModuleDisabled(moduleId, not isEnabled)

    if not isEnabled then
        if self.activeModuleId == moduleId then
            self:ActivateDefaultModule()
        end

        self:UnloadModule(moduleId)
    elseif not self.activeModuleId and (not module.isUtility or module.hasTab) then
        self:ActivateModule(moduleId)
    end

    if ns.UI.MainFrame and ns.UI.MainFrame:IsInitialized() then
        ns.UI.MainFrame:OnModulesChanged()
    end
    ns.UI.SettingsPanel:Refresh()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.ModuleRegistry)
