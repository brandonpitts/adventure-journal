-- ============================================================================
-- Utility_DataStore - Stores/QuestStore/QuestTags.lua
-- The tags the search index works out for a quest from its data; nothing is
-- stored. Stored tags (book, title, ...) live on the quest record.
--   class-quest       the quest has a class restriction
--   attunement        an instance's attunement lists it (what lets you in, or its key)
--   recipe            a reward is a recipe, or a reward spell is a profession recipe
--   specialization    a reward spell is a profession's rank or specialization (AbilityStore's professionTraining)
--   bag / mount / pet a reward is one
-- A reward counts by its own item tags (ItemStore's), and a reward box by
-- what it holds.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local DataStore = ns.DataStore

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- The reward tags, in the order a quest lists them; a quest gets one when a reward item has it
local REWARD_TAGS = { "recipe", "bag", "mount", "pet" }

-- The reward tags one item has (into `found`, a set)
local function rewardKind(itemID, found)
    local itemTags = DataStore.TagRegistry:GetRecordTags("ItemStore", itemID)
    for _, tag in ipairs(REWARD_TAGS) do
        found[tag] = found[tag] or itemTags[tag]
    end
end

-- Which quests are attunements, and what each opens: { attunement = set, opens = questID -> { { key (instance
-- or wing), itemID } } }
local function buildAttunements()
    local instances = DataStore.InstanceStore
    local attunement, opens = {}, {}
    for key in instances:EachKey() do
        local entry = instances:Get(key).attunement
        for _, questID in ipairs(entry and entry.questIDs or {}) do
            attunement[questID] = true
            opens[questID] = opens[questID] or {}
            local list = opens[questID]
            list[#list + 1] = { key = key, itemID = entry.itemID }
        end
    end
    return { attunement = attunement, opens = opens }
end

-- Tags the search index works out for one quest
local function computedTags(questID)
    local tags = {}
    local record = DataStore.QuestStore:Get(questID)
    if not record then
        return tags
    end
    if record.classes then
        tags[#tags + 1] = "class-quest"
    end
    if DataStore.Indexes:Get("quest.attunements").attunement[questID] then
        tags[#tags + 1] = "attunement"
    end
    local found = {}
    for _, itemID in ipairs(record.rewardItemIDs or {}) do
        rewardKind(itemID, found)
        local box = DataStore.ItemStore:Get(itemID)
        for _, inside in ipairs(box and box.itemIDs or {}) do
            rewardKind(inside, found)
        end
    end
    local trains = false
    for _, spellID in ipairs(record.rewardSpellIDs or {}) do
        local ability = DataStore.AbilityStore:Get(spellID)
        found.recipe = found.recipe or (ability ~= nil and ability.tradeskill == true) or nil
        trains = trains or (ability ~= nil and ability.professionTraining == true)
    end
    for _, tag in ipairs(REWARD_TAGS) do
        if found[tag] then
            tags[#tags + 1] = tag
        end
    end
    if trains then
        tags[#tags + 1] = "specialization"
    end
    return tags
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
DataStore.Indexes:Define("quest.attunements", buildAttunements)
DataStore.TagRegistry:AddTagSource("QuestStore", computedTags)
