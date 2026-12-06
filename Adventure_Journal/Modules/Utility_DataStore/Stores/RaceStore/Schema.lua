-- ============================================================================
-- Utility_DataStore - Stores/RaceStore/Schema.lua
--
-- The playable races, keyed by race ID. The sync fills each race from the
-- game's own tables (its faction, the classes it can be), so a race the game
-- makes playable appears here on the next sync. Its home zones (where its
-- class trainers stand) are hand-kept in Overrides.lua: a new race needs only
-- that one entry.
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
    name = "RaceStore",
    kind = "Race",
    liveName = "race",
    fields = {
        faction   = { type = "string", comment = "Alliance or Horde." },
        classes   = { type = "table",  list = true, comment = "Classes the race can be." },
        homeZones = { type = "table",  list = true, links = "ZoneStore",
            comment = "Zones (UI map IDs) of the race's home: its capital and starting zone, where its class trainers "
                .. "stand." },
        homeFactionID = { type = "number",
            comment = "The race's home reputation (faction ID), as its racial mount vendor asks of other races." },
    },
})

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (None required)
