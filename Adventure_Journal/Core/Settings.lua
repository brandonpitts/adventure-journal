-- ============================================================================
-- Adventure Journal - Core/Settings.lua
-- The saved settings (JournalBaseDB): one way to read and write them, Get and
-- Set by namespace and key, with defaults from Constants.DB_DEFAULTS; turning
-- modules on and off; and the change listeners. An older saved table is
-- upgraded by SettingsMigrations.lua before anything reads it.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local type = type
local pairs = pairs
local ipairs = ipairs
local xpcall = xpcall
local tremove = table.remove
local CallErrorHandler = CallErrorHandler

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local DEFAULTS = ns.Constants.DB_DEFAULTS

-- Modules that start disabled until the user enables them: moduleId -> true (filled as modules register)
local defaultDisabledModules = {}
-- Functions called after every setting change: fn(namespace, key, value)
local changeListeners = {}

--- Makes every table `defaults` holds in `saved` (a namespace, or a table-valued setting such as favorites), so a
--- table read through Get is the saved one and never the defaults' own. Single values are left to Get's fallback,
--- so a changed default reaches everyone who never chose otherwise.
local function ensureTables(defaults, saved)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(saved[key]) ~= "table" then
                saved[key] = {}
            end
            ensureTables(value, saved[key])
        end
    end
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local Settings = {
    db = nil,
}

--- Loads `JournalBaseDB` on ADDON_LOADED: upgrades an older one, then makes its namespaces.
function Settings:Init()
    local db = _G.JournalBaseDB
    if type(db) ~= "table" then
        db = { schemaVersion = DEFAULTS.schemaVersion }
        _G.JournalBaseDB = db
    end
    ensureTables(DEFAULTS, db)
    ns.SettingsMigrations:Run(db, DEFAULTS.schemaVersion)
    ensureTables(DEFAULTS, db)
    self.db = db
end

--- The saved table, loading it first when something reads a setting before ADDON_LOADED.
--- @return table
function Settings:GetStore()
    if not self.db then
        self:Init()
    end
    return self.db
end

--- A saved setting (`namespace` "general", "window", "minimap", "dungeons", "raids", "collectibles", "map_icons"), else
--- its default from Constants.DB_DEFAULTS.
--- @param namespace string
--- @param key string
--- @return any
function Settings:Get(namespace, key)
    local saved = self:GetStore()[namespace]
    if type(saved) == "table" and saved[key] ~= nil then
        return saved[key]
    end
    local defaults = DEFAULTS[namespace]
    if type(defaults) == "table" then
        return defaults[key]
    end
    return nil
end

--- Saves a setting and tells the change listeners.
--- @param namespace string
--- @param key string
--- @param value any
function Settings:Set(namespace, key, value)
    local store = self:GetStore()
    if type(store[namespace]) ~= "table" then
        store[namespace] = {}
    end
    store[namespace][key] = value
    self:NotifyChange(namespace, key, value)
end

--- Returns whether a registered module (`moduleId`) is disabled by the user in Settings.
--- @param moduleId string
--- @return boolean
function Settings:IsModuleDisabled(moduleId)
    if type(moduleId) ~= "string" or moduleId == "" then
        return false
    end
    local saved = self:GetStore().disabledModules[moduleId]
    if saved == nil then
        return defaultDisabledModules[moduleId] == true
    end
    return saved == true
end

--- Marks a module as disabled until the user enables it (a module's `defaultDisabled`).
--- @param moduleId string
function Settings:SetModuleDefaultDisabled(moduleId)
    defaultDisabledModules[moduleId] = true
end

--- Enables or disables a registered module (`moduleId`) in Settings.
--- @param moduleId string
--- @param isDisabled boolean
function Settings:SetModuleDisabled(moduleId, isDisabled)
    if type(moduleId) ~= "string" or moduleId == "" then
        return
    end
    -- An enabled module is saved as false, so a module that starts disabled stays enabled once chosen
    self:GetStore().disabledModules[moduleId] = isDisabled and true or false
end

--- Calls `fn(namespace, key, value)` after every setting change. Returns `fn`.
function Settings:AddChangeListener(fn)
    changeListeners[#changeListeners + 1] = fn
    return fn
end

--- Stops calling `fn` on setting changes.
function Settings:RemoveChangeListener(fn)
    for i = #changeListeners, 1, -1 do
        if changeListeners[i] == fn then
            tremove(changeListeners, i)
        end
    end
end

--- Tells every listener a setting changed. One failing listener doesn't stop the others.
function Settings:NotifyChange(namespace, key, value)
    for _, fn in ipairs(changeListeners) do
        xpcall(fn, CallErrorHandler, namespace, key, value)
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Settings = Settings
