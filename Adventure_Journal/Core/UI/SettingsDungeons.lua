-- ============================================================================
-- Adventure Journal - Core/UI/SettingsDungeons.lua
-- The Settings panel's "Dungeons" section, under the Quests section: the
-- dungeon list's sort, layout and Favorites, and what the boss lists show.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local NAMESPACE = "dungeons"

local SORT_OPTIONS = {
    { text = "Level Ascending (Default)", value = "level" },
    { text = "Level Descending", value = "levelDesc" },
    { text = "Alphabetical (A-Z)", value = "alphabetical" },
}

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- Builds the "Dungeons" section under `above`: its header and every Dungeons tab option row. Returns its header
--- and its last row.
--- @param panel Frame
function SettingsPanel:CreateDungeonsSection(panel, above)
    local header, divider = self:CreateSectionHeader(panel, "Dungeons",
        "Options and display preferences for the Dungeons tab.", above, 26)

    local sort = self:CreateDropdownRow(panel, {
        namespace = NAMESPACE, key = "listSort", options = SORT_OPTIONS, label = "Sort Dungeon List by",
        frameName = "AdventureJournalDungeonSortDropdown", anchor = { "TOPLEFT", divider, "BOTTOMLEFT", 6, -16 },
        tooltip = "Controls how dungeon cards are ordered on the Dungeons tab list:\n\n• Level Ascending: Lowest level "
            .. "range first, matching official Blizzard Looking For Group brackets (Default).\n• Level Descending: "
            .. "Highest level range first.\n• Alphabetical (A-Z): Sorted alphabetically by dungeon name.",
    })
    local layout = self:CreateLayoutRow(panel, {
        namespace = NAMESPACE, label = "Dungeon List Layout", frameName = "AdventureJournalDungeonLayoutDropdown",
        anchor = { "TOPLEFT", sort.label, "BOTTOMLEFT", 0, -22 },
        cards = "dungeon cards", tab = "Dungeons", wide = "the name, levels, and zone",
        small = "the name and levels centered",
    })
    local favoritesLabel = self:CreateFavoritesRow(panel, layout.label, NAMESPACE)

    local levels = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showBossLevel", label = "Show Levels on Dungeon List and Boss List Buttons",
        anchor = { "TOPLEFT", favoritesLabel, "BOTTOMLEFT", 0, -22 },
        tooltip = "When enabled, recommended levels are displayed on dungeon list cards and boss list buttons. When "
            .. "disabled, levels are hidden on tiles and list buttons, while remaining visible on the dungeon heading "
            .. "and selected boss overview.",
    })
    local color = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showBossDifficultyColor", label = "Show Dungeon Difficulty Color",
        anchor = { "TOPLEFT", levels.label, "BOTTOMLEFT", 16, -14 }, parent = levels,
        tooltip = "When enabled, boss levels are dynamically colored green, yellow, orange, or red based on your "
            .. "character's current level. When disabled, levels use default neutral colors.",
    })
    local minor = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showMinorMonsters", label = "Show Minor / Quest Monsters",
        anchor = { "TOPLEFT", color.label, "BOTTOMLEFT", -16, -14 },
        tooltip = "When enabled, minor dungeon encounters and quest targets without dragon borders are shown in the "
            .. "left encounter list. When disabled, only dungeon bosses, rare spawns, and zone drops are displayed.",
    })
    local challenges = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showChallenges", label = "Show Dungeon Set Challenges (Tier 0.5)",
        anchor = { "TOPLEFT", minor.label, "BOTTOMLEFT", 0, -22 },
        tooltip = "When enabled, summonable Dungeon Set 2 (Tier 0.5) challenge bosses (such as Lord Valthalak, Mor "
            .. "Grayhoof, Jarien and Sothos, Kormok, Theldren, and Isalien) are displayed in a dedicated challenge "
            .. "section.",
    })
    local incomplete = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showIncompleteBosses", label = "Show Unverified Bosses",
        anchor = { "TOPLEFT", challenges.label, "BOTTOMLEFT", 0, -22 },
        tooltip = "When enabled, the boss list includes encounters the journal knows only by name, with no loot, "
            .. "creature or description recorded yet. They still appear in search results either way.",
    })
    return header, { region = incomplete.label, inset = 6 }
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
