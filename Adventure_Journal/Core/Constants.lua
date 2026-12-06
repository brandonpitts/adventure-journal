-- ============================================================================
-- Adventure Journal - Core/Constants.lua
-- The addon's name, version and keybinding, the window's dimensions, and the
-- saved settings' defaults. Colors are in Core/UI/Styles.lua, art and sounds
-- in Core/UI/StylesAssets.lua.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local Constants = {
    ADDON_NAME = addonName,
    TITLE = "Adventure Journal",
    VERSION = "1.1.0",
    AUTHOR = "Brandon (Endoria)",

    BINDING_HEADER = "JOURNALBASE",
    BINDING_ACTION = "JOURNALBASE_TOGGLE",

    -- Exact rectangular EncounterJournal dimensions (800 x 496, ~1.61:1 ratio)
    WINDOW = {
        WIDTH = 800,
        HEIGHT = 496,
        HEADER_TOP_Y = -23,
        HEADER_HEIGHT = 33,
        CRUMB_TRACK_LEFT_X = 60,
        CRUMB_TRACK_RIGHT_X = -252,
        CRUMB_TRACK_HEIGHT = 28,
        NAVBAR_SCALE = 0.86,
        SEARCH_WIDTH = 205,
        SEARCH_HEIGHT = 20,
        SEARCH_OFFSET_X = -34,
        GEAR_ICON_SIZE = 20,
        GEAR_OFFSET_X = -8,
        INSET_TOP_OFFSET = -58,
        INSET_BOTTOM_OFFSET = 6,
        INSET_LEFT_OFFSET = 4,
        INSET_RIGHT_OFFSET = -6,
        EMPTY_CARD_WIDTH = 460,
        EMPTY_CARD_HEIGHT = 200,
        DEFAULT_OFFSET_X = 0,
        DEFAULT_OFFSET_Y = 20,
    },

    MINIMAP = {
        SIZE = 31,
        ICON_SIZE = 20,
        BORDER_SIZE = 54,
        RADIUS_OFFSET = 8,
        DEFAULT_ANGLE = 225,
    },

    SETTINGS = {
        CATEGORY_NAME = "Adventure Journal",
        CATEGORY_ID = "JournalBase",
        KEYBIND_BUTTON_WIDTH = 170,
        KEYBIND_BUTTON_HEIGHT = 24,
    },

    -- The saved settings' defaults, by namespace: `Settings:Get(namespace, key)` falls back to these. The same idea
    -- has the same key in every namespace (Dungeons and Raids share their keys; the template's `settings` names the
    -- namespace). Renaming or removing a saved key needs a step in SettingsMigrations.lua.
    DB_DEFAULTS = {
        schemaVersion = 15,
        general = {
            showInAddonCompartment = false,
            enableAdvancedSearch = false,
        },
        minimap = {
            show = true,
            angle = 225,
        },
        window = {
            lastModuleId = "dungeons",
            point = nil,
            lockWindow = false,
            background = "stone",
            showFiligree = true,
        },
        disabledModules = {},
        dungeons = {
            listSort = "level",
            listLayout = "four",
            showFavoritesGroup = true,
            -- Favorite dungeons, account-wide: instance key -> true (right-click a card on the Dungeons tab list)
            favorites = {},
            showBossLevel = true,
            showBossDifficultyColor = true,
            showMinorMonsters = true,
            showChallenges = false,
            showIncompleteBosses = false,
            showOtherFactions = false,
            showOtherClasses = false,
            showOtherRaces = false,
        },
        raids = {
            listSort = "sizeAsc",
            listLayout = "four",
            groupByTier = true,
            showFavoritesGroup = true,
            -- Favorite raids, account-wide: instance key -> true (right-click a card on the Raids tab list)
            favorites = {},
            -- No Settings row: the raid list and boss lists always show levels
            showBossLevel = true,
            -- No Settings row: raid levels are always colored by difficulty
            showBossDifficultyColor = true,
            -- No Settings row: raid boss lists always show minor encounters
            showMinorMonsters = true,
            -- No Settings row: raid boss lists never show a challenge section
            showChallenges = false,
            -- No Settings row: raid boss lists always show encounters known only by name
            showIncompleteBosses = true,
            showOtherFactions = false,
            showOtherClasses = false,
            showOtherRaces = false,
        },
        collectibles = {
            listLayout = "four",
            showOtherFactions = false,
        },
        map_icons = {
            showZoneLevels = true,
            showFishingLevels = true,
            showFlightPaths = true,
            useFactionColorsForFlightPaths = true,
            showEnemyFactionFlightPaths = false,
            showTransports = true,
            showEnemyFactionTransports = false,
            -- When dungeon and raid entrances show on the world map, and their books' Show on Map button
            dungeonIcons = "min_level",
            raidIcons = "min_level",
        },
    },
}

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Constants = Constants
ns.UI = ns.UI or {}

