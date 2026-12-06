-- ============================================================================
-- Utility_DataStore - Stores/QuestStore/Schema.lua
--
-- A quest is a task from the quest log, picked up from an NPC, an item or a
-- fixture and turned in for rewards. Keyed by the game's quest ID. Holds
-- levels, who starts and ends it, what unlocks it, and its rewards; the title
-- comes from the client.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local DataStore = ns.DataStore

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
-- Store Definition
DataStore.StoreBase:New({
    name = "QuestStore",
    kind = "Quest",
    liveName = "quest",
    fields = {
        questLevel      = { type = "number",  comment = "Quest level." },
        requiredLevel   = { type = "number",  comment = "Minimum player level." },
        requiresReputation = { type = "table", list = true,
            comment = "Reputation it needs: { { factionID, min, max } }, standings as the game counts them (0 Neutral, "
                .. "3000 Friendly, 9000 Honored, 21000 Revered, 42000 Exalted); min must be reached (to take it, or to "
                .. "finish it), max not passed." },
        xp              = { type = "number",  comment = "Base experience." },
        classes         = { type = "table",   list = true, comment = "Class restriction, for class quests." },
        races           = { type = "table",   list = true, links = "RaceStore",
            comment = "The races that can take it, when fewer than its faction and classes allow (nil: any of "
                .. "those)." },
        startedBy       = { type = "table",   list = true,
            comment = "{ { npcID } }, { { itemID } } or { { fixtureID } }." },
        endedBy         = { type = "table",   list = true, comment = "Same shape as startedBy." },
        instanceIDs     = { type = "table",   list = true, links = "InstanceStore",
            comment = "Instances the quest belongs to." },
        wingKeys        = { type = "table",   list = true, links = "InstanceStore",
            comment = "Wings the quest belongs to." },
        startsInDungeon = { type = "boolean", comment = "Picked up inside the instance." },
        shareable       = { type = "boolean", comment = "Our audited answer: can it be shared with the group?" },
        requires        = { type = "table",   list = true,
            comment = "Direct requirements: { questID, state }, { itemID }, { locationKey }." },
        objectives      = { type = "table",   list = true,
            comment = "What it asks: { { npcID } } to kill, { { itemID } } to collect, { { fixtureID } } to use." },
        requiredItemIDs = { type = "table",   list = true, links = "ItemStore",
            comment = "Items needed that aren't objectives." },
        rewardItemIDs   = { type = "table",   list = true, links = "ItemStore", comment = "Reward items." },
        rewardChoice    = { type = "boolean", comment = "True when you pick one reward." },
        rewardSpellIDs  = { type = "table",   list = true, links = "AbilityStore",
            comment = "Reward spells: abilities it teaches or casts on the player (in-game quest spells probe)." },
        rewardTitle     = { type = "table",
            comment = "The character title it grants: { titleID, label } (the client's CharTitles; label as the game "
                .. "writes it, %s for the name). Hand-kept: the client's data doesn't link a quest or spell to its "
                .. "title." },
        questline       = { type = "string",
            comment = "Name of the questline this quest completes (on the goal quest)." },
    },
})

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (None required)
