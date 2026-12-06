-- ============================================================================
-- Adventure Journal - Core/GameApi.lua
-- The client calls the Journal makes, each wrapped once: the player (class,
-- faction, race, level, where they are), item info, quality colors, item and
-- spell tooltips and clicks, class names and colors, creature portraits,
-- atlases, the Collections art, the world map and waypoints, the player's
-- quest log, shift-clicked item links, and sounds. Each wrapper uses the one
-- call Forever provides, checked against the client's own API lists
-- (BlizzardInterfaceResources, forever branch). Not wrapped: the frame
-- toolkit (frames, tooltips' lines, dropdowns, timers, the cursor, modifier
-- keys, the combat check, ReloadUI); the bindings (KeybindManager.lua) and
-- the reputation calls (GameApiReputation.lua), each in its own Core file; and
-- the DataStore's own client lookups (its Live.lua), which load without Core.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local type = type
local hooksecurefunc = hooksecurefunc
local CreateFrame = CreateFrame
local C_AddOns = C_AddOns
local C_Item = C_Item
local C_Map = C_Map
local C_QuestLog = C_QuestLog
local C_Spell = C_Spell
local C_SuperTrack = C_SuperTrack
local C_Texture = C_Texture
local GameTooltip = GameTooltip
local InCombatLockdown = InCombatLockdown
local UIErrorsFrame = UIErrorsFrame
local ERR_NOT_IN_COMBAT = ERR_NOT_IN_COMBAT
local UiMapPoint = UiMapPoint
local SetPortraitTextureFromCreatureDisplayID = SetPortraitTextureFromCreatureDisplayID
local HandleModifiedItemClick = HandleModifiedItemClick
local ChatFrameUtil = ChatFrameUtil
local PlaySound = PlaySound
local SOUNDKIT = SOUNDKIT
local UnitClass = UnitClass
local UnitFactionGroup = UnitFactionGroup
local UnitRace = UnitRace
local UnitEffectiveLevel = UnitEffectiveLevel
local GetInstanceInfo = GetInstanceInfo
local GetSubZoneText = GetSubZoneText
local LOCALIZED_CLASS_NAMES_MALE = LOCALIZED_CLASS_NAMES_MALE
local RAID_CLASS_COLORS = RAID_CLASS_COLORS

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- Whether the Blizzard_Collections addon (the stone background's template) has been loaded
local collectionsLoaded = false

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local GameApi = {}

--- The player's class as the game's file token ("WARRIOR").
function GameApi:GetPlayerClass()
    local _, classToken = UnitClass("player")
    return classToken
end

--- The player's faction: "Alliance" or "Horde" (nil before the game has set it).
function GameApi:GetPlayerFaction()
    return UnitFactionGroup("player")
end

--- The player's race ID.
function GameApi:GetPlayerRace()
    local _, _, raceID = UnitRace("player")
    return raceID
end

--- The player's level: the effective one, which the game's own difficulty colors use.
function GameApi:GetPlayerLevel()
    return UnitEffectiveLevel("player")
end

--- The instance the player is in: its instance ID and the client's type for it ("none" outside, "party", "raid").
--- @return number|nil instanceID, string clientType
function GameApi:GetCurrentInstance()
    local _, clientType, _, _, _, _, _, instanceID = GetInstanceInfo()
    return instanceID, clientType
end

--- The subzone the player stands in (the name under the minimap), "" when none.
function GameApi:GetSubZone()
    return GetSubZoneText()
end

--- A class's name as the game shows it ("Priest"), from its file token or stored name ("PRIEST", "Priest").
function GameApi:GetClassName(class)
    return LOCALIZED_CLASS_NAMES_MALE[class:upper()]
end

--- A class's color, from its file token or stored name: `{ r, g, b }`, or nil for an unknown class.
function GameApi:GetClassColor(class)
    local color = RAID_CLASS_COLORS[class:upper()]
    return color and { color.r, color.g, color.b } or nil
end

--- Plays one of the journal's sounds by its name in the style table (Styles.SOUNDS: "CLICK", "TAB", ...).
function GameApi:PlaySound(name)
    PlaySound(SOUNDKIT[ns.UI.Styles.SOUNDS[name]])
end

--- Creates the Collections window's stone background (CollectionsBackgroundTemplate) in `parent`, loading its
--- addon the first time.
--- @return Frame
function GameApi:CreateCollectionsBackground(parent)
    if not collectionsLoaded then
        C_AddOns.LoadAddOn("Blizzard_Collections")
        collectionsLoaded = true
    end
    return CreateFrame("Frame", nil, parent, "CollectionsBackgroundTemplate")
end

--- A map's info (C_Map.GetMapInfo: name, mapType, parentMapID, ...), or nil.
function GameApi:GetMapInfo(uiMapID)
    return C_Map.GetMapInfo(uiMapID)
end

--- The map under a point of `uiMapID` (x and y 0-1), or nil.
function GameApi:GetMapInfoAtPosition(uiMapID, x, y)
    return C_Map.GetMapInfoAtPosition(uiMapID, x, y)
end

--- An item's info (C_Item.GetItemInfo's 13 returns). An item the client hasn't loaded yet is requested, and
--- answered from its instant info instead: name, link, level and price are nil, quality 1.
--- @param itemID number
function GameApi:GetItemInfo(itemID)
    if not itemID then
        return nil
    end
    C_Item.RequestLoadItemDataByID(itemID)
    local name, link, quality, itemLevel, reqLevel, itemType, subType, maxStack, equipLoc, texture, price,
        classID, subclassID = C_Item.GetItemInfo(itemID)
    if name then
        return name, link, quality, itemLevel, reqLevel, itemType, subType, maxStack, equipLoc, texture, price,
            classID, subclassID
    end
    local _, instType, instSubType, instEquipLoc, icon, instClassID, instSubclassID = C_Item.GetItemInfoInstant(itemID)
    if instType or instClassID then
        return nil, nil, 1, nil, nil, instType, instSubType, nil, instEquipLoc, icon, nil, instClassID, instSubclassID
    end
    return nil
