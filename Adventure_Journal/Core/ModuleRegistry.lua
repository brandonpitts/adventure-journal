-- ============================================================================
-- Adventure Journal - Core/ModuleRegistry.lua
-- The module registration contract, the modules' order, the installed and
-- enabled lists, and xpcall sandboxing. ModuleLoading.lua adds turning modules
-- on and off (and unloading them); ModuleActivation.lua switching between tabs.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local type = type
local tonumber = tonumber
local tostring = tostring
local table = table
local ipairs = ipairs
local xpcall = xpcall
local CallErrorHandler = CallErrorHandler

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local DEFAULT_MODULE_ORDER = 100

--- Returns the effective sort order for a module (`module.defaultOrder`).
local function getEffectiveOrder(module)
    return module.defaultOrder or DEFAULT_MODULE_ORDER
end

--- Comparator for sorting modules left-to-right by effective order then `title`.
--- Utility modules (`isUtility == true`) are pinned to the bottom.
local function compareModules(a, b)
    local aUtil = (a.isUtility == true)
    local bUtil = (b.isUtility == true)
    if aUtil ~= bUtil then
        return not aUtil
    end
    local orderA = getEffectiveOrder(a)
    local orderB = getEffectiveOrder(b)
    if orderA ~= orderB then
        return orderA < orderB
    end
    return (a.title or "") < (b.title or "")
end

--- Returns the method's results after a successful `xpcall`, nothing after an error.
local function successResults(ok, ...)
    if ok then
        return ...
    end
end

--- Safely invokes a method on a module using `xpcall` so that an
--- error in one module never breaks the Journal. Returns the method's results.
--- @param module table
--- @param methodName string
local function safeInvokeModule(module, methodName, ...)
    if type(module) ~= "table" then
        return
    end
    local fn = module[methodName]
    if type(fn) ~= "function" then
        return
    end

    return successResults(xpcall(fn, CallErrorHandler, module, ...))
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local ModuleRegistry = {
    modulesById = {},
    orderedModules = {},
    activeModuleId = nil,
}

