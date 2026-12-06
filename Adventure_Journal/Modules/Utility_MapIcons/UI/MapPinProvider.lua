-- ============================================================================
-- Utility_MapIcons - UI/MapPinProvider.lua
-- World Map pins: which pins show, pooling their frames, and hooking the map.
-- MapPinFrames.lua builds, places and scales the pin frames; MapPinTooltip.lua
-- their tooltips.
-- ============================================================================
local addonName, parent = ...
local ns = parent.MapIcons or {} ; parent.MapIcons = ns

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local _G = _G
local ipairs = ipairs
local hooksecurefunc = hooksecurefunc
local table = table

local Constants = ns.Constants
local Styles = parent.UI.Styles
local MODULE_ID = Constants.MODULE_ID

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
--- Whether a dungeon or raid entrance pin shows: Map Icons and its tab enabled, and its setting (`dungeonIcons` or
--- `raidIcons`) showing it at the player's level.
local function shouldShowPin(pinData)
    if not pinData or not parent.ModuleRegistry:IsModuleEnabled(MODULE_ID) then
        return false
    end
    if not parent.Links:CanOpenInstance(pinData.instanceKey) then
        return false
    end
    local isRaid = pinData.kind == "Raid"
    local setting = parent.Settings:Get(MODULE_ID, isRaid and "raidIcons" or "dungeonIcons")
    return parent.Data.InstanceAccess:IsEntranceShown(setting, pinData.minLevel, pinData.maxLevel)
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MapPinProvider = {
    activePins = {},
    pinPool = {},
    hoveredPin = nil,
    clickCatcher = nil,
    isInitialized = false,
    -- The Map Icons settings the pins read: a change to one redraws them (Core's listener)
    SETTINGS = {
        dungeonIcons = true, raidIcons = true, showFlightPaths = true, useFactionColorsForFlightPaths = true,
        showEnemyFactionFlightPaths = true, showTransports = true, showEnemyFactionTransports = true,
    },
}

--- Recycles all active pins back into the frame pool.
function MapPinProvider:ReleaseAllPins()
    self:HideTooltip()
    for i = #self.activePins, 1, -1 do
        local pin = self.activePins[i]
        pin.Highlight:Hide()
        pin:Hide()
        pin:ClearAllPoints()
        pin.pinData = nil
        self.pinPool[#self.pinPool + 1] = pin
        self.activePins[i] = nil
    end
end

--- Acquires a pin frame and populates it for the current map.
function MapPinProvider:AddPin(pinData)
    local pin = table.remove(self.pinPool) or self:CreatePinFrame()
    pin.pinData = pinData

    -- Layer the pin with Blizzard's map pins (below the player arrow)
    local levelsManager = _G.WorldMapFrame:GetPinFrameLevelsManager()
    local levelType = Constants.PIN.FRAME_LEVEL_TYPES[pinData.kind] or Constants.PIN.FRAME_LEVEL_TYPES.Dungeon
    pin:SetFrameLevel(levelsManager:GetValidFrameLevel(levelType))

    pin:SetScale(Constants.PIN.POI_SCALE / _G.WorldMapFrame:GetCanvasScale())

    if pinData.kind == "Transport" then
        pin:SetSize(Constants.PIN.TRANSPORT_SIZE, Constants.PIN.TRANSPORT_SIZE)
        local atlas = Constants.TRANSPORT_ATLAS[pinData.faction]
        pin.Texture:SetAtlas(atlas)
        Styles:Tint(pin.Texture, "WHITE")
        pin.Highlight:SetAtlas(atlas)
        Styles:Tint(pin.Highlight, "MAP_FLIGHT_HIGHLIGHT")
        pin.Highlight:Hide()
    elseif pinData.kind == "FlightPath" then
        pin:SetSize(Constants.PIN.FLIGHT_SIZE, Constants.PIN.FLIGHT_SIZE)

        local useFactionColors = parent.Settings:Get(MODULE_ID, "useFactionColorsForFlightPaths") == true

        -- The game's flight master atlas: the faction's, or neutral
        local atlas = Constants.ATLAS.TAXI_NEUTRAL
        if useFactionColors then
            if pinData.faction == "Alliance" then
                atlas = Constants.ATLAS.TAXI_ALLIANCE
            elseif pinData.faction == "Horde" then
                atlas = Constants.ATLAS.TAXI_HORDE
            else
                atlas = Constants.ATLAS.TAXI_NEUTRAL
            end
        end

        pin.Texture:SetAtlas(atlas)
        Styles:Tint(pin.Texture, "WHITE")
        pin.Highlight:SetAtlas(atlas)
        Styles:Tint(pin.Highlight, "MAP_FLIGHT_HIGHLIGHT")
        pin.Highlight:Hide()
    else
        pin:SetSize(Constants.PIN.SIZE, Constants.PIN.SIZE)
        local atlas = (pinData.kind == "Raid") and Constants.ATLAS.RAID or Constants.ATLAS.DUNGEON
        pin.Texture:SetAtlas(atlas)
        Styles:Tint(pin.Texture, "WHITE")
        pin.Highlight:SetAtlas(atlas)
        Styles:Tint(pin.Highlight, "WHITE")
        pin.Highlight:Hide()
    end

    self:PositionPin(pin)
    pin:Show()

    self.activePins[#self.activePins + 1] = pin
end

--- Refreshes pins on the current World Map based on active mapID and level filter.
function MapPinProvider:Refresh()
    if not _G.WorldMapFrame:IsShown() then
        return
    end

    ns.AreaLabelProvider:Init()

    self:ReleaseAllPins()

    local mapID = _G.WorldMapFrame:GetMapID()
    if not mapID then
        return
    end

    -- 1. Dungeon / Raid Entrance Pins
    for _, pinData in ipairs(parent.Data.MapAccess:GetEntrancePins(mapID)) do
        if shouldShowPin(pinData) then
            self:AddPin(pinData)
        end
    end

    -- 2. Flight Path Pins
    if parent.Settings:Get(MODULE_ID, "showFlightPaths") == true then
        self:AddFactionPins(parent.Data.MapAccess:GetFlightPins(mapID), "showEnemyFactionFlightPaths")
    end

    -- 3. Boat, Zeppelin and Tram Pins
    if parent.Settings:Get(MODULE_ID, "showTransports") == true then
        self:AddFactionPins(parent.Data.MapAccess:GetTransportPins(mapID), "showEnemyFactionTransports")
    end
end

--- Adds `pins`, leaving out the enemy faction's unless the setting `showEnemyKey` is on.
function MapPinProvider:AddFactionPins(pins, showEnemyKey)
    local showEnemy = parent.Settings:Get(MODULE_ID, showEnemyKey) == true
    local playerFaction = parent.GameApi:GetPlayerFaction() or "Neutral"
    for _, pinData in ipairs(pins) do
        local isEnemy = pinData.faction ~= "Neutral" and pinData.faction ~= playerFaction
        if not isEnemy or showEnemy then
            self:AddPin(pinData)
        end
    end
end

--- Hooks the World Map (once): its scale and size keep the pins' size, and a new map, show or hide redraws them.
function MapPinProvider:Init()
    if self.isInitialized then
        return
    end
    self.isInitialized = true
    local worldMap = _G.WorldMapFrame

    worldMap:HookScript("OnSizeChanged", function()
        MapPinProvider:UpdatePinScale()
    end)
    hooksecurefunc(worldMap, "OnCanvasScaleChanged", function()
        MapPinProvider:UpdatePinScale()
    end)
    hooksecurefunc(worldMap, "OnMapChanged", function()
        MapPinProvider:Refresh()
    end)
    hooksecurefunc(worldMap, "Show", function()
        MapPinProvider:Refresh()
    end)
    hooksecurefunc(worldMap, "Hide", function()
        MapPinProvider:ReleaseAllPins()
    end)
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.MapPinProvider = MapPinProvider
