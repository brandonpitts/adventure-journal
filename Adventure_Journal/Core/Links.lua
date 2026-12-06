-- ============================================================================
-- Adventure Journal - Core/Links.lua
-- Opens the Journal to a page from anywhere (a map pin, another tab): opens
-- the window, switches to the page's tab and opens the page there. The one
-- way a module reaches another module's pages.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- The ID of the module whose tab shows instances of `instanceType` (its template's), or nil
local function moduleFor(instanceType)
    for _, module in ipairs(ns.ModuleRegistry:GetAllModules()) do
        if instanceType and module.definition.instanceType == instanceType then
            return module.id
        end
    end
    return nil
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local Links = {}

--- Whether an instance (or wing) can be opened: its tab's module is on. `key`: an instance map ID or wing key.
--- @param key number|string
--- @return boolean
function Links:CanOpenInstance(key)
    local target = ns.Data.InstanceAccess:GetInstance(key)
    local moduleId = target and moduleFor(target.instanceType)
    return moduleId ~= nil and ns.ModuleRegistry:IsModuleEnabled(moduleId)
end

--- Opens a boss's page: its dungeon or raid (or wing) on its tab, the boss selected. `encounterKey`: its
--- EncounterStore key. Returns whether it opened (as OpenInstance).
--- @param instanceKey number|string
--- @param encounterKey number|string
--- @return boolean
function Links:OpenEncounter(instanceKey, encounterKey)
    if not self:OpenInstance(instanceKey) then
        return false
    end
    local target = ns.Data.InstanceAccess:GetInstance(instanceKey)
    ns.ModuleRegistry:GetModule(moduleFor(target.instanceType)).definition:SelectEncounter(encounterKey)
    return true
end

--- Opens a dungeon or raid (or a wing, with its instance in the breadcrumbs) on its tab. `key`: an instance map ID
--- or wing key. Returns whether it opened: false when the instance is unknown or its tab is off.
--- @param key number|string
--- @return boolean
function Links:OpenInstance(key)
    local target = ns.Data.InstanceAccess:GetInstance(key)
    local moduleId = target and moduleFor(target.instanceType)
    if not (moduleId and ns.ModuleRegistry:IsModuleEnabled(moduleId)) then
        return false
    end
    ns.UI.MainFrame:Show()
    if not ns.ModuleRegistry:ActivateModule(moduleId) then
        return false
    end
    ns.ModuleRegistry:GetModule(moduleId).definition:OpenInstance(target)
    return true
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Links = Links
