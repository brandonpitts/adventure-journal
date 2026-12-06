-- ============================================================================
-- Adventure Journal - Core/Data/ItemAccess.lua
-- The data feed for item rows (loot lists and quest rewards): the client's
-- item info where loaded, our ItemStore for category, type label, usability
-- and a stored name while the client's isn't loaded yet.
--   item view: id, name (nil until known: the page words a stand-in), link, quality, texture,
--              category, typeLabel, typeOrSlotLabel (the slot where the type is only "Miscellaneous"), equipLoc,
--              itemType, itemSubType, classID, subclassID, isArmor (the armor item class), isUsable (by the player)
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local StoreAccess = ns.Data.StoreAccess

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------

-- ItemStore, or nil while the DataStore is off
---@return any
local function itemStore()
    return StoreAccess:Get("ItemStore")
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local ItemAccess = {}

--- The item's type label, or its slot label when the type is only "Miscellaneous" (rings, necklaces, trinkets,
--- tabards).
local function typeOrSlotLabel(items, itemID)
    local label = items:GetTypeLabel(itemID)
    if label == items.Rules.armorTypes[items.Rules.armorSubclasses.miscellaneous].label then
        return items:GetSlotLabel(itemID) or label
    end
    return label
end

--- One item's view. `name` is the client's name, else our stored name, else nil.
--- @param itemID number
function ItemAccess:GetItem(itemID)
    local name, link, quality, _, _, itemType, itemSubType, _, equipLoc, texture, _, classID, subclassID =
        ns.GameApi:GetItemInfo(itemID)
    local items = itemStore()
    if (not name or name == "") and items then
        local stored = items:GetLabel(itemID)
        name = (stored and stored ~= "") and stored or nil
    end
    return {
        id = itemID, name = name, link = link, quality = quality,
        texture = texture, isUsable = not items or items:IsUsableByPlayer(itemID),
        itemType = itemType, itemSubType = itemSubType, equipLoc = equipLoc, classID = classID, subclassID = subclassID,
        category = (items and items:GetCategory(itemID)) or "MISC",
        typeLabel = items and items:GetTypeLabel(itemID),
        typeOrSlotLabel = items and typeOrSlotLabel(items, itemID),
        isArmor = items ~= nil and classID ~= nil and classID == items.Rules.itemClasses.armor,
    }
end

-- Search calls (Core/Search.lua): none starts an item load ------------------------------------------------------

--- Whether items can be searched (the DataStore is on).
function ItemAccess:IsSearchable()
    return itemStore() ~= nil
end

--- The tag key `text` names ("1h" -> "one-hand"), or nil.
function ItemAccess:NormalizeTag(text)
    local tags = StoreAccess:Get("TagRegistry")
    return tags and tags:Normalize(text) or nil
end

--- The item's name for searching: the client's when loaded, else our stored name.
function ItemAccess:GetSearchName(itemID)
    return itemStore():GetLabel(itemID, true)
end

--- The item's tags, stored and computed, as a set: tag key -> true.
function ItemAccess:GetTags(itemID)
    return StoreAccess:Get("TagRegistry"):GetRecordTags("ItemStore", itemID)
end

--- The item's slot label ("Head") and type label ("Cloth"), either nil.
function ItemAccess:GetSearchLabels(itemID)
    local items = itemStore()
    return items:GetSlotLabel(itemID), items:GetTypeLabel(itemID)
end

--- A special bag's type label ("Reagent Bag"), or nil.
function ItemAccess:GetBagTypeLabel(itemID)
    local items = itemStore()
    return items and items:GetBagTypeLabel(itemID)
end

--- The item's required level, or nil.
function ItemAccess:GetRequiredLevel(itemID)
    return itemStore():GetRequiredLevel(itemID)
end

--- Forgets the tag index, so it is rebuilt on next use (after Advanced Searching is turned on or off).
function ItemAccess:ClearTagIndex()
    local tags = StoreAccess:Get("TagRegistry")
    if tags then
        tags:ClearIndex()
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Data = ns.Data or {}
ns.Data.ItemAccess = ItemAccess