end

--- An item's icon, or nil.
function GameApi:GetItemIcon(itemID)
    return C_Item.GetItemIconByID(itemID)
end

--- An item's equip slot token ("INVTYPE_HEAD", "" when it isn't worn), known without loading the item.
function GameApi:GetItemEquipSlot(itemID)
    local _, _, _, equipLoc = C_Item.GetItemInfoInstant(itemID)
    return equipLoc
end

--- The color of an item quality (default 1, common).
--- @return number r, number g, number b
function GameApi:GetQualityColor(quality)
    local r, g, b = C_Item.GetItemQualityColor(quality or 1)
    return r, g, b
end

--- Shows the item tooltip for `owner`: the item link when there is one, else the item ID.
function GameApi:ShowItemTooltip(owner, itemID, itemLink)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if itemLink and itemLink:find("|Hitem:") then
        GameTooltip:SetHyperlink(itemLink)
    else
        GameTooltip:SetItemByID(itemID)
    end
    GameTooltip:Show()
end

--- A spell's name and icon from the client (nil until it has loaded them).
function GameApi:GetSpellInfo(spellID)
    local info = C_Spell.GetSpellInfo(spellID)
    return info and info.name, info and info.iconID
end

function GameApi:ShowSpellTooltip(owner, spellID)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetSpellByID(spellID)
    GameTooltip:Show()
end

--- A click on a spell: Shift links it in chat.
function GameApi:HandleSpellClick(spellID)
    local link = C_Spell.GetSpellLink(spellID)
    if link then
        HandleModifiedItemClick(link)
    end
end

--- A click on an item: Shift links it in chat, Ctrl previews it in the dressing room (the game's own handling).
function GameApi:HandleItemClick(itemLink)
    if itemLink then
        HandleModifiedItemClick(itemLink)
    end
end

--- Draws a creature's 2D portrait into `texture`; false when the display ID is unusable.
--- @return boolean
function GameApi:SetCreaturePortrait(texture, displayID)
    if type(displayID) ~= "number" or displayID <= 0 then
        return false
    end
    SetPortraitTextureFromCreatureDisplayID(texture, displayID)
    return true
end

--- An atlas's info and file, or nil when this client lacks the atlas.
--- @return table|nil info, number|string|nil file
function GameApi:GetAtlasInfo(name)
    local info = C_Texture.GetAtlasInfo(name)
    local file = info and (info.file or info.filename)
    if file and info.width and info.width > 0 then
        return info, file
    end
end

--- Shows the game's own "can't do that in combat" error at the top of the screen.
function GameApi:ShowCombatError()
    UIErrorsFrame:AddMessage(ERR_NOT_IN_COMBAT, ns.UI.Styles:RGB("ERROR_MESSAGE"))
end

--- Opens the world map on `uiMapID` (the Journal stays open). Out of combat only.
-- Opens through C_Map, never OpenWorldMap or WorldMapFrame:SetMapID: those taint the map's pins, and the
-- game then blocks the map's own SetPassThroughButtons calls.
function GameApi:OpenWorldMap(uiMapID)
    if InCombatLockdown() then
        self:ShowCombatError()
        return
    end
    C_Map.OpenWorldMap(uiMapID)
end

--- Places and tracks the game's own map pin at x, y on `uiMapID` (x and y as 0-1 or 0-100).
function GameApi:SetWaypoint(uiMapID, x, y)
    if not (uiMapID and x and y) then
        return
    end
    local normX = (x > 1) and (x / 100) or x
    local normY = (y > 1) and (y / 100) or y
    C_Map.ClearUserWaypoint()
    if C_Map.CanSetUserWaypointOnMap(uiMapID) then
        C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(uiMapID, normX, normY))
        C_SuperTrack.SetSuperTrackedUserWaypoint(true)
    end
end

--- Whether the player has completed the quest.
function GameApi:IsQuestCompleted(questID)
    return C_QuestLog.IsQuestFlaggedCompleted(questID) == true
end

--- Whether the quest is in the player's quest log.
function GameApi:IsQuestActive(questID)
    return C_QuestLog.IsOnQuest(questID) == true
end

--- Opens the world map and quest log to one quest's details, showing only that quest on the map (what clicking
--- a quest's title in the objective tracker does). The quest must be in the player's quest log.
function GameApi:OpenQuestInLog(questID)
    if questID and self:IsQuestActive(questID) then
        -- Read when called: the world map's quest log loads with the map, after this file
        _G.QuestMapFrame_OpenToQuestDetails(questID)
    end
end

--- Calls `handler(itemName)` when the player shift-clicks an item link anywhere and no chat box is open to take
--- it (a chat box keeps priority). Runs after the game's own link handling; `handler` decides whether to use it.
function GameApi:OnItemLinkInserted(handler)
    hooksecurefunc(ChatFrameUtil, "InsertLink", function(link)
        if type(link) ~= "string" or not link:find("|Hitem:", 1, true) then
            return
        end
        if ChatFrameUtil.GetActiveWindow() then
            return
        end
        local name = link:match("|h%[(.-)%]|h")
        if name and name ~= "" then
            handler(name)
        end
    end)
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.GameApi = GameApi
