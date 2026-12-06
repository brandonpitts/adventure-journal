-- ============================================================================
-- Adventure Journal - Core/Data/InstanceAccess.lua
-- The data feed for instance pages (dungeons and raids): instances, wings,
-- encounters and loot, answered from the DataStore only, as plain view tables.
--   instance view:  key, id, instanceID, wingKey, isWing, instanceType, maxPlayers, tier, attunement, name,
--                   fullName, level, minLevel, maxLevel, location, description, icon, art, aliases, comingSoon,
--                   wingCount, entryCount, zoneItemIDs
--   A child record (wingKey: its key) is a wing (isWing), listed on its instance's wing page, or, with its own
--   type, a separate entry: listed on its own, on that type's tab. An instance whose children are separate
--   entries isn't listed itself.
-- Encounters: InstanceEncounters.lua. Entrances and the instance the player is in: InstanceLocations.lua. Search
-- and the boss list's sections: InstanceSearch.lua.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local pairs = pairs
local tostring = tostring
local sort = table.sort
local concat = table.concat
local format = string.format
local strfind = string.find

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local SKULL_LEVEL = -1

-- Session cache: instance key -> view
local viewCache = {}

-- Stores come through StoreAccess, nil while the DataStore is off; every public call checks first
local StoreAccess = ns.Data.StoreAccess

-- Whether a child record is a separate entry (its own type) rather than a wing
local function isEntry(record)
    return record.instanceID ~= nil and record.type ~= nil
end

