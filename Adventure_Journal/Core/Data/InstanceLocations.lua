-- ============================================================================
-- Adventure Journal - Core/Data/InstanceLocations.lua
-- Where instances are, for the instance data feed (InstanceAccess): an
-- instance's or wing's entrance on the world map, whether a Map Icons
-- setting shows it at the player's level, and the instance (and wing, by the
-- subzone under the minimap) the player is standing in.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- Our instance types and the client's names for them (GetInstanceInfo)
local CLIENT_INSTANCE_TYPE = { dungeon = "party", raid = "raid" }

local StoreAccess = ns.Data.StoreAccess

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local InstanceAccess = ns.Data.InstanceAccess

--- The entrance record key for an instance view: the wing's own door, else the instance's; an instance whose
--- doors all belong to wings uses its first wing's.
function InstanceAccess:GetEntranceKey(view)
    local locations = StoreAccess:Get("LocationStore")
    if not locations or not view then
        return nil
    end
    if view.wingKey then
        for _, key in ipairs(locations:FindBy("wingKey", view.wingKey)) do
            if locations:Get(key).kind == "entrance" then
                return key
            end
        end
    end
    for _, key in ipairs(locations:FindBy("instanceID", view.instanceID)) do
        local record = locations:Get(key)
        if record.kind == "entrance" and (not record.wingKey or record.wingKey == view.wingKey) then
            return key
        end
    end
    if view.wingKey then
        return nil
    end
    local instances = StoreAccess:Get("InstanceStore")
    local wingKeys = instances and instances:FindBy("instanceID", view.instanceID) or {}
    local firstWing
    for _, wingKey in ipairs(wingKeys) do
        if not firstWing or (instances:Get(wingKey).order or 0) < (instances:Get(firstWing).order or 0) then
            firstWing = wingKey
        end
    end
    return firstWing and self:GetEntranceKey({ wingKey = firstWing, instanceID = view.instanceID })
end

--- The entrance's map point: { uiMapID, x, y, name }, or nil.
function InstanceAccess:GetEntrance(view)
    local key = self:GetEntranceKey(view)
    local record = key and StoreAccess:Get("LocationStore"):Get(key)
    if not record or not record.uiMapID then
        return nil
    end
    return { uiMapID = record.uiMapID, x = record.x, y = record.y, name = view.fullName }
end

--- The wing (or separate entry) whose region (named subzone, LocationStore) is `subzone`, or nil.
--- @param instanceID number
--- @param subzone string|nil the name under the minimap
function InstanceAccess:GetWingBySubzone(instanceID, subzone)
    local locations = StoreAccess:Get("LocationStore")
    if not locations or not subzone or subzone == "" then
        return nil
    end
    for _, key in ipairs(locations:FindBy("instanceID", instanceID)) do
        local region = locations:Get(key)
        if region.kind == "region" and region.wingKey and region.label == subzone then
            return self:GetInstance(region.wingKey)
        end
    end
end

--- The instance of `instanceType` ("dungeon" or "raid") the player is inside, or nil outside one or in one
--- not in the catalog. In an instance with wings, the wing the current subzone belongs to; the instance itself
--- when the subzone has no wing. In an instance split into separate entries, the entry the subzone belongs to,
--- by the entry's own type (the client gives the whole map one type); nil in a subzone of neither.
function InstanceAccess:GetCurrentInstance(instanceType)
    local GameApi = ns.GameApi
    local instanceID, clientType = GameApi:GetCurrentInstance()
    if not instanceID or clientType == "none" then
        return nil
    end
    local dungeon = self:GetInstance(instanceID)
    if dungeon and dungeon.entryCount > 0 then
        local entry = self:GetWingBySubzone(instanceID, GameApi:GetSubZone())
        return entry and entry.instanceType == instanceType and entry or nil
    end
    if clientType ~= CLIENT_INSTANCE_TYPE[instanceType] then
        return nil
    end
    if dungeon and dungeon.instanceType ~= instanceType then
        return nil
    end
    if dungeon and dungeon.wingCount > 0 then
        return self:GetWingBySubzone(instanceID, GameApi:GetSubZone()) or dungeon
    end
    return dungeon
end

--- Whether a Map Icons entrance setting (`dungeonIcons` or `raidIcons`: "min_level", "bracket", "always" or
--- "disabled") shows an entrance for levels `minLevel`-`maxLevel` at the player's level. Used by the world map's
--- pins and the books' Show on Map button. A level the store lacks (a data gap) doesn't hide the entrance: only
--- the levels it has are compared.
function InstanceAccess:IsEntranceShown(setting, minLevel, maxLevel)
    if setting == "disabled" then
        return false
    elseif setting == "always" then
        return true
    end
    local playerLevel = ns.GameApi:GetPlayerLevel()
    local reached = not minLevel or playerLevel >= minLevel
    if setting == "bracket" then
        return reached and (not maxLevel or playerLevel <= maxLevel)
    end
    return reached
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.Data.InstanceAccess)
