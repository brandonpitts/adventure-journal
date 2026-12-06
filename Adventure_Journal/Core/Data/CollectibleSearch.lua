-- ============================================================================
-- Adventure Journal - Core/Data/CollectibleSearch.lua
-- Whether a collectible matches the header search: its item (by name, or by
-- the item's tags with Advanced Searching), else for a simple query any of
-- its words: its name, a special bag's type ("Reagent Bag"), where it comes
-- from (its quests' names, its vendors' names, the boss, creature or dungeon
-- that drops it, its Blizzard Shop pack) and the words the page adds (its
-- collection's and source's names).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local strfind = string.find
local strlower = string.lower

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- Session cache: collectible key -> its source words, lowercased; kept once every name is known
local wordsByKey = {}

local function add(list, text)
    if text and text ~= "" then
        list[#list + 1] = strlower(text)
    end
end

-- `view`'s own words: its name, a special bag's type and the names of where it comes from
local function sourceWords(view)
    local known = wordsByKey[view.key]
    if known then
        return known
    end
    local Feed, words = ns.Data.CollectibleAccess, {}
    local complete = view.name ~= nil
    add(words, view.name)
    add(words, view.itemID and ns.Data.ItemAccess:GetBagTypeLabel(view.itemID))
    for _, questID in ipairs(view.questIDs or {}) do
        local name = ns.Data.QuestAccess:GetQuest(questID).name
        complete = complete and name ~= nil
        add(words, name)
    end
    add(words, view.shopPack)
    for _, npcID in ipairs(view.vendors or {}) do
        add(words, Feed:DescribeVendor(npcID).who)
    end
    for _, drop in ipairs(view.drops or {}) do
        local where = Feed:DescribeDrop(drop)
        add(words, where.who)
        add(words, where.place)
    end
    if complete then
        wordsByKey[view.key] = words
    end
    return words
end

local function anyHolds(list, text, lower)
    for _, word in ipairs(list or {}) do
        if strfind(lower and word or strlower(word), text, 1, true) then
            return true
        end
    end
    return false
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectibleAccess = ns.Data.CollectibleAccess

--- Whether `view` (a collectible view) matches `query`, the header search's text. `extraWords`: more names it
--- answers to (its collection's, its source's). An empty query matches everything.
function CollectibleAccess:Matches(view, query, extraWords)
    local Search = ns.Search
    local parsed = Search:Parse(query)
    if parsed.isEmpty then
        return true
    end
    if view.itemID and Search:ItemMatches(view.itemID, parsed) then
        return true
    end
    if Search:IsMultiConstraint(parsed) then
        return false
    end
    return anyHolds(extraWords, parsed.raw, false) or anyHolds(sourceWords(view), parsed.raw, true)
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.Data.CollectibleAccess)
