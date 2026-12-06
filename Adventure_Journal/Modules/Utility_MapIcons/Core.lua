-- ============================================================================
-- Utility_MapIcons - Core.lua
-- Registers Map Icons with the Journal: unloading, and the events that draw and refresh its pins.
-- ============================================================================
local addonName, parent = ...
local ns = parent.MapIcons or {} ; parent.MapIcons = ns

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local _G = _G
local CreateFrame = CreateFrame

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local eventFrame = CreateFrame("Frame")

local function onEvent(_, event)
    if event == "PLAYER_LOGIN" then
        ns.MapPinProvider:Init()
        ns.AreaLabelProvider:Init()
        parent.Settings:AddChangeListener(function(_, key)
            -- The provider is gone once the module is unloaded (its namespace emptied)
            if ns.MapPinProvider and ns.MapPinProvider.SETTINGS[key] then
                ns.MapPinProvider:Refresh()
            end
        end)
    elseif event == "PLAYER_LEVEL_UP" then
        if _G.WorldMapFrame:IsShown() then
            ns.MapPinProvider:Refresh()
        end
    end
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MapIconsModule = {
    id = ns.Constants.MODULE_ID,
    title = ns.Constants.TITLE,
    addonName = "Utility_MapIcons",
    description = "Marks dungeon and raid entrances, flight paths, boats, zeppelins and trams on the world map, with "
        .. "each zone's levels and fishing skill under its name.",
    icon = "Interface\\Icons\\INV_Misc_Map02",
    order = 900,
    isUtility = true,
}

--- When the module is disabled: releases the World Map pins, stops the events and empties Map Icons' namespace
--- (a `/reload` brings it back).
function MapIconsModule:OnUnload()
    eventFrame:UnregisterAllEvents()
    eventFrame:SetScript("OnEvent", nil)
    ns.MapPinProvider:ReleaseAllPins()
    table.wipe(ns)
    parent.MapIcons = nil
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Module = MapIconsModule
parent.Core:RegisterModule(MapIconsModule)

eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("PLAYER_LEVEL_UP")
eventFrame:SetScript("OnEvent", onEvent)
