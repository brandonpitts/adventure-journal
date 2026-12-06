-- ============================================================================
-- Adventure Journal - Core/UI/SettingsRaids.lua
-- The Settings panel's "Raids" section, under the Dungeons section:
-- grouping the raid list by tier, its sort order, its layout, and its
-- Favorites list group.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local NAMESPACE = "raids"

local SORT_OPTIONS = {
    { text = "Group Size Ascending (Default)", value = "sizeAsc" },
    { text = "Group Size Descending", value = "sizeDesc" },
}

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- Builds the "Raids" section under `above`: its header and every Raids tab option row. Returns its header and its
--- last row.
--- @param panel Frame
function SettingsPanel:CreateRaidsSection(panel, above)
    local header, divider = self:CreateSectionHeader(panel, "Raids",
        "Options and display preferences for the Raids tab.", above, 26)

    local group = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "groupByTier", label = "Group Raids by Raid Tier",
        anchor = { "TOPLEFT", divider, "BOTTOMLEFT", 6, -16 },
        tooltip = "When enabled, the Raids tab list shows each raid tier under its own header (Tier 1, Tier 2, ...), "
            .. "with raids outside any tier last. The sort order applies within each tier.",
    })
    local sort = self:CreateDropdownRow(panel, {
        namespace = NAMESPACE, key = "listSort", options = SORT_OPTIONS, label = "Sort Raid List by",
        frameName = "AdventureJournalRaidSortDropdown", anchor = { "TOPLEFT", group.label, "BOTTOMLEFT", 0, -22 },
        tooltip = "Controls how raid cards are ordered on the Raids tab list (within each tier when grouped by tier):"
            .. "\n\n• Group Size Ascending: smallest raids first (Default).\n• Group Size Descending: largest raids "
            .. "first.",
    })
    local layout = self:CreateLayoutRow(panel, {
        namespace = NAMESPACE, label = "Raid List Layout", frameName = "AdventureJournalRaidLayoutDropdown",
        anchor = { "TOPLEFT", sort.label, "BOTTOMLEFT", 0, -22 },
        cards = "raid cards", tab = "Raids", wide = "the name, group size, and zone",
        small = "the name and group size centered",
    })
    return header, { region = self:CreateFavoritesRow(panel, layout.label, NAMESPACE), inset = 6 }
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
