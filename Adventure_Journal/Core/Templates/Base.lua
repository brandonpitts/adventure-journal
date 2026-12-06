-- ============================================================================
-- Adventure Journal - Core/Templates/Base.lua
-- The base template every other template extends: the words they all share
-- (level tags, loading items, the meta line's separator, the Pin to Map
-- tooltips), the window's own words (Templates:BaseText: the breadcrumbs'
-- Home, the empty and reload screens, the minimap and compartment tooltips,
-- Map Icons' pins and zone labels) and the card list's layouts (the list
-- layout setting).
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
-- Template Definition
ns.Templates:Register("base", {
    slots = {},
    -- A faction's name (text key), by the faction the stores name ("Alliance", "Horde"); none for "Both"
    factionNames = { Alliance = "factionAlliance", Horde = "factionHorde" },
    layout = {
        -- Card layouts across the list's 730 px (the list layout setting). centered: the name in capitals and the
        -- second line centered on the card; otherwise the name on the left over the second line.
        list = {
            LAYOUTS = {
                two_compact = { columns = 2, width = 358, height = 67 },
                two_large = { columns = 2, width = 358, height = 88 },
                three = { columns = 3, width = 234, height = 67 },
                four = { columns = 4, width = 172, height = 88, centered = true, noFade = true },
            },
            DEFAULT_LAYOUT = "four",
            GAP_X = 14, GAP_Y = 12, START_X = 6, START_Y = -8,
            SCROLL_TOP_Y = -8, SCROLL_BOTTOM_Y = 8, SCROLL_LEFT_X = 12, SCROLL_RIGHT_X = -28,
            -- A card without art: the question mark in its corner (false: plain black)
            MISSING_ART_ICON = true,
        },
    },
    text = {
        level = "Lv %s",
        -- A level range ("18-23")
        levelRange = "%d-%d",
        loading = "Loading...",
        unnamedItem = "Item #%s",
        factionAlliance = "Alliance",
        factionHorde = "Horde",
        -- Between the parts of a meta line ("Lv 24 • Westfall")
        metaSeparator = " • ",
        pinTitle = "Pin to Map",
        pinCoords = "Coordinates: %.1f, %.1f",
        pinHint = "<Left-click to set waypoint and open the World Map>",
        pinUnavailable = "Pin Unavailable",
        -- A list card's tooltip, last (a dungeon, a raid, a collection)
        listOpen = "<Left-click to open>",
        -- The window: the breadcrumbs' first step, the gear's tooltip, the empty and reload screens
        crumbHome = "Home",
        settingsButton = "Journal Settings",
        noModules = "No Journal modules are currently active.",
        reloadTitle = "Reload Required to Enable This",
        reloadModule = "%s is currently unloaded from memory.\nReload your UI (/reload) to load this module.",
        reloadUnnamed = "This module's data is currently unloaded from memory.\nReload your UI (/reload) to load "
            .. "this module.",
        reloadButton = "Reload UI",
        -- The minimap button's and the addon compartment's tooltips (click hints, style rule 9)
        minimapToggle = "<Left-click to toggle the Journal>",
        minimapToggleBound = "<Left-click to toggle the Journal (%s)>",
        minimapSettings = "<Right-click to open Settings>",
        minimapDrag = "<Drag to move this button>",
        compartmentToggle = "<Left-click to toggle Adventure Journal>",
        compartmentSettings = "<Right-click to open Settings>",
        -- Map Icons: an entrance pin's tooltip (its kind, its level or level range and click hint), a flight path
        -- pin's, and the zone labels' fishing line
        mapDungeon = "Dungeon",
        mapRaid = "Raid",
        mapLevel = "Level %s",
        mapOpenJournal = "<Left-click to open Adventure Journal>",
        mapFlightPath = "Flight Path",
        mapFlightAlliance = "Alliance Flight Path",
        mapFlightHorde = "Horde Flight Path",
        mapFlightNeutral = "Neutral Flight Path",
        -- A transport pin's faction, its vehicle line (filled with the faction) and a line per destination
        mapAlliance = "Alliance",
        mapHorde = "Horde",
        mapNeutral = "Neutral",
        mapBoat = "%s Boat",
        mapZeppelin = "%s Zeppelin",
        mapTram = "%s Tram",
        mapAirTransport = "%s Air Transport",
        mapTransportTo = "To %s",
        zoneFishing = "Fishing %s",
    },
})

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Registered with ns.Templates)
