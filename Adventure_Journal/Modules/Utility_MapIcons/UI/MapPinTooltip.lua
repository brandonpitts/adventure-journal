-- ============================================================================
-- Utility_MapIcons - UI/MapPinTooltip.lua
-- A pin's tooltip: an entrance's name, kind and levels with the click hint,
-- or a flight point's name and faction.
-- ============================================================================
local addonName, parent = ...
local ns = parent.MapIcons or {} ; parent.MapIcons = ns

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local GameTooltip = GameTooltip
local tostring = tostring

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Templates = parent.Templates
local Styles = parent.UI.Styles
-- The base template's text key for an entrance pin's kind, and for a flight path pin's faction, and the faction's
-- Styles color
local KIND_TEXT = { Dungeon = "mapDungeon", Raid = "mapRaid" }
local FLIGHT_TEXT = { Alliance = "mapFlightAlliance", Horde = "mapFlightHorde", Neutral = "mapFlightNeutral" }
local FLIGHT_COLOR = { Alliance = "MAP_FLIGHT_ALLIANCE", Horde = "MAP_FLIGHT_HORDE", Neutral = "GOLD" }

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MapPinProvider = ns.MapPinProvider

--- Shows `pin`'s tooltip: an entrance's name, kind, levels and click hint, or a flight point's name and faction.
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
        Styles:TooltipLine(GameTooltip, Templates:BaseText(FLIGHT_TEXT[faction]), FLIGHT_COLOR[faction])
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
