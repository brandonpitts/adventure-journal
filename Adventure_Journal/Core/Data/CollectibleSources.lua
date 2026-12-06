-- ============================================================================
-- Adventure Journal - Core/Data/CollectibleSources.lua
-- Where a collectible comes from, for its page and the header search: a
-- drop's boss, creature or dungeon (its place, level, portrait and map point),
-- and a vendor (their title, zone, portrait and map point, and a racial
-- mount vendor's race).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local tostring = tostring

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local StoreAccess = ns.Data.StoreAccess

-- Exalted, in reputation points as quests and items count them
local EXALTED = 42000

-- An NPC's level text: "58" or "58-60"; nil when unknown
local function npcLevel(npc)
    if not npc.minLevel then
        return nil
    end
    if npc.maxLevel and npc.maxLevel ~= npc.minLevel then
        return npc.minLevel .. "-" .. npc.maxLevel
    end
    return tostring(npc.minLevel)
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectibleAccess = ns.Data.CollectibleAccess

--- Where a drop comes from, for its page: `{ who (the boss's or creature's name; nil for a dungeon-wide drop),
--- place (the dungeon's or raid's full name, else the creature's zone), level (the place's or creature's level
--- text, such as "58-60"), minLevel, point ({ mapID, x, y, label }: the entrance, else the creature's
--- first spot; nil when unknown), inside (the creature stands inside an instance), portrait (an encounter view for
--- the boss's portrait and dragon, InstanceAccess:BuildEncounter; for a creature, its display and no dragon),
--- instanceKey and encounterKey (a boss's: its dungeon or wing, and its EncounterStore key, to open its page) }`.
function CollectibleAccess:DescribeDrop(drop)
    local Instances, Map = ns.Data.InstanceAccess, ns.Data.MapAccess
    if drop.kind == "npc" then
        local npcs = StoreAccess:Get("NpcStore")
        local npc = npcs:Get(drop.key) or {}
        local spawn = npc.spawns and npc.spawns[1]
        local name = npcs:GetLabel(drop.key)
        return { who = name, place = spawn and StoreAccess:Get("ZoneStore"):GetLabel(spawn.uiMapID),
            level = npcLevel(npc), minLevel = npc.minLevel, inside = npc.instanceID ~= nil,
            portrait = { displayID = npc.displayID, isMinor = true }, point = Map:PointAt(spawn, name) }
    end
    local key, who, portrait = drop.key, nil, nil
    if drop.kind == "encounter" then
        local encounters = StoreAccess:Get("EncounterStore")
        local record = encounters:Get(drop.key)
        key, who = record and (record.wingKey or record.instanceID), encounters:GetLabel(drop.key)
        portrait = record and Instances:BuildEncounter(drop.key, record)
    end
    local instance = key and Instances:GetInstance(key)
    if not instance then
        return { who = who, portrait = portrait }
    end
    local entrance = Instances:GetEntrance(instance)
    return { who = who, portrait = portrait, instanceKey = key,
        encounterKey = drop.kind == "encounter" and drop.key or nil,
        place = instance.fullName or instance.name, level = instance.level, minLevel = instance.minLevel,
        point = Map:PointAt(entrance, entrance and entrance.name) }
end

--- A vendor, for a vendor's page: `{ who, title (their title: "Horse Breeder"), place (the zone of their first
--- spot), point ({ mapID, x, y, label }, nil when unknown), portrait (their display, no dragon) }`.
function CollectibleAccess:DescribeVendor(npcID)
    local npcs = StoreAccess:Get("NpcStore")
    local npc = npcs:Get(npcID) or {}
    local spawn = npc.spawns and npc.spawns[1]
    local name = npcs:GetLabel(npcID)
    return { who = name, title = npc.title, place = spawn and StoreAccess:Get("ZoneStore"):GetLabel(spawn.uiMapID),
        portrait = { displayID = npc.displayID, isMinor = true }, point = ns.Data.MapAccess:PointAt(spawn, name) }
end

--- The race a racial mount vendor among `npcIDs` sells to at any standing, with what the faction's other races
--- need: `{ raceID, reputation = { factionID, min } }` (Exalted with the race's home faction); nil when none is.
function CollectibleAccess:VendorRace(npcIDs)
    local npcs, races = StoreAccess:Get("NpcStore"), StoreAccess:Get("RaceStore")
    for _, npcID in ipairs(npcIDs) do
        local npc = npcs:Get(npcID)
        local race = npc and npc.vendorRaceID and races:Get(npc.vendorRaceID)
        if race and race.homeFactionID then
            return { raceID = npc.vendorRaceID, reputation = { factionID = race.homeFactionID, min = EXALTED } }
        end
    end
    return nil
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.Data.CollectibleAccess)
