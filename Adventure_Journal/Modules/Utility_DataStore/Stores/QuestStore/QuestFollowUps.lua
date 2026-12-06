-- ============================================================================
-- Utility_DataStore - Stores/QuestStore/QuestFollowUps.lua
-- The "quest.followUps" index: the quests that directly require each quest
-- (`requires` read backward); nothing is stored.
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
-- questID -> list of the quest IDs that require it, each once
local function buildFollowUps()
    local quests = DataStore.QuestStore
    local followUps = {}
    for questID in quests:EachKey() do
        local added = {}
        for _, requirement in ipairs(quests:Get(questID).requires or {}) do
            local required = requirement.questID
            if required and not added[required] then
                added[required] = true
                followUps[required] = followUps[required] or {}
                local list = followUps[required]
                list[#list + 1] = questID
            end
        end
    end
    return followUps
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
DataStore.Indexes:Define("quest.followUps", buildFollowUps)
