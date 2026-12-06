-- ============================================================================
-- Adventure Journal - Core/Data/QuestAccess.lua
-- The data feed for quests, from the DataStore (QuestStore, NpcStore,
-- FixtureStore, ItemStore). Source and Turn-In come from links: the giver's
-- name, hint or zone, whether it is inside an instance, and its map point.
-- Player state is read live. Missing values stay nil; templates show them.
--   quest view: id, name, questLevel, requiredLevel, faction, classes, races,
--               xp, objective, questline (the questline's name, on its goal), instanceKey (its first wing or
--               instance), reputation (QuestStore's requiresReputation: { { factionID, min, max } }),
--               pickup, giver, turnin, turninGiver, rewardItemIDs, rewardChoice, rewardSpellIDs, isQuestline
--   pickup, turnin: the parts the page words, { name, where, droppedBy } (any nil), or nil with nothing known
--   giver:      kind ("npc" | "fixture" | "item"), key, name, where, droppedBy (an item's), inside,
--               instanceName (the instance it's inside, when on record), point
-- QuestInstances.lua adds a dungeon's or raid's quests; QuestFolding.lua folds
-- a quest's copies.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local pairs = pairs
local strfind = string.find
local strupper = string.upper

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- Session cache: questID -> view
local questCache = {}

-- Stores come through StoreAccess, nil while the DataStore is off; every public call checks first
local StoreAccess = ns.Data.StoreAccess

-- The first map point of an NPC or fixture record: { mapID, x, y, label }
local function spawnPoint(record, label)
    return ns.Data.MapAccess:PointAt(record and record.spawns and record.spawns[1], label)
end

-- Where a giver stands: its first hint, else the zone of its first spawn
local function whereText(storeName, key)
    local giverStore = StoreAccess:Get(storeName)
    local hint = giverStore:GetHints(key, "spawns")[1]
    if hint then
        return hint.text
    end
    local record = giverStore:Get(key)
    local spawn = record and record.spawns and record.spawns[1]
    return spawn and StoreAccess:Get("ZoneStore"):GetLabel(spawn.uiMapID)
end

-- The name of the instance a record (an NPC, fixture or encounter) is inside, or nil
local function instanceNameOf(record)
    local instanceID = record and record.instanceID
    return instanceID and StoreAccess:Get("InstanceStore"):GetLabel(instanceID)
end

-- An NPC or fixture giver: inside an instance when its record names one
local function standingGiver(kind, storeName, key)
    local record = StoreAccess:Get(storeName):Get(key)
    local name = StoreAccess:Get(storeName):GetLabel(key)
    return { kind = kind, key = key, name = name, where = whereText(storeName, key),
        inside = record ~= nil and record.instanceID ~= nil, instanceName = instanceNameOf(record),
        point = spawnPoint(record, name) }
end

-- Describes one startedBy / endedBy entry (see the giver shape above)
local function describe(entry)
    if entry.npcID then
        return standingGiver("npc", "NpcStore", entry.npcID)
    elseif entry.fixtureID then
        return standingGiver("fixture", "FixtureStore", entry.fixtureID)
    elseif entry.itemID then
        local items = StoreAccess:Get("ItemStore")
        local source = items:GetObtainedFrom(entry.itemID)[1]
        local dropper = source
            and ((source.kind == "encounter" and "EncounterStore") or (source.kind == "npc" and "NpcStore"))
        return { kind = "item", key = entry.itemID, name = items:GetLabel(entry.itemID),
            droppedBy = dropper and StoreAccess:Get(dropper):GetLabel(source.key) or nil,
            inside = true, instanceName = dropper and instanceNameOf(StoreAccess:Get(dropper):Get(source.key)),
            icon = ns.GameApi:GetItemIcon(entry.itemID) }
    end
end

-- A quest field's parts for the page to word (`{ name, where, droppedBy }`, any nil), and its giver; the quest's
-- own hint as `where` when nothing is linked; nil when there is neither
local function giverParts(questID, field)
    local quests = StoreAccess:Get("QuestStore")
    local record = quests:Get(questID)
    local giver = record[field] and record[field][1] and describe(record[field][1])
    local hint = quests:GetHints(questID, field)[1]
    if not giver then
        return hint and { where = hint.text } or nil, nil
    end
    if giver.kind == "item" then
        return { name = giver.name, where = hint and hint.text, droppedBy = not hint and giver.droppedBy or nil }, giver
    end
    return { name = giver.name, where = giver.where }, giver
end

-- Whether a quest is in the game: the client titles unfinished quests "<NYI>" (not yet implemented)
local function implemented(quests, questID)
    local label = quests:GetLabel(questID)
    return not (label and strfind(label, "<NYI>", 1, true))
end

-- Every quest `questID` requires, directly or through its prerequisites, earliest first
local function prerequisites(questID)
    local quests = StoreAccess:Get("QuestStore")
    local order, seen = {}, {}
    local function walk(id)
        for _, requirement in ipairs(quests:Get(id).requires or {}) do
            local required = requirement.questID
            if required and not seen[required] and quests:Get(required) and implemented(quests, required) then
                seen[required] = true
                walk(required)
                order[#order + 1] = required
            end
        end
    end
    walk(questID)
    return order
end

local function buildQuest(questID)
    local quests = StoreAccess:Get("QuestStore")
    local record = quests:Get(questID)
    if not record then
        return nil
    end
    local isQuestline = false
    for _, requirement in ipairs(record.requires or {}) do
        isQuestline = isQuestline or requirement.questID ~= nil
    end
    local view = {
        id = questID, name = quests:GetLabel(questID),
        questLevel = record.questLevel, requiredLevel = record.requiredLevel,
        faction = record.faction or "Both", classes = record.classes,
        races = record.races, xp = record.xp, objective = quests:GetText(questID, "objective"),
        rewardItemIDs = record.rewardItemIDs, rewardChoice = record.rewardChoice,
        rewardSpellIDs = record.rewardSpellIDs,
        reputation = record.requiresReputation,
        isQuestline = isQuestline,
        questline = record.questline,
        instanceKey = (record.wingKeys and record.wingKeys[1]) or (record.instanceIDs and record.instanceIDs[1]),
    }
    view.pickup, view.giver = giverParts(questID, "startedBy")
    view.turnin, view.turninGiver = giverParts(questID, "endedBy")
    return view
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local QuestAccess = {}

--- True when quests can be shown (the DataStore is on).
function QuestAccess:IsAvailable()
    return StoreAccess:Get("QuestStore") ~= nil
end

--- Whether the quest is in the game (the client doesn't title it "<NYI>", not yet implemented).
function QuestAccess:IsImplemented(questID)
    local quests = StoreAccess:Get("QuestStore")
    return quests ~= nil and quests:Get(questID) ~= nil and implemented(quests, questID)
end

--- One quest's view, built once per session.
function QuestAccess:GetQuest(questID)
    if not questCache[questID] then
        questCache[questID] = StoreAccess:Get("QuestStore") and buildQuest(questID) or nil
    end
    return questCache[questID]
end

--- The level `quest` (a quest view) is shown at: its required level, else its quest level, else 0.
function QuestAccess:GetShownLevel(quest)
    return (quest.requiredLevel and quest.requiredLevel > 0 and quest.requiredLevel) or quest.questLevel or 0
end

--- Whether `quest` passes the faction ("All" for both), class ("All" for any) and race ("All" for any, else a
--- race ID) filters; each defaults to the player's.
function QuestAccess:Passes(quest, factionFilter, classFilter, raceFilter)
    local GameApi = ns.GameApi
    local faction = factionFilter or GameApi:GetPlayerFaction()
    local class = classFilter or GameApi:GetPlayerClass()
    local race = raceFilter or GameApi:GetPlayerRace()
    local factionOk = faction == "All" or quest.faction == "Both" or quest.faction == faction
    local classOk = not quest.classes or class == "All"
    for _, allowed in ipairs(quest.classes or {}) do
        classOk = classOk or strupper(allowed) == class
    end
    local raceOk = race == "All" or not quest.races
    for _, allowed in ipairs(not raceOk and quest.races or {}) do
        raceOk = raceOk or allowed == race
    end
    return factionOk and classOk and raceOk
end

--- The quests before `questID` in its questline, the first one first (walking `requires`); empty without any.
function QuestAccess:GetPrerequisites(questID)
    return StoreAccess:Get("QuestStore") and prerequisites(questID) or {}
end

--- The whole questline ending in `questID`, prerequisites first (walking `requires`), or nil without one.
--- Each step: `{ id, quest (its view), stepIndex, totalSteps, isDungeonQuest, isCompleted, isActive }`.
function QuestAccess:GetQuestline(questID)
    local quests = StoreAccess:Get("QuestStore")
    if not quests or not quests:Get(questID) then
        return nil
    end
    local order = prerequisites(questID)
    if #order == 0 then
        return nil
    end
    order[#order + 1] = questID
    local questline = {}
    for i, id in ipairs(order) do
        questline[i] = {
            id = id, quest = self:GetQuest(id), stepIndex = i, totalSteps = #order, isDungeonQuest = (id == questID),
            isCompleted = self:IsQuestCompleted(id), isActive = self:IsQuestActive(id),
        }
    end
    return questline
end

--- Whether the player has completed the quest.
function QuestAccess:IsQuestCompleted(questID)
    return ns.GameApi:IsQuestCompleted(questID)
end

--- Whether the quest is in the player's quest log.
function QuestAccess:IsQuestActive(questID)
    return ns.GameApi:IsQuestActive(questID)
end

--- Forgets cached quest views (after a data change or a title load).
function QuestAccess:ClearCache()
    for key in pairs(questCache) do questCache[key] = nil end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Data = ns.Data or {}
ns.Data.QuestAccess = QuestAccess

-- Quest titles and NPC names arrive from the client later; cached views rebuild with them
StoreAccess:AddLoadListener(function()
    QuestAccess:ClearCache()
end)
