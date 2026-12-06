-- ============================================================================
-- Adventure Journal - Core/Data/InstanceEncounters.lua
-- An instance's encounters, for the instance data feed (InstanceAccess): one
-- view per encounter (its group's NPCs and loot gathered in), and an
-- instance's or wing's encounters in boss-list order.
--   encounter view: key, name, level, minLevel, maxLevel, classification, rare, isMinor, isChallenge,
--                   isEvent, displayID, icon, description, npcID, isIncomplete, itemIDs (everything it
--                   drops), baseItemIDs (its own loot), lootSets ({ label, itemIDs }: loot that depends on
--                   circumstances)
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local pairs = pairs
local sort = table.sort

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local InstanceAccess = ns.Data.InstanceAccess
local SKULL_LEVEL = InstanceAccess.SKULL_LEVEL
local appendUnique = InstanceAccess.AppendUnique

-- Session cache: instance view -> list of encounter views
local bossCache = {}

local StoreAccess = ns.Data.StoreAccess

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
--- One encounter view; a group gathers its members' NPCs and loot.
function InstanceAccess:BuildEncounter(key, record)
    local encounters, npcs = StoreAccess:Get("EncounterStore"), StoreAccess:Get("NpcStore")
    local parts = { record }
    for _, field in ipairs({ "encounterID", "encounterKey" }) do
        for _, memberKey in ipairs(encounters:FindBy(field, key)) do
            parts[#parts + 1] = encounters:Get(memberKey)
        end
    end
    local itemIDs, seenItems = {}, {}
    local baseItemIDs, seenBase, lootSets = {}, {}, {}
    local minLevel, maxLevel, mainNpc
    for _, part in ipairs(parts) do
        appendUnique(itemIDs, seenItems, part.itemIDs)
        appendUnique(baseItemIDs, seenBase, part.itemIDs)
        for _, set in ipairs(part.lootSets or {}) do
            appendUnique(itemIDs, seenItems, set.itemIDs)
            lootSets[#lootSets + 1] = { label = set.label, itemIDs = set.itemIDs }
        end
        for _, entry in ipairs(part.npcs or {}) do
            if entry.role == "boss" then
                local npc = npcs:Get(entry.npcID)
                mainNpc = mainNpc or (npc and entry.npcID)
                local low, high = npc and npc.minLevel, npc and (npc.maxLevel or npc.minLevel)
                if low == SKULL_LEVEL or high == SKULL_LEVEL then
                    minLevel, maxLevel = SKULL_LEVEL, SKULL_LEVEL
                elseif low and minLevel ~= SKULL_LEVEL then
                    minLevel = (minLevel and minLevel < low) and minLevel or low
                    maxLevel = (maxLevel and maxLevel > high) and maxLevel or high
                end
            end
        end
    end
    local kind = record.kind or "boss"
    local npc = mainNpc and npcs:Get(mainNpc)
    local description = encounters:GetText(key, "description")
    return {
        key = key, name = encounters:GetLabel(key),
        level = InstanceAccess.LevelText(minLevel, maxLevel), minLevel = minLevel, maxLevel = maxLevel,
        classification = (kind == "rare" and "rare") or (kind == "minor" and "minor") or nil,
        rare = kind == "rare", isMinor = kind == "minor", isChallenge = kind == "challenge",
        isEvent = kind == "event",
        npcID = mainNpc, displayID = npc and npc.displayID, icon = record.icon,
        description = description,
        -- Known only by name: no loot, no NPC and no description
        isIncomplete = #itemIDs == 0 and not mainNpc and not description,
        itemIDs = itemIDs, baseItemIDs = baseItemIDs, lootSets = lootSets,
    }
end

--- An instance's (or wing's) encounters in boss-list order. Group members appear inside their group.
function InstanceAccess:GetEncounters(view)
    if not view or view.wingCount > 0 then
        return {}
    end
    if bossCache[view] then
        return bossCache[view]
    end
    local encounters = StoreAccess:Get("EncounterStore")
    local entries = {}
    for _, key in ipairs(encounters and encounters:FindBy("instanceID", view.instanceID) or {}) do
        local record = encounters:Get(key)
        -- A `place` display override shows an encounter on a wing's page (its data names no wing)
        local placed = encounters:GetDisplayOverride(key, "place", "bossList")
        local wingKey = placed and placed.value.wingKey or record.wingKey
        if not (record.encounterID or record.encounterKey) and wingKey == view.wingKey then
            entries[#entries + 1] = { key = key, order = record.order or 0, view = self:BuildEncounter(key, record) }
        end
    end
    sort(entries, function(a, b)
        if a.order ~= b.order then return a.order < b.order end
        return a.view.name < b.view.name
    end)
    local list = {}
    for i, entry in ipairs(entries) do
        list[i] = entry.view
    end
    bossCache[view] = list
    return list
end

--- Forgets cached encounter lists (InstanceAccess:ClearCache calls it).
function InstanceAccess:ClearEncounterCache()
    for key in pairs(bossCache) do bossCache[key] = nil end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.Data.InstanceAccess)
