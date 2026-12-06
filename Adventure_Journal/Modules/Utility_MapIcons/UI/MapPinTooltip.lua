-- ============================================================================
-- Utility_MapIcons - UI/MapPinTooltip.lua
-- A pin's tooltip: an entrance's name, kind and levels with the click hint,
-- a flight point's name and faction, or a transport stop's name, faction,
-- vehicle and destinations.
-- ============================================================================
local addonName, parent = ...
local ns = parent.MapIcons or {} ; parent.MapIcons = ns

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local GameTooltip = GameTooltip
local ipairs = ipairs
local tostring = tostring

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Templates = parent.Templates
local Styles = parent.UI.Styles
local FACTION_COLOR = ns.Constants.FACTION_COLOR
-- The base template's text key for an entrance pin's kind, a flight path pin's faction, and a transport pin's
-- faction and vehicle
local KIND_TEXT = { Dungeon = "mapDungeon", Raid = "mapRaid" }
local FLIGHT_TEXT = { Alliance = "mapFlightAlliance", Horde = "mapFlightHorde", Neutral = "mapFlightNeutral" }
local FACTION_TEXT = { Alliance = "mapAlliance", Horde = "mapHorde", Neutral = "mapNeutral" }
local VEHICLE_TEXT = { boat = "mapBoat", zeppelin = "mapZeppelin", tram = "mapTram", air = "mapAirTransport" }

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MapPinProvider = ns.MapPinProvider

--- Shows `pin`'s tooltip.
function MapPinProvider:ShowTooltip(pin)
    local data = pin.pinData
    if not data then
        return
    end

    GameTooltip:SetOwner(pin, "ANCHOR_RIGHT")
    GameTooltip:ClearLines()

    if data.kind == "FlightPath" then
        -- The flight point's name, then its faction in the faction's color
        Styles:TooltipLine(GameTooltip, data.name or Templates:BaseText("mapFlightPath"), "WHITE")
        local faction = FLIGHT_TEXT[data.faction] and data.faction or "Neutral"
        Styles:TooltipLine(GameTooltip, Templates:BaseText(FLIGHT_TEXT[faction]), FACTION_COLOR[faction])
        GameTooltip:Show()
        return
    end

    if data.kind == "Transport" then
        -- The stop's name, its faction and vehicle in the faction's color, then where it goes
        Styles:TooltipLine(GameTooltip, data.name, "WHITE")
        Styles:TooltipLine(GameTooltip, Templates:BaseText(VEHICLE_TEXT[data.vehicle],
            Templates:BaseText(FACTION_TEXT[data.faction])), FACTION_COLOR[data.faction])
        for _, destinationName in ipairs(data.destinationNames) do
            Styles:TooltipLine(GameTooltip, Templates:BaseText("mapTransportTo", destinationName), "WHITE")
        end
        GameTooltip:Show()
        return
    end

    -- The instance's name, then its kind in gold ("Dungeon" or "Raid")
    local kindText = Templates:BaseText(KIND_TEXT[data.kind] or KIND_TEXT.Dungeon)
    Styles:TooltipLine(GameTooltip, data.name or kindText, "WHITE")
    Styles:TooltipLine(GameTooltip, kindText, "GOLD")

    -- Level range, colored by difficulty for the player like the journal's dungeon cards
    if data.minLevel then
        local levels = (data.maxLevel and data.maxLevel ~= data.minLevel)
            and Templates:BaseText("levelRange", data.minLevel, data.maxLevel) or tostring(data.minLevel)
        GameTooltip:AddLine(Templates:BaseText("mapLevel", levels),
            parent.LevelColors:ForRange(data.minLevel, data.maxLevel))
    end

    -- The click hint
    Styles:TooltipLine(GameTooltip, Templates:BaseText("mapOpenJournal"), "TOOLTIP_HINT")

    GameTooltip:Show()
end

--- Hides a pin's tooltip.
function MapPinProvider:HideTooltip()
    GameTooltip:Hide()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.MapPinProvider)
