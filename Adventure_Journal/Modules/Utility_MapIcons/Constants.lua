-- ============================================================================
-- Utility_MapIcons - Constants.lua
-- The module's name, the pins' atlases, sizes and map layers. Their colors
-- are in Core/UI/Styles.lua.
-- ============================================================================
local addonName, parent = ...
local ns = parent.MapIcons or {} ; parent.MapIcons = ns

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
-- Constants Definition
local Constants = {
    ADDON_NAME = addonName,
    MODULE_ID = "map_icons",
    TITLE = "Map Icons",

    -- Native Blizzard Atlas Identifiers
    ATLAS = {
        DUNGEON = "Dungeon",
        RAID = "Raid",
        TAXI_NEUTRAL = "TaxiNode_Neutral",
        TAXI_ALLIANCE = "TaxiNode_Alliance",
        TAXI_HORDE = "TaxiNode_Horde",
    },

    -- A transport stop's atlas by faction
    TRANSPORT_ATLAS = {
        Alliance = "TaxiNode_Continent_Alliance",
        Horde = "TaxiNode_Continent_Horde",
        Neutral = "TaxiNode_Continent_Neutral",
    },

    -- The Styles color of a flight path's or transport stop's faction line (its tooltip)
    FACTION_COLOR = { Alliance = "MAP_FLIGHT_ALLIANCE", Horde = "MAP_FLIGHT_HORDE", Neutral = "GOLD" },

    -- Pin dimensions on the World Map canvas
    PIN = {
        SIZE = 42,
        FLIGHT_SIZE = 30,
        TRANSPORT_SIZE = 34,
        HIT_SCALE = 0.8,
        POI_SCALE = 0.70,
        -- Blizzard map pin layers (WorldMapFrame:GetPinFrameLevelsManager()); all sit below the player arrow
        FRAME_LEVEL_TYPES = {
            Dungeon = "PIN_FRAME_LEVEL_DUNGEON_ENTRANCE",
            FlightPath = "PIN_FRAME_LEVEL_FLIGHT_POINT",
            Transport = "PIN_FRAME_LEVEL_FLIGHT_POINT",
        },
    },
}

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Constants = Constants
