-- ============================================================================
-- Adventure Journal - Core/Data/CollectibleCatalog.lua
-- The catalog behind the collectibles feed (CollectibleAccess): every bag,
-- mount, pet, shirt, tabard, transmog piece, toy or keepsake a quest rewards,
-- a boss, dungeon or creature drops, a vendor sells (ItemStore's soldBy) or a
-- Blizzard Shop pack includes (ItemStore's shopPack),
-- sorted into its collection by the item's tags (each collection's in the
-- collectibles template), one entry per item however many sources give it;
-- and, for the collection that holds titles, one per title the quests tagged
-- `title` name (one per quest while it names none). Class quests, mount
-- choices (`mount-choice`: done for every race once one is, so they can't
-- say which mount was picked) and quests not in the game are left out. An
-- entry's drops are in level order, lowest first (a drop with no known
-- level last), so the first stands for it.
--   entry: itemID (none for a title), questIDs (sorted), drops ({ kind = "encounter" | "instance" | "npc", key }),
--          vendors (ItemStore's soldBy), shopPack (ItemStore's); a title's: key ("title:<titleID>" or
--          "quest:<questID>"), title (the quest's rewardTitle), spellID (its quest's first reward spell)
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local pairs = pairs
local type = type
local tostring = tostring
local sort = table.sort

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- The template that names the collections (their tags, owned checks and order)
local TEMPLATE = "collectibles"

-- The stores that drop items, in the order drops of the same level are listed: their records' itemIDs (an
-- encounter's loot sets too), by drop kind
local DROP_STORES = { { kind = "encounter", store = "EncounterStore" }, { kind = "instance", store = "InstanceStore" },
    { kind = "npc", store = "NpcStore" } }
local DROP_KIND_ORDER = {}
for i, source in ipairs(DROP_STORES) do
    DROP_KIND_ORDER[source.kind] = i
end

local StoreAccess = ns.Data.StoreAccess

-- The collection of `itemID` (its key), or nil when it isn't a collectible: the first collection of the template's
-- `tagOrder` whose tags the item carries
local function collectionOf(itemID, template, byKey)
    local tags = ns.Data.ItemAccess:GetTags(itemID)
    for _, key in ipairs(template.tagOrder) do
        for _, tag in ipairs(byKey[key].tags) do
            if tags[tag] then
                return key
            end
        end
    end
end

