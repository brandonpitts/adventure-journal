-- ============================================================================
-- Adventure Journal - Core/UI/SettingsCollectibles.lua
-- The Settings panel's "Collectibles" section, under the Raids section: the
-- Collectibles tab list's layout, and whether the other faction's
-- collectibles are listed.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local NAMESPACE = "collectibles"

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- Builds the "Collectibles" section under `above`: its header, the list layout row and the other faction's row.
--- Returns its header and its last row.
--- @param panel Frame
function SettingsPanel:CreateCollectiblesSection(panel, above)
    local header, divider = self:CreateSectionHeader(panel, "Collectibles",
        "Options and display preferences for the Collectibles tab.", above, 26)

    local layout = self:CreateLayoutRow(panel, {
        namespace = NAMESPACE, label = "Collectibles List Layout",
        frameName = "AdventureJournalCollectiblesLayoutDropdown", anchor = { "TOPLEFT", divider, "BOTTOMLEFT", 6, -16 },
        cards = "cards", tab = "Collectibles", wide = "the name on the left", small = "the name centered",
    })
    local factions = self:CreateCheckboxRow(panel, {
        namespace = NAMESPACE, key = "showOtherFactions", label = "Show Other Faction's Collectibles",
        anchor = { "TOPLEFT", layout.label, "BOTTOMLEFT", 0, -22 },
        tooltip = "Also list the other faction's collectibles, under its faction's name, and count them on the cards. "
            .. "Off: only your faction's collectibles and those for both factions.",
    })
    return header, { region = factions.label, inset = 6 }
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
