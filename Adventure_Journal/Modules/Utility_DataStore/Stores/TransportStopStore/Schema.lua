-- ============================================================================
-- Utility_DataStore - Stores/TransportStopStore/Schema.lua
--
-- A transport stop is where a boat, zeppelin or tram takes on passengers:
-- Menethil Harbor's docks, the zeppelin tower outside Orgrimmar, the Deeprun
-- Tram's stations. Keyed by slug. Holds the zone map it's drawn on, where, and
-- the stops it goes to. A stop drawn on two zone maps has a record for each.
-- Positions come from the client's TaxiPathNode table (a path's nodes with a
-- delay are its stops; zeppelins at one tower share a stop, midway between)
-- and, for the tram, its AreaTrigger table.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local DataStore = ns.DataStore

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
-- Store Definition
DataStore.StoreBase:New({
    name = "TransportStopStore",
    kind = "Transport Stop",
    fields = {
        vehicle = { type = "string", required = true,
            comment = "boat, zeppelin, tram, or air (an air transport)." },
        uiMapID = { type = "number", required = true, links = "ZoneStore", comment = "The zone map it's drawn on." },
        x       = { type = "number", required = true, comment = "Position on the map, 0-1." },
        y       = { type = "number", required = true, comment = "Position on the map, 0-1." },
        destinationKeys = { type = "table", required = true, list = true, links = "TransportStopStore",
            comment = "The stops it goes to." },
    },
})

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (None required)
