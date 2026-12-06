-- ============================================================================
-- Adventure Journal - Core/SettingsMigrations.lua
-- Upgrades an older saved settings table (JournalBaseDB) to the current
-- schemaVersion, one step per version, so a player's choices carry over when
-- a saved key is renamed or removed. Settings:Init runs it before anything
-- reads a setting. A new step goes at the end, with Constants.DB_DEFAULTS'
-- schemaVersion raised to match.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local type = type
local pairs = pairs
local ipairs = ipairs
local sort = table.sort

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------

--- Moves `t[old]` to `t[new]` (when `old` is saved) and clears `old`.
local function rename(t, old, new)
    if type(t) == "table" and t[old] ~= nil then
        t[new] = t[old]
        t[old] = nil
    end
end

--- The table at `db[key]`, made when missing.
local function namespace(db, key)
    if type(db[key]) ~= "table" then
        db[key] = {}
    end
    return db[key]
end

-- The upgrade steps: `[version] = function(db)` brings a table saved under version - 1 up to `version`
local STEPS = {
    -- Sets the world map's dungeon icons from "always" to "After minimum level"
    [3] = function(db)
        for _, key in ipairs({ "dungeons", "map_icons" }) do
            local saved = db[key]
            if type(saved) == "table" and saved.worldMapDungeonIcons == "always" then
                saved.worldMapDungeonIcons = "min_level"
            end
        end
    end,
    -- Changes nothing (step 8 clears the default landing tab)
    [4] = function() end,
    -- Renames the "plugin" keys to "module" keys
    [5] = function(db)
        local window = namespace(db, "window")
        rename(db, "disabledPlugins", "disabledModules")
        rename(db, "pluginOrder", "moduleOrder")
        window.defaultLandingPluginId = nil
        rename(window, "lastPluginId", "lastModuleId")
        window.homePluginId = nil
    end,
    -- Moves the Quests module's one setting to the Dungeons settings and clears the module's saved settings
    [6] = function(db)
        if type(db.quests) == "table" and db.quests.showBothFactionData ~= nil then
            namespace(db, "dungeons").showBothFactionData = db.quests.showBothFactionData
        end
        db.quests = nil
        if type(db.disabledModules) == "table" then
            db.disabledModules.utility_quests = nil
        end
    end,
    -- Clears the saved tab order (tabs keep a fixed order)
    [7] = function(db)
        db.moduleOrder = nil
    end,
    -- Clears the default landing tab (the window opens on the instance the player is in, else the tab used last)
    [8] = function(db)
        if type(db.window) == "table" then
            db.window.defaultLandingModuleId = nil
        end
    end,
    -- Sets a "legacy" window background to the "forever" theme
    [9] = function(db)
        if type(db.window) == "table" and db.window.background == "legacy" then
            db.window.background = "forever"
        end
    end,
    -- Renames the dungeon "grid" sort and layout to the dungeon "list" keys, keeping their values
    [10] = function(db)
        rename(db.dungeons, "dungeonGridSort", "dungeonListSort")
        rename(db.dungeons, "dungeonGridLayout", "dungeonListLayout")
    end,
    -- Copies the Dungeons' "Show Both Factions' Instance Quests" choice to Raids
    [11] = function(db)
        if type(db.dungeons) == "table" and db.dungeons.showBothFactionData ~= nil then
            namespace(db, "raids").showBothFactionData = db.dungeons.showBothFactionData
        end
    end,
    -- Makes a favorite Blackrock Spire (229) a favorite Lower Blackrock Spire, the half listed on the Dungeons tab
    [12] = function(db)
        local favorites = type(db.dungeons) == "table" and db.dungeons.favoriteDungeons
        if type(favorites) == "table" and favorites[229] then
            favorites[229] = nil
            favorites.lower_blackrock_spire = true
        end
    end,
    -- Gives each setting one name in every namespace (the glossary's rule): renames Dungeons' and Raids' keys to
    -- the shared ones, moves the journal-wide settings under `general`, and keeps one copy of those saved twice
    [13] = function(db)
        local general = namespace(db, "general")
        if db.showInAddonCompartment ~= nil then
            general.showInAddonCompartment = db.showInAddonCompartment
        end
        if db.enableAdvancedSearch ~= nil then
            general.enableAdvancedSearch = db.enableAdvancedSearch
        end
        db.showInAddonCompartment, db.enableAdvancedSearch = nil, nil

        local minimap = namespace(db, "minimap")
        if minimap.show == nil and minimap.hide ~= nil then
            minimap.show = minimap.hide == false
        end
        minimap.hide = nil

        local mapIcons = namespace(db, "map_icons")
        local dungeons, raids = namespace(db, "dungeons"), namespace(db, "raids")
        rename(mapIcons, "worldMapDungeonIcons", "dungeonIcons")
        if mapIcons.dungeonIcons == nil then
            mapIcons.dungeonIcons = dungeons.worldMapDungeonIcons
        end
        -- Clears the old raid icons key; Map Icons' raid icons setting starts at its default
        mapIcons.worldMapRaidIcons = nil

        rename(dungeons, "dungeonListSort", "listSort")
        rename(dungeons, "dungeonListLayout", "listLayout")
        rename(dungeons, "favoriteDungeons", "favorites")
        rename(dungeons, "showDungeonSetChallenges", "showChallenges")
        if dungeons.listSort == "name" then
            dungeons.listSort = "alphabetical"
        end
        rename(raids, "raidListSort", "listSort")
        rename(raids, "raidListLayout", "listLayout")
        rename(raids, "favoriteRaids", "favorites")
        rename(raids, "groupRaidsByTier", "groupByTier")
        for _, saved in ipairs({ dungeons, raids }) do
            rename(saved, "showFavoritesSection", "showFavoritesGroup")
            rename(saved, "showBothFactionData", "showOtherFactions")
            rename(saved, "showAllClassQuests", "showOtherClasses")
            rename(saved, "showAllRaceQuests", "showOtherRaces")
            if saved.showEventBosses == true then
                saved.showEventBosses = "holiday"
            elseif saved.showEventBosses == false then
                saved.showEventBosses = "never"
            end
            saved.hideMinorMonsters = nil
            saved.worldMapDungeonIcons = nil
            saved.worldMapRaidIcons = nil
        end
    end,
    -- Clears the Quests tab's saved settings and its module switch
    [14] = function(db)
        db.quests = nil
        if type(db.disabledModules) == "table" then
            db.disabledModules.quests = nil
        end
    end,
    -- Clears the saved event bosses choice (event bosses are always listed)
    [15] = function(db)
        for _, key in ipairs({ "dungeons", "raids" }) do
            if type(db[key]) == "table" then
                db[key].showEventBosses = nil
            end
        end
    end,
}

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsMigrations = {}

--- Brings `db` (a saved settings table) up to `latest`, running each step past its saved schemaVersion in order.
--- @param db table
--- @param latest number
function SettingsMigrations:Run(db, latest)
    for version = (db.schemaVersion or 0) + 1, latest do
        local step = STEPS[version]
        if step then
            step(db)
        end
        db.schemaVersion = version
    end
end

--- Every step's version, for the offline test.
function SettingsMigrations:Versions()
    local versions = {}
    for version in pairs(STEPS) do
        versions[#versions + 1] = version
    end
    sort(versions)
    return versions
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.SettingsMigrations = SettingsMigrations