-- A catalog being built: `result` (collection -> list of entries) and `entryFor(itemID)`, the item's entry, made the
-- first time it's seen as a collectible (nil when it isn't one)
local function newCatalog(template, byKey)
    local result, byItem = {}, {}
    local function entryFor(itemID)
        local entry = byItem[itemID]
        if entry == nil then
            local collection = collectionOf(itemID, template, byKey)
            entry = collection and { itemID = itemID, questIDs = {}, drops = {} } or false
            byItem[itemID] = entry
            if collection then
                result[collection] = result[collection] or {}
                local list = result[collection]
                list[#list + 1] = entry
            end
        end
        return entry or nil
    end
    return result, entryFor
end

local function hasTag(record, wanted)
    for _, tag in ipairs(record.tags or {}) do
        if tag == wanted then
            return true
        end
    end
    return false
end

local function addQuestRewards(entryFor)
    local quests, QuestAccess = StoreAccess:Get("QuestStore"), ns.Data.QuestAccess
    for questID in quests:EachKey() do
        local record = quests:Get(questID)
        if record.rewardItemIDs and not record.classes and not hasTag(record, "mount-choice")
            and QuestAccess:IsImplemented(questID) then
            for _, itemID in ipairs(record.rewardItemIDs) do
                local entry = entryFor(itemID)
                if entry then
                    entry.questIDs[#entry.questIDs + 1] = questID
                end
            end
        end
    end
end

-- Titles, into collection `collection` (the one that holds titles): one per title the quests name (their copies
-- merged), else one per quest
local function addTitles(result, collection)
    local quests, QuestAccess = StoreAccess:Get("QuestStore"), ns.Data.QuestAccess
    local byTitle = {}
    for questID in quests:EachKey() do
        local record = quests:Get(questID)
        if hasTag(record, "title") and QuestAccess:IsImplemented(questID) then
            local id = record.rewardTitle and ("title:" .. record.rewardTitle.titleID) or ("quest:" .. questID)
            local entry = byTitle[id]
            if not entry then
                entry = { key = id, title = record.rewardTitle, questIDs = {}, drops = {},
                    spellID = record.rewardSpellIDs and record.rewardSpellIDs[1] }
                byTitle[id] = entry
                result[collection] = result[collection] or {}
                result[collection][#result[collection] + 1] = entry
            end
            entry.questIDs[#entry.questIDs + 1] = questID
        end
    end
end

-- Vendors (ItemStore's soldBy) and Blizzard Shop packs (its shopPack)
local function addVendorsAndShop(entryFor)
    local items = StoreAccess:Get("ItemStore")
    for itemID in items:EachKey() do
        local record = items:Get(itemID)
        if record.soldBy or record.shopPack then
            local entry = entryFor(itemID)
            if entry then
                entry.vendors, entry.shopPack = record.soldBy, record.shopPack
            end
        end
    end
end

local function addDrops(entryFor)
    for _, source in ipairs(DROP_STORES) do
        local dropStore = StoreAccess:Get(source.store)
        for key in dropStore:EachKey() do
            local record = dropStore:Get(key)
            local lists = { record.itemIDs }
            for _, set in ipairs(record.lootSets or {}) do
                lists[#lists + 1] = set.itemIDs
            end
            for _, list in ipairs(lists) do
                for _, itemID in ipairs(list) do
                    local entry = entryFor(itemID)
                    if entry then
                        entry.drops[#entry.drops + 1] = { kind = source.kind, key = key }
                    end
                end
            end
        end
    end
end

-- Whether drop `a` comes before drop `b` (`levels`: each drop's level, 0 when unknown): lower level first, an unknown
-- level last; then by drop kind, then key
local function dropBefore(levels, a, b)
    local la, lb = levels[a], levels[b]
    if la ~= lb then
        if la == 0 or lb == 0 then
            return lb == 0
        end
        return la < lb
    end
    if a.kind ~= b.kind then
        return DROP_KIND_ORDER[a.kind] < DROP_KIND_ORDER[b.kind]
    end
    if type(a.key) == type(b.key) then
        return a.key < b.key
    end
    return tostring(a.key) < tostring(b.key)
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectibleCatalog = {}

--- The level a drop is listed at: its dungeon's or raid's lowest level, else the creature's; 0 when unknown.
function CollectibleCatalog:DropLevel(drop)
    if drop.kind == "npc" then
        local npc = StoreAccess:Get("NpcStore"):Get(drop.key)
        return npc and npc.minLevel or 0
    end
    local key = drop.key
    if drop.kind == "encounter" then
        local record = StoreAccess:Get("EncounterStore"):Get(drop.key)
        key = record and (record.wingKey or record.instanceID)
    end
    local instance = key and ns.Data.InstanceAccess:GetInstance(key)
    return instance and instance.minLevel or 0
end

--- The collectibles template (its collections, sources and orders).
function CollectibleCatalog:Template()
    return ns.Templates:Get(TEMPLATE)
end

--- The template's collection with key `key` (`{ key, tags, holdsTitles, owned, ... }`), or nil.
function CollectibleCatalog:Collection(key)
    for _, collection in ipairs(self:Template().collections) do
        if collection.key == key then
            return collection
        end
    end
    return nil
end

--- Every collectible's entry, by collection (collection -> list). Call only while the DataStore is on.
function CollectibleCatalog:Build()
    local template, byKey = self:Template(), {}
    for _, collection in ipairs(template.collections) do
        byKey[collection.key] = collection
    end
    local result, entryFor = newCatalog(template, byKey)
    addQuestRewards(entryFor)
    for _, collection in ipairs(template.collections) do
        if collection.holdsTitles then
            addTitles(result, collection.key)
        end
    end
    addVendorsAndShop(entryFor)
    addDrops(entryFor)
    for _, list in pairs(result) do
        for _, entry in ipairs(list) do
            sort(entry.questIDs)
            if #entry.drops > 1 then
                local levels = {}
                for _, drop in ipairs(entry.drops) do
                    levels[drop] = self:DropLevel(drop)
                end
                sort(entry.drops, function(a, b) return dropBefore(levels, a, b) end)
            end
        end
    end
    return result
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Data = ns.Data or {}
ns.Data.CollectibleCatalog = CollectibleCatalog
