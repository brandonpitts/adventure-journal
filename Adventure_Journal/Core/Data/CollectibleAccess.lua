-- ============================================================================
-- Adventure Journal - Core/Data/CollectibleAccess.lua
-- The data feed for collectibles: each collection's collectibles as views,
-- from the catalog (CollectibleCatalog: every collectible a quest rewards, a
-- boss, dungeon or creature drops, a vendor sells or a Blizzard Shop pack
-- includes, and the titles). One
-- collectible per item, however many sources give it: it stands under the
-- first of the template's `sourceOrder` it has. A quest reward: the player's
-- faction's quest stands for it, the other faction's copies come along. A
-- drop: its lowest-level drop stands for it. A vendor's item takes the item's
-- faction (its races). A title is shown with its quest's reward spell's icon
-- (the Character Title Unlock scroll). Owned: CollectibleOwned's chain (its
-- quests, then the game's check its collection names). Where a drop or vendor
-- is: CollectibleSources.lua; the header search: CollectibleSearch.lua. A
-- collection's views are kept until a collection may have changed or the
-- client loads more data (names, icons).
--   collectible view: key, collection, source ("quest", "drop", "vendor" or "shop"), itemID (none for a
--                     title), spellID (a title's: its quest's reward spell, for the icon and tooltip), name (a
--                     title's: as the title picker shows it; nil while unknown), title (a title's `{ titleID,
--                     label }`, nil while unknown), icon, equipLoc (the item's equip slot token, "" when it
--                     isn't worn), level, faction ("Both", "Alliance", "Horde"),
--                     isOtherFaction (only the other faction can get it), isOwned; a quest reward: quest
--                     (QuestAccess view of the quest that stands for it), questIDs (every quest that gives it); a
--                     drop: drop ({ kind = "encounter" | "instance" | "npc", key }, the one that stands for it),
--                     drops (every one, in level order); a vendor's: vendors (the NPCs that sell it), needs
--                     ({ reputation = { factionID, min }, rank, vendorRace }: what the item takes, min in points;
--                     vendorRace a racial mount vendor's, CollectibleSources' VendorRace); a shop's: shopPack
--                     (the smallest Blizzard Shop pack that includes it)
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local gsub = string.gsub
local select = select
local strtrim = strtrim
local sort = table.sort

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- Session cache: the catalog (collection -> entries), built once; each collection's views, kept while
-- `viewsGeneration` matches CollectibleOwned's
local catalog
local viewsByCollection, viewsGeneration = {}, nil

local StoreAccess = ns.Data.StoreAccess

local function forgetViews()
    viewsByCollection = {}
end

-- The level a quest is listed at: its required level, else its quest level
local function shownLevel(quest)
    return (quest.requiredLevel and quest.requiredLevel > 0 and quest.requiredLevel) or quest.questLevel or 0
end

-- The quest that stands for a collectible: the lowest-level one the player's faction can take, else the
-- lowest-level one of the other faction. Returns the quest view and whether it is the other faction's.
local function standingQuest(questIDs, faction)
    local QuestAccess = ns.Data.QuestAccess
    local mine, other
    for _, questID in ipairs(questIDs) do
        local quest = QuestAccess:GetQuest(questID)
        local isMine = quest.faction == "Both" or quest.faction == faction
        if isMine and (not mine or shownLevel(quest) < shownLevel(mine)) then
            mine = quest
        elseif not isMine and (not other or shownLevel(quest) < shownLevel(other)) then
            other = quest
        end
    end
    return mine or other, mine == nil
end

-- Each source a catalog entry can have: `has(entry)` whether it has it, `fill(view, entry, faction)` fills in the
-- view's level and faction (and its source's own fields) from it
local SOURCES = {
    quest = {
        has = function(entry) return #entry.questIDs > 0 end,
        fill = function(view, entry, faction)
            local quest, isOtherFaction = standingQuest(entry.questIDs, faction)
            view.quest, view.level = quest, shownLevel(quest)
            view.faction, view.isOtherFaction = quest.faction, isOtherFaction
        end,
    },
    drop = {
        has = function(entry) return #entry.drops > 0 end,
        fill = function(view, entry)
            view.drop, view.drops = entry.drops[1], entry.drops
            view.level = ns.Data.CollectibleCatalog:DropLevel(entry.drops[1])
            view.faction, view.isOtherFaction = "Both", false
        end,
    },
    vendor = {
        has = function(entry) return entry.vendors ~= nil end,
        fill = function(view, entry, faction)
            local record = StoreAccess:Get("ItemStore"):Get(entry.itemID)
            view.vendors = entry.vendors
            view.needs = { reputation = record.requiresReputation, rank = record.requiredRank,
                vendorRace = ns.Data.CollectibleAccess:VendorRace(entry.vendors) }
            view.faction = record.faction or "Both"
            view.isOtherFaction = view.faction ~= "Both" and view.faction ~= faction
            view.level = ns.Data.ItemAccess:GetRequiredLevel(entry.itemID) or 0
        end,
    },
    shop = {
        has = function(entry) return entry.shopPack ~= nil end,
        fill = function(view, entry, faction)
            local record = StoreAccess:Get("ItemStore"):Get(entry.itemID)
            view.shopPack = entry.shopPack
            view.faction = record.faction or "Both"
            view.isOtherFaction = view.faction ~= "Both" and view.faction ~= faction
            view.level = ns.Data.ItemAccess:GetRequiredLevel(entry.itemID) or 0
        end,
    },
}

