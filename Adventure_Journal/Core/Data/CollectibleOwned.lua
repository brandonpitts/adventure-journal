-- ============================================================================
-- Adventure Journal - Core/Data/CollectibleOwned.lua
-- Whether the player owns a collectible: a chain of checks, stopping at the
-- first that says owned. A completed quest that gives it first (owned for
-- good, even once the item is gone), then the game's check its collection
-- names in the collectibles template (the mount or pet journal, the toy box,
-- the transmog collection, the known titles, or carried in the bags or bank).
-- A check the client can't answer is skipped. Also tells listeners when a
-- collection may have changed (a mount, pet, toy, appearance or title
-- learned, the bags or bank changed, a quest turned in), once per burst.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local CreateFrame = CreateFrame
local C_Timer = C_Timer
local tremove = table.remove

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local function appearance(view)
    return ns.GameApi:HasItemAppearance(view.itemID)
end

local function carried(view)
    return ns.GameApi:HasItem(view.itemID)
end

-- The game's checks a collection can name (its `owned`), run after the quest check (`view` -> true when owned)
local CHECKS = {
    mount = function(view) return ns.GameApi:IsMountItemCollected(view.itemID) end,
    pet = function(view) return ns.GameApi:IsPetItemCollected(view.itemID) end,
    toy = function(view) return ns.GameApi:HasToy(view.itemID) end,
    appearance = appearance,
    title = function(view) return view.title and ns.GameApi:IsTitleKnown(view.title.titleID) end,
    carried = carried,
}

-- The game's events after which a collection may have changed (one a client doesn't know is skipped)
local EVENTS = { "NEW_MOUNT_ADDED", "NEW_PET_ADDED", "PET_JOURNAL_LIST_UPDATE", "NEW_TOY_ADDED", "TOYS_UPDATED",
    "TRANSMOG_COLLECTION_UPDATED", "KNOWN_TITLES_UPDATE", "BAG_UPDATE_DELAYED", "PLAYERBANKSLOTS_CHANGED",
    "BANKFRAME_OPENED", "QUEST_TURNED_IN" }

-- Events close together call the listeners once, this long after the first
local BURST_SECONDS = 0.5

local listeners, eventFrame, burstTimer = {}, nil, nil
-- How many bursts have passed: a feed that keeps owned states rereads them once it changes
local generation = 0

local function notify()
    burstTimer = nil
    generation = generation + 1
    for _, callback in ipairs(listeners) do
        callback()
    end
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectibleOwned = {}

--- Whether the player owns `view` (a collectible view: its itemID, title and questIDs): a completed quest that gives
--- it first (owned for good, even once the item is gone), then the game's check named `checkName` (its collection's
--- `owned`; nil: the quests only).
function CollectibleOwned:IsOwned(view, checkName)
    local QuestAccess = ns.Data.QuestAccess
    for _, questID in ipairs(view.questIDs or {}) do
        if QuestAccess:IsQuestCompleted(questID) then
            return true
        end
    end
    local check = checkName and CHECKS[checkName]
    return check ~= nil and check(view) == true
end

--- Whether `checkName` names one of the game's checks (a collection's `owned`).
function CollectibleOwned:HasCheck(checkName)
    return CHECKS[checkName] ~= nil
end

--- Calls `callback()` when a collection may have changed (once per burst of the game's events).
function CollectibleOwned:AddChangeListener(callback)
    listeners[#listeners + 1] = callback
    if eventFrame then
        return
    end
    eventFrame = CreateFrame("Frame")
    for _, event in ipairs(EVENTS) do
        eventFrame:RegisterEvent(event)
    end
    eventFrame:SetScript("OnEvent", function()
        if not burstTimer then
            burstTimer = C_Timer.NewTimer(BURST_SECONDS, notify)
        end
    end)
end

--- A number that changes, before the listeners are called, each time a collection may have changed.
function CollectibleOwned:Generation()
    return generation
end

--- Stops calling `callback`.
function CollectibleOwned:RemoveChangeListener(callback)
    for i = #listeners, 1, -1 do
        if listeners[i] == callback then
            tremove(listeners, i)
        end
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Data = ns.Data or {}
ns.Data.CollectibleOwned = CollectibleOwned