local function appendUnique(list, seen, values)
    for _, value in ipairs(values or {}) do
        if not seen[value] then
            seen[value] = true
            list[#list + 1] = value
        end
    end
end

-- "19", "19-21", or "??" for skull levels
local function levelText(minLevel, maxLevel)
    if minLevel == SKULL_LEVEL or maxLevel == SKULL_LEVEL then
        return "??"
    elseif not minLevel then
        return nil
    elseif maxLevel and maxLevel ~= minLevel then
        return format("%d-%d", minLevel, maxLevel)
    end
    return tostring(minLevel)
end

-- "Moonbrook, Westfall" from the entrance's area (or our place name) and zone; the legacy hint when neither is known
local function locationText(entranceKey)
    local locations = StoreAccess:Get("LocationStore")
    local entrance = locations and locations:Get(entranceKey)
    if not entrance then
        return nil
    end
    local zone = entrance.uiMapID and StoreAccess:Get("ZoneStore"):GetLabel(entrance.uiMapID)
    local area = entrance.areaID and StoreAccess:Get("AreaStore"):GetLabel(entrance.areaID) or entrance.place
    if area then
        return (zone and zone ~= area) and (area .. ", " .. zone) or area
    end
    local hint = locations:GetHints(entranceKey, "areaID")[1]
    return hint and hint.text or zone
end

-- An instance with no wings and several entrances: each entrance's place in their order, "A / B / C"; nil otherwise
local function entrancesText(view)
    local locations = StoreAccess:Get("LocationStore")
    if not locations or view.wingKey or view.wingCount > 0 then
        return nil
    end
    local keys = {}
    for _, key in ipairs(locations:FindBy("instanceID", view.instanceID)) do
        if locations:Get(key).kind == "entrance" then
            keys[#keys + 1] = key
        end
    end
    if #keys < 2 then
        return nil
    end
    sort(keys, function(a, b)
        return (locations:Get(a).order or 0) < (locations:Get(b).order or 0)
    end)
    local parts = {}
    for i, key in ipairs(keys) do
        parts[i] = locationText(key)
    end
    return concat(parts, " / ")
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local InstanceAccess = {}

-- Shared with the feed's other files (InstanceEncounters.lua)
InstanceAccess.SKULL_LEVEL = SKULL_LEVEL
InstanceAccess.AppendUnique = appendUnique
InstanceAccess.LevelText = levelText

--- The view for an instance key (instance map ID or wing slug), built once per session.
function InstanceAccess:GetInstance(key)
    if viewCache[key] then
        return viewCache[key]
    end
    local instances = StoreAccess:Get("InstanceStore")
    local record = instances and instances:Get(key)
    if not record then
        return nil
    end
    local instanceID = record.instanceID or key
    local instance = instances:Get(instanceID)
    local wingKeys, entryCount = {}, 0
    for _, childKey in ipairs(instances:FindBy("instanceID", instanceID)) do
        if isEntry(instances:Get(childKey)) then
            entryCount = entryCount + 1
        else
            wingKeys[#wingKeys + 1] = childKey
        end
    end
    local entry = isEntry(record)
    local view = {
        key = key, id = key, instanceID = instanceID, wingKey = record.instanceID and key or nil,
        isWing = record.instanceID ~= nil and not entry,
        instanceType = record.type or instance.type, maxPlayers = record.maxPlayers or instance.maxPlayers,
        tier = record.tier or instance.tier, attunement = record.attunement or instance.attunement,
        name = instances:GetLabel(key),
        icon = record.icon or instance.icon,
        aliases = record.aliases,
        comingSoon = instance.comingSoon,
        description = instances:GetText(key, "description"),
        art = { record.loadingScreen or instance.loadingScreen },
        wingCount = (not record.instanceID) and #wingKeys or 0,
        entryCount = (not record.instanceID) and entryCount or 0,
        minLevel = record.minLevel, maxLevel = record.maxLevel,
    }
    if view.isWing then
        local parentName = instances:GetLabel(instanceID)
        view.fullName = strfind(view.name, parentName, 1, true) and view.name or (parentName .. ": " .. view.name)
    else
        view.fullName = view.name
    end
    -- An instance with wings spans its wings' levels
    for _, wingKey in ipairs(view.wingCount > 0 and wingKeys or {}) do
        local wing = instances:Get(wingKey)
        if wing.minLevel and (not view.minLevel or wing.minLevel < view.minLevel) then view.minLevel = wing.minLevel end
        if wing.maxLevel and (not view.maxLevel or wing.maxLevel > view.maxLevel) then view.maxLevel = wing.maxLevel end
    end
    view.level = levelText(view.minLevel, view.maxLevel)
    view.location = entrancesText(view) or locationText(self:GetEntranceKey(view))
    -- Instance-wide drops: the wing's own plus its instance's (shared by every wing); a separate entry's own
    local seen = {}
    view.zoneItemIDs = {}
    appendUnique(view.zoneItemIDs, seen, record.itemIDs)
    if view.isWing then
        appendUnique(view.zoneItemIDs, seen, instance.itemIDs)
    end
    viewCache[key] = view
    return view
end

--- The list: one view per instance or separate entry of `instanceType` ("dungeon" or "raid"); wings live on
--- their instance's wing page.
function InstanceAccess:GetInstanceList(instanceType)
    local instances = StoreAccess:Get("InstanceStore")
    local list = {}
    if not instances then
        return list
    end
    for key in instances:EachKey() do
        local record = instances:Get(key)
        if record.type == instanceType and (isEntry(record) or not record.instanceID) then
            local view = self:GetInstance(key)
            if view.entryCount == 0 then
                list[#list + 1] = view
            end
        end
    end
    return list
end

--- A parent's wings, in their order (not its separate entries).
function InstanceAccess:GetWings(view)
    local instances = StoreAccess:Get("InstanceStore")
    local list = {}
    for _, key in ipairs(instances and instances:FindBy("instanceID", view.instanceID) or {}) do
        if not isEntry(instances:Get(key)) then
            list[#list + 1] = self:GetInstance(key)
        end
    end
    sort(list, function(a, b)
        return (instances:Get(a.key).order or 0) < (instances:Get(b.key).order or 0)
    end)
    return list
end

--- Forgets cached views and encounter lists (after a data change).
function InstanceAccess:ClearCache()
    for key in pairs(viewCache) do viewCache[key] = nil end
    self:ClearEncounterCache()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Data = ns.Data or {}
ns.Data.InstanceAccess = InstanceAccess
