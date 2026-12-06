-- ============================================================================
-- Adventure Journal - Core/Data/MapAccess.lua
-- The data feed for Map Icons' pins and zone labels, from the DataStore:
-- dungeon and raid entrances (LocationStore and InstanceStore), flight points
-- (FlightPointStore), boat, zeppelin and tram stops (TransportStopStore) and
-- zone levels and fishing skill (ZoneStore).
-- Coordinates are 0-1, as the client's map API uses.
--   entrance pin:  kind ("Dungeon" | "Raid"), instanceKey (map ID or wing slug), name, x, y, minLevel, maxLevel
--   flight pin:    kind = "FlightPath", faction ("Alliance" | "Horde" | "Neutral"), name, x, y
--   transport pin: kind = "Transport", vehicle ("boat" | "zeppelin" | "tram" | "air"), faction (as a flight pin's),
--                  name, destinationNames (list), x, y
--   zone:          minLevel, maxLevel, fishing
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local PIN_KIND = { dungeon = "Dungeon", raid = "Raid" }

-- Stores come through StoreAccess, nil while the DataStore is off; every public call checks first
local StoreAccess = ns.Data.StoreAccess

-- Levels of an instance or wing; an instance with wings spans its wings
local function levelRange(instances, key)
    local record = instances:Get(key)
    local minLevel, maxLevel = record.minLevel, record.maxLevel
    if not record.instanceID then
        for _, wingKey in ipairs(instances:FindBy("instanceID", key)) do
            local wing = instances:Get(wingKey)
            if wing.minLevel and (not minLevel or wing.minLevel < minLevel) then minLevel = wing.minLevel end
            if wing.maxLevel and (not maxLevel or wing.maxLevel > maxLevel) then maxLevel = wing.maxLevel end
        end
    end
    return minLevel, maxLevel
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MapAccess = {}

--- A map point for the Pin to Map button, `{ mapID, x, y, label }`, at `spot` (a spawn's or an entrance's
--- `{ uiMapID, x, y }`), named `label`; nil without a spot.
function MapAccess:PointAt(spot, label)
    return spot and { mapID = spot.uiMapID, x = spot.x, y = spot.y, label = label } or nil
end

--- Dungeon and raid entrance pins on one map.
function MapAccess:GetEntrancePins(uiMapID)
    local locations, instances = StoreAccess:Get("LocationStore"), StoreAccess:Get("InstanceStore")
    local pins = {}
    if not locations or not instances then
        return pins
    end
    for _, key in ipairs(locations:FindBy("uiMapID", uiMapID)) do
        local entrance = locations:Get(key)
        local instance = entrance.kind == "entrance" and instances:Get(entrance.instanceID)
        -- An entrance known only by its zone has no point to pin
        if instance and entrance.x and entrance.y then
            local instanceKey = entrance.wingKey or entrance.instanceID
            local minLevel, maxLevel = levelRange(instances, instanceKey)
            -- A separate entry (a wing with its own type, e.g. Upper Blackrock Spire) pins as its own type
            local wing = entrance.wingKey and instances:Get(entrance.wingKey)
            pins[#pins + 1] = {
                kind = PIN_KIND[(wing and wing.type) or instance.type] or "Dungeon", instanceKey = instanceKey,
                name = locations:GetLabel(key), x = entrance.x, y = entrance.y,
                minLevel = minLevel, maxLevel = maxLevel,
            }
        end
    end
    return pins
end

--- Flight point pins on one map.
function MapAccess:GetFlightPins(uiMapID)
    local flights = StoreAccess:Get("FlightPointStore")
    local pins = {}
    for _, key in ipairs(flights and flights:FindBy("uiMapID", uiMapID) or {}) do
        local node = flights:Get(key)
        -- A flight point without a place has nothing to pin
        if node.x and node.y then
            pins[#pins + 1] = {
                kind = "FlightPath", faction = node.faction or "Neutral",
                name = flights:GetLabel(key), x = node.x, y = node.y,
            }
        end
    end
    return pins
end

--- Boat, zeppelin and tram stop pins on one map.
function MapAccess:GetTransportPins(uiMapID)
    local stops = StoreAccess:Get("TransportStopStore")
    local pins = {}
    for _, key in ipairs(stops and stops:FindBy("uiMapID", uiMapID) or {}) do
        local stop = stops:Get(key)
        local destinationNames = {}
        for i, destinationKey in ipairs(stop.destinationKeys) do
            destinationNames[i] = stops:GetLabel(destinationKey)
        end
        pins[#pins + 1] = {
            kind = "Transport", vehicle = stop.vehicle, faction = stop.faction or "Neutral",
            name = stops:GetLabel(key), destinationNames = destinationNames, x = stop.x, y = stop.y,
        }
    end
    return pins
end

--- A zone's levels and fishing skill, or nil when the zone isn't in ZoneStore.
function MapAccess:GetZone(uiMapID)
    local zones = StoreAccess:Get("ZoneStore")
    local zone = zones and zones:Get(uiMapID)
    if not zone then
        return nil
    end
    return { minLevel = zone.minLevel, maxLevel = zone.maxLevel, fishing = zone.fishingSkill }
end

--- Every zone ZoneStore knows, as uiMapID -> zone (for matching zones by their map name).
function MapAccess:GetZones()
    local zones = StoreAccess:Get("ZoneStore")
    local result = {}
    if zones then
        for key in zones:EachKey() do
            result[key] = self:GetZone(key)
        end
    end
    return result
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Data = ns.Data or {}
ns.Data.MapAccess = MapAccess