-- Fills in where `view` comes from (its source, level and faction) from its catalog `entry`: the first source of
-- `order` (the template's `sourceOrder`) the entry has
local function addSource(view, entry, faction, order)
    for _, key in ipairs(order) do
        local source = SOURCES[key]
        if source and source.has(entry) then
            view.source = key
            source.fill(view, entry, faction)
            return
        end
    end
end

-- The view of one catalog `entry` of `collection` (the template's collection)
local function buildView(collection, entry, faction, order)
    local GameApi, itemID = ns.GameApi, entry.itemID
    local view = { key = entry.key or ("item:" .. itemID), collection = collection.key, itemID = itemID,
        questIDs = entry.questIDs, title = entry.title, isOwned = false }
    if collection.holdsTitles then
        view.name = entry.title and strtrim((gsub(entry.title.label, "%%s", "")))
        view.spellID = entry.spellID
        view.icon = entry.spellID and select(2, GameApi:GetSpellInfo(entry.spellID))
    else
        view.name, view.icon = StoreAccess:Get("ItemStore"):GetLabel(itemID), GameApi:GetItemIcon(itemID)
        view.equipLoc = GameApi:GetItemEquipSlot(itemID)
    end
    addSource(view, entry, faction, order)
    view.isOwned = ns.Data.CollectibleOwned:IsOwned(view, collection.owned)
    return view
end

local function byLevelThenName(a, b)
    if a.level ~= b.level then
        return a.level < b.level
    end
    return (a.name or "") < (b.name or "")
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectibleAccess = {}

--- True when collectibles can be listed (the DataStore is on).
function CollectibleAccess:IsAvailable()
    return StoreAccess:Get("QuestStore") ~= nil
end

--- The collectibles of `collection` ("bags", "mounts", ...), by level then name. Empty when the DataStore is off.
--- The list is kept and shared: callers don't change it.
function CollectibleAccess:GetCollectibles(collection)
    if not self:IsAvailable() then
        return {}
    end
    local generation = ns.Data.CollectibleOwned:Generation()
    if viewsGeneration ~= generation then
        forgetViews()
        viewsGeneration = generation
    end
    local views = viewsByCollection[collection]
    if views then
        return views
    end
    local Catalog = ns.Data.CollectibleCatalog
    catalog = catalog or Catalog:Build()
    local faction, def = ns.GameApi:GetPlayerFaction(), Catalog:Collection(collection)
    local order = Catalog:Template().sourceOrder
    views = {}
    for _, entry in ipairs(catalog[collection] or {}) do
        views[#views + 1] = buildView(def, entry, faction, order)
    end
    sort(views, byLevelThenName)
    viewsByCollection[collection] = views
    return views
end

--- How many of `collection`'s collectibles the player owns, and how many there are: the player's faction's (and
--- both factions'), and the other faction's too when `withOtherFaction`; only those `match(view)` keeps, when given.
--- Returns owned, total.
function CollectibleAccess:GetCounts(collection, withOtherFaction, match)
    local owned, total = 0, 0
    for _, view in ipairs(self:GetCollectibles(collection)) do
        if (withOtherFaction or not view.isOtherFaction) and (not match or match(view)) then
            total = total + 1
            if view.isOwned then
                owned = owned + 1
            end
        end
    end
    return owned, total
end

--- How many of `collection`'s collectibles come from each source: source key -> count (the other faction's counted
--- only with `withOtherFaction`).
function CollectibleAccess:GetSourceCounts(collection, withOtherFaction)
    local counts = {}
    for _, view in ipairs(self:GetCollectibles(collection)) do
        if withOtherFaction or not view.isOtherFaction then
            counts[view.source] = (counts[view.source] or 0) + 1
        end
    end
    return counts
end

--- Forgets the catalog and the views, so they are rebuilt on next use.
function CollectibleAccess:ClearCache()
    catalog = nil
    forgetViews()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Data = ns.Data or {}
ns.Data.CollectibleAccess = CollectibleAccess

-- Item, quest and spell names and icons arrive from the client later; the views are rebuilt with them
ns.Data.StoreAccess:AddLoadListener(forgetViews)
