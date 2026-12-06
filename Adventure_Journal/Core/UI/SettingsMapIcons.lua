-- ============================================================================
-- Adventure Journal - Core/UI/SettingsMapIcons.lua
-- The Settings panel's "Map Icons" section, last on the page: zone and
-- fishing levels, flight paths, boats, zeppelins and trams, and when dungeon
-- and raid entrances show on the world map (the same settings decide the books' Show on Map button).
-- The Map Icons module redraws its pins when one of these changes.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local NAMESPACE = "map_icons"

-- The entrance dropdowns' choices (InstanceAccess:IsEntranceShown)
local ENTRANCE_OPTIONS = {
    { text = "After Minimum Level", value = "min_level" },
    { text = "Only During Level Bracket", value = "bracket" },
    { text = "Always Show", value = "always" },
    { text = "Disabled", value = "disabled" },
}

-- The entrance rows: the setting, its label, the portal atlas beside it, the dropdown's global name, the kind of
-- instance its tooltip names
local ENTRANCES = {
    { key = "dungeonIcons", label = "Dungeon Icons on World Map", atlas = "Dungeon",
      frameName = "AdventureJournalWorldMapIconsDropdown", kind = "dungeon", portal = "blue swirl portals" },
    { key = "raidIcons", label = "Raid Icons on World Map", atlas = "Raid",
      frameName = "AdventureJournalWorldMapRaidIconsDropdown", kind = "raid", portal = "green swirl portals" },
}

--- An entrance row's tooltip text.
local function entranceTip(entrance)
    return "Controls when " .. entrance.kind .. " entrance icons (" .. entrance.portal .. ") appear on the World Map, "
        .. "and when a " .. entrance.kind .. "'s Show on Map button appears.\n\n"
        .. "• After Minimum Level: Visible once your character reaches the " .. entrance.kind .. "'s minimum level "
        .. "(Default).\n• Only During Level Bracket: Only visible while within the recommended level range.\n"
        .. "• Always Show: Always visible regardless of your character's level.\n• Disabled: Hides all "
        .. entrance.kind .. " entrance markers."
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- Builds the "Map Icons" section under `above`, with options for world map markers. Returns its header and its
--- last row.
--- @param panel Frame
function SettingsPanel:CreateMapIconsSection(panel, above)
    local header, divider = self:CreateSectionHeader(panel, "Map Icons",
        "Options and display preferences for world map icons.", above, 26)

    local zone = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showZoneLevels", label = "Show Zone Levels on World Map",
        anchor = { "TOPLEFT", divider, "BOTTOMLEFT", 6, -14 },
        tooltip = "When enabled, hovering over a zone on the World Map displays the zone's recommended level bracket "
            .. "dynamically colored by difficulty.",
    })
    local fishing = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showFishingLevels", label = "Show Fishing Levels on World Map",
        anchor = { "TOPLEFT", zone.label, "BOTTOMLEFT", 0, -18 },
        tooltip = "When enabled, hovering over a zone on the World Map displays the required fishing skill level "
            .. "below the zone title.",
    })
    local flights = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showFlightPaths", label = "Show Flight Paths on World Map",
        anchor = { "TOPLEFT", fishing.label, "BOTTOMLEFT", 0, -18 },
        tooltip = "When enabled, flight master locations are marked on the World Map with winged boot icons.",
    })
    local factionColors = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "useFactionColorsForFlightPaths",
        label = "Use Faction Colors for Faction-Specific Flight Paths",
        anchor = { "TOPLEFT", flights.label, "BOTTOMLEFT", 18, -16 }, parent = flights,
        tooltip = "When enabled, Alliance flight masters appear in blue and Horde in red (neutral in gold). When "
            .. "disabled, all flight paths appear in uniform gold.",
    })
    local enemy = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showEnemyFactionFlightPaths", label = "Show Enemy Faction Flight Paths",
        anchor = { "TOPLEFT", factionColors.label, "BOTTOMLEFT", 0, -14 }, parent = flights,
        tooltip = "When enabled, flight master locations for the opposing faction are shown on your map. When "
            .. "disabled, only your faction's and neutral flight paths are displayed.",
    })

    local transports = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showTransports", label = "Show Boats, Zeppelins, and Trams on World Map",
        anchor = { "TOPLEFT", enemy.label, "BOTTOMLEFT", -18, -18 },
        tooltip = "When enabled, boat docks, zeppelin towers, and tram stations are marked on the World Map: Alliance "
            .. "in blue, Horde in red, and neutral in gold.",
    })
    local enemyTransports = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showEnemyFactionTransports",
        label = "Show Enemy Faction Boats, Zeppelins, and Trams",
        anchor = { "TOPLEFT", transports.label, "BOTTOMLEFT", 18, -16 }, parent = transports,
        tooltip = "When enabled, the opposing faction's boats, zeppelins, and trams are shown on your map. When "
            .. "disabled, only your faction's and neutral ones are displayed.",
    })

    local anchor, offsetX, offsetY = enemyTransports.label, -18, -24
    for _, entrance in ipairs(ENTRANCES) do
        local label = self:CreateDropdownRow(panel, {
            namespace = NAMESPACE, key = entrance.key, options = ENTRANCE_OPTIONS, label = entrance.label,
            frameName = entrance.frameName, anchor = { "TOPLEFT", anchor, "BOTTOMLEFT", offsetX, offsetY },
            tooltip = entranceTip(entrance),
        }).label
        local swirl = panel:CreateTexture(nil, "ARTWORK")
        swirl:SetSize(18, 18)
        swirl:SetPoint("LEFT", label, "RIGHT", 8, 0)
        swirl:SetAtlas(entrance.atlas)
        anchor, offsetX, offsetY = label, 0, -28
    end
    return header, { region = anchor, inset = 6 }
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
