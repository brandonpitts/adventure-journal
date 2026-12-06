-- ============================================================================
-- Adventure Journal - Core/Data/QuestInstances.lua
-- The quest feed's calls for a dungeon or raid (or a wing): its quests by the
-- faction, class and race filters (one entry per questline), its attunement's
-- quests, a quest's whole questline, and what an attunement quest opens.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local sort = table.sort

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local QuestAccess = ns.Data.QuestAccess

-- Stores come through StoreAccess, nil while the DataStore is off; every public call checks first
local StoreAccess = ns.Data.StoreAccess

-- The quest IDs listed for an instance (or wing) view; a wing also takes its instance's quests that name no wing
local function instanceQuestIDs(quests, view)
    local ids, seen = {}, {}
    local function add(list, onlyWithoutWing)
        for _, questID in ipairs(list) do
            if not seen[questID] and QuestAccess:IsImplemented(questID)
                and not (onlyWithoutWing and quests:Get(questID).wingKeys) then
                seen[questID] = true
                ids[#ids + 1] = questID
            end
        end
    end
    if view.wingKey then
        add(quests:FindBy("wingKeys", view.wingKey))
        add(quests:FindBy("instanceIDs", view.instanceID), true)
    else
        add(quests:FindBy("instanceIDs", view.instanceID))
    end
    return ids
end

-- The last step of the questline going on from `questID`. Where it splits, it goes on with the one quest the player
-- can take, and ends there when there are several or none. A quest the player can take never leads to one they can't.
local function lastStep(questID)
    local followUps = StoreAccess:Get("Indexes"):Get("quest.followUps")
    local playerCanTake = QuestAccess:Passes(QuestAccess:GetQuest(questID))
    local seen, last = {}, questID
    while not seen[last] do
        seen[last] = true
        local open, takeable = {}, {}
        for _, followUp in ipairs(followUps[last] or {}) do
            if QuestAccess:IsImplemented(followUp) and not seen[followUp] then
                open[#open + 1] = followUp
                if QuestAccess:Passes(QuestAccess:GetQuest(followUp)) then
                    takeable[#takeable + 1] = followUp
                end
            end
        end
        local choices = (playerCanTake or #open > 1) and takeable or open
        if #choices == 1 then
            last = choices[1]
        end
    end
    return last
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
--- An instance's (or wing's) quests, filtered by faction, class and race (QuestAccess:Passes), sorted by required
--- level, then name. A questline with several steps here is listed once, as its last step; a class quest's
--- copies once (QuestAccess:Fold).
function QuestAccess:GetInstanceQuests(view, factionFilter, classFilter, raceFilter)
    local quests = StoreAccess:Get("QuestStore")
    if not quests or not view then
        return {}
    end
    local shown = {}
    for _, questID in ipairs(instanceQuestIDs(quests, view)) do
        local quest = self:GetQuest(questID)
        if self:Passes(quest, factionFilter, classFilter, raceFilter) then
            shown[#shown + 1] = quest
        end
    end
    -- One entry per questline: a quest that is an earlier step of another listed quest's questline is
    -- reached through that quest's questline view
    local earlierStep = {}
    for _, quest in ipairs(shown) do
        for _, required in ipairs(self:GetPrerequisites(quest.id)) do
            earlierStep[required] = true
        end
    end
    local kept = {}
    for _, quest in ipairs(shown) do
        if not earlierStep[quest.id] then
            kept[#kept + 1] = quest
        end
    end
    local results = self:Fold(kept)
    sort(results, function(a, b)
        local la, lb = self:GetShownLevel(a), self:GetShownLevel(b)
        if la ~= lb then return la < lb end
        return (a.name or "") < (b.name or "")
    end)
    return results
end

--- The quests an instance's attunement lists (`view.attunement.questIDs`, the quests that award what lets you in),
--- passing the faction, class and race filters, in the attunement's order.
function QuestAccess:GetAttunementQuests(view, factionFilter, classFilter, raceFilter)
    local results = {}
    if not StoreAccess:Get("QuestStore") or not (view and view.attunement) then
        return results
    end
    for _, questID in ipairs(view.attunement.questIDs or {}) do
        local quest = self:GetQuest(questID)
        if quest and self:Passes(quest, factionFilter, classFilter, raceFilter) then
            results[#results + 1] = quest
        end
    end
    return results
end

--- Whether an instance (or wing) has any quest, its own or its attunement's, passing the filters; cheaper than
--- listing them.
function QuestAccess:HasInstanceQuests(view, factionFilter, classFilter, raceFilter)
    local quests = StoreAccess:Get("QuestStore")
    if not quests or not view then
        return false
    end
    for _, questID in ipairs(instanceQuestIDs(quests, view)) do
        if self:Passes(self:GetQuest(questID), factionFilter, classFilter, raceFilter) then
            return true
        end
    end
    return #self:GetAttunementQuests(view, factionFilter, classFilter, raceFilter) > 0
end

--- The whole questline an instance's quest `questID` is part of: the steps before it and those after it (lastStep),
--- or nil without one. Steps as GetQuestline's, `isDungeonQuest` on `questID`.
function QuestAccess:GetInstanceQuestline(questID)
    local quests = StoreAccess:Get("QuestStore")
    if not quests or not quests:Get(questID) then
        return nil
    end
    local questline = self:GetQuestline(lastStep(questID))
    for _, step in ipairs(questline or {}) do
        step.isDungeonQuest = step.id == questID
    end
    return questline
end

--- What an attunement quest opens: `{ { key (instance or wing key), itemID (the key or attunement item, nil when
--- the quest itself lets you in) } }`, empty for any other quest.
function QuestAccess:GetUnlocks(questID)
    if not StoreAccess:Get("QuestStore") then
        return {}
    end
    return StoreAccess:Get("Indexes"):Get("quest.attunements").opens[questID] or {}
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.Data.QuestAccess)