--- Validates and registers a module with the Journal.
--- @param moduleDef table `{ id, title, order?, description?, icon?, defaultDisabled?, OnInitialize?, OnActivate?,
---   OnDeactivate?, OnSearch?, OnHome?, WantsWindowFocus?, OnWindowFocus? }`
---   * `OnActivate`: the tab was selected; may restore the page the user left open.
---   * `OnHome`: the Home breadcrumb was clicked; show the module's root page (falls back to `OnActivate`).
---   * `WantsWindowFocus`: return true to become the active tab when the window opens.
---   * `OnWindowFocus`: called after the module was activated because it wanted focus.
--- @return boolean success, string|nil errorMessage
function ModuleRegistry:Register(moduleDef)
    if type(moduleDef) ~= "table" then
        return false, "RegisterModule expected a table."
    end

    local id = moduleDef.id
    local title = moduleDef.title
    if type(id) ~= "string" or id == "" then
        return false, "Module definition requires a non-empty string 'id'."
    end
    if type(title) ~= "string" or title == "" then
        return false, "Module '" .. id .. "' requires a non-empty string 'title'."
    end
    if self.modulesById[id] then
        return false, "Module '" .. id .. "' is already registered."
    end

    local defaultOrder = tonumber(moduleDef.order) or DEFAULT_MODULE_ORDER
    local isUtility = (moduleDef.isUtility == true)
    local hasTab = (moduleDef.hasTab == true) or (not isUtility)
    local module = {
        id = id,
        title = title,
        addonName = tostring(moduleDef.addonName or ("Journal_" .. title)),
        description = moduleDef.description,
        icon = moduleDef.icon or ns.UI.Styles.ASSETS.JOURNAL_ICON,
        defaultOrder = defaultOrder,
        isUtility = isUtility,
        hasTab = hasTab,
        OnInitialize = moduleDef.OnInitialize,
        OnActivate = moduleDef.OnActivate,
        OnDeactivate = moduleDef.OnDeactivate,
        OnSearch = moduleDef.OnSearch,
        OnHome = moduleDef.OnHome,
        WantsWindowFocus = moduleDef.WantsWindowFocus,
        OnWindowFocus = moduleDef.OnWindowFocus,
        isInitialized = false,
        canvas = nil,
        -- The module's own definition, for its other public methods (e.g. Dungeons' OpenInstance)
        definition = moduleDef,
    }

    if moduleDef.defaultDisabled == true then
        ns.Settings:SetModuleDefaultDisabled(id)
    end

    self.modulesById[id] = module
    self.orderedModules[#self.orderedModules + 1] = module
    self:ResortModules()

    if ns.UI.MainFrame and ns.UI.MainFrame:IsInitialized() then
        ns.UI.MainFrame:OnModulesChanged()
    end
    ns.UI.SettingsPanel:Refresh()

    return true, nil
end

--- Re-sorts `self.orderedModules` by each module's `defaultOrder`.
function ModuleRegistry:ResortModules()
    table.sort(self.orderedModules, compareModules)
end

--- Calls `module`'s `methodName` inside xpcall, so an error in one module never breaks the Journal. Returns the
--- method's results (nothing after an error, or when the module has no such method).
function ModuleRegistry:SafeInvoke(module, methodName, ...)
    return safeInvokeModule(module, methodName, ...)
end

--- @param moduleId string
--- @return table|nil
function ModuleRegistry:GetModule(moduleId)
    return self.modulesById[moduleId]
end

--- Whether a module is installed, loaded and switched on.
--- @param moduleId string
--- @return boolean
function ModuleRegistry:IsModuleEnabled(moduleId)
    local module = self.modulesById[moduleId]
    return module ~= nil and not module.isUnloaded and not ns.Settings:IsModuleDisabled(moduleId)
end

--- Returns all installed/registered modules in their current sort order (including disabled ones).
--- @return table[]
function ModuleRegistry:GetAllModules()
    self:ResortModules()
    return self.orderedModules
end

--- Returns all enabled tab-bearing modules in their current sort order (including unloaded modules
--- that were just enabled and are awaiting a `/reload` so their tab displays the reload prompt).
--- @return table[]
function ModuleRegistry:GetOrderedModules()
    self:ResortModules()
    local enabled = {}
    for _, module in ipairs(self.orderedModules) do
        if not ns.Settings:IsModuleDisabled(module.id) and (not module.isUtility or module.hasTab) then
            enabled[#enabled + 1] = module
        end
    end
    return enabled
end

--- Returns the catalog of installed and registered Journal modules for Settings,
--- populating strictly from modules present and registered in the modules ecosystem.
--- @return table[]
function ModuleRegistry:GetCatalogModules()
    local list = {}

    for _, live in ipairs(self.orderedModules) do
        local isDisabled = ns.Settings:IsModuleDisabled(live.id)
        local isUnloaded = (live.isUnloaded == true)
        local pendingReload = (isUnloaded and not isDisabled)
        local entry = {
            id = live.id,
            title = live.title,
            addonName = live.addonName,
            icon = live.icon or ns.UI.Styles.ASSETS.JOURNAL_ICON,
            description = live.description or "",
            defaultOrder = live.defaultOrder or DEFAULT_MODULE_ORDER,
            isUtility = (live.isUtility == true) or false,
            hasTab = (live.hasTab == true) or false,
            isUnloaded = isUnloaded,
            pendingReload = pendingReload,
            isEnabled = (not isUnloaded) and (not isDisabled),
        }
        list[#list + 1] = entry
    end

    table.sort(list, compareModules)
    return list
end

--- @return number Count of enabled modules
function ModuleRegistry:GetCount()
    return #self:GetOrderedModules()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.ModuleRegistry = ModuleRegistry
