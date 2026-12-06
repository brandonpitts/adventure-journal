-- ============================================================================
-- Adventure Journal - Core/Data/QuestFolding.lua
-- Folds copies of a quest into one entry: the game offers the same quest once
-- per trainer or city (each city's priest trainer, each faction's camp
-- vendor), so copies share a name, classes, level and rewards and differ only
-- in who gives them. Another class's quest keeps one copy, given and turned in
-- at any trainer of the class (`classTrainer`), across both factions when the
-- copies span them. Any other quest keeps the player's copy: one of the
-- player's faction and race given in the race's home zones (RaceStore
-- homeZones), with its real givers.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local pairs = pairs
local tostring = tostring
local concat = table.concat
local sort = table.sort
local strupper = string.upper

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local QuestAccess = ns.Data.QuestAccess

local function listKey(list)
    local copy = {}
    for i, value in ipairs(list or {}) do
        copy[i] = tostring(value)
    end
    sort(copy)
    return concat(copy, ",")
end

-- What copies of one quest share
local function foldKey(quest)
    return concat({ quest.name or "", listKey(quest.classes), tostring(quest.questLevel),
        listKey(quest.rewardItemIDs), listKey(quest.rewardSpellIDs) }, "|")
end

local function contains(list, value)
    for _, entry in ipairs(list or {}) do
        if entry == value then
            return true
        end
    end
    return false
end

local function isForClass(quest, class)
    for _, allowed in ipairs(quest.classes or {}) do
        if strupper(allowed) == class then
            return true
        end
    end
    return false
end

-- The player's copy: one the player's faction and race can take given in the race's home zones, else one they can
-- take, else the first
local function ownCopy(copies, raceID, faction)
    local race = ns.Data.StoreAccess:Get("RaceStore"):Get(raceID)
    local homes = race and race.homeZones
    local takeable
    for _, quest in ipairs(copies) do
        local canTake = (not quest.races or contains(quest.races, raceID))
            and (quest.faction == nil or quest.faction == "Both" or quest.faction == faction)
        local point = quest.giver and quest.giver.point
        if canTake and point and contains(homes, point.mapID) then
            return quest
        end
        takeable = takeable or (canTake and quest) or nil
    end
    return takeable or copies[1]
end

-- One copy standing for another class's quest: the first, given at any class trainer, both factions when the
-- copies span them
local function trainerCopy(copies)
    local view, factions = {}, {}
    for key, value in pairs(copies[1]) do
        view[key] = value
    end
    for _, quest in ipairs(copies) do
        factions[quest.faction or "Both"] = true
    end
    if factions.Both or (factions.Alliance and factions.Horde) then
        view.faction = "Both"
    end
    view.classTrainer, view.copies = true, #copies
    return view
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------

--- `quests` (quest views) with each quest's copies folded into one entry, in the order of each first copy.
--- `class` (e.g. "PRIEST"), `raceID` and `faction` default to the player's.
function QuestAccess:Fold(quests, class, raceID, faction)
    class = class or ns.GameApi:GetPlayerClass()
    raceID = raceID or ns.GameApi:GetPlayerRace()
    faction = faction or ns.GameApi:GetPlayerFaction()
    local groups, order = {}, {}
    for _, quest in ipairs(quests) do
        local key = foldKey(quest)
        if groups[key] then
            local list = groups[key]
            list[#list + 1] = quest
        else
            local list = { quest }
            order[#order + 1] = list
            groups[key] = list
        end
    end
    local out = {}
    for _, copies in ipairs(order) do
        if #copies == 1 then
            out[#out + 1] = copies[1]
        elseif copies[1].classes and not isForClass(copies[1], class) then
            out[#out + 1] = trainerCopy(copies)
        else
            out[#out + 1] = ownCopy(copies, raceID, faction)
        end
    end
    return out
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.Data.QuestAccess)
