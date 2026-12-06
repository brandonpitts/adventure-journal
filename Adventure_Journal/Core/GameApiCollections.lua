-- ============================================================================
-- Adventure Journal - Core/GameApiCollections.lua
-- GameApi's collection calls (GameApi.lua holds the rest): whether the player
-- has learned a mount or pet from its item, owns a toy or an item's
-- appearance, knows a title, or carries an item in their bags or bank. Each
-- answers true or false, or nil when the client leaves the answer empty (the
-- item not one of its kind).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local select = select
local C_Item = C_Item
local C_MountJournal = C_MountJournal
local C_PetJournal = C_PetJournal
local C_TransmogCollection = C_TransmogCollection
local PlayerHasToy = PlayerHasToy
local IsTitleKnown = IsTitleKnown

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local GameApi = ns.GameApi

--- Whether the player has learned the mount `itemID` teaches (the mount journal), or nil.
function GameApi:IsMountItemCollected(itemID)
    local mountID = C_MountJournal.GetMountFromItem(itemID)
    if not mountID then
        return nil
    end
    -- GetMountInfoByID's 11th answer is isCollected
    return (select(11, C_MountJournal.GetMountInfoByID(mountID)))
end

--- Whether the player has the pet `itemID` teaches (the pet journal: one or more of its species), or nil.
function GameApi:IsPetItemCollected(itemID)
    -- GetPetInfoByItemID's 13th answer is the species
    local speciesID = select(13, C_PetJournal.GetPetInfoByItemID(itemID))
    if not speciesID then
        return nil
    end
    local collected = C_PetJournal.GetNumCollectedInfo(speciesID)
    return collected and collected > 0
end

--- Whether the player has the toy `itemID` in their toy box.
function GameApi:HasToy(itemID)
    return PlayerHasToy(itemID)
end

--- Whether the player has collected `itemID`'s appearance (the transmog collection).
function GameApi:HasItemAppearance(itemID)
    return C_TransmogCollection.PlayerHasTransmog(itemID)
end

--- Whether the player knows the title `titleID`.
function GameApi:IsTitleKnown(titleID)
    return IsTitleKnown(titleID)
end

--- Whether the player carries `itemID` in their bags or bank (the bank as the game last saw it).
function GameApi:HasItem(itemID)
    return C_Item.GetItemCount(itemID, true) > 0
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.GameApi)
