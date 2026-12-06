-- ============================================================================
-- Adventure Journal - Core/UI/SettingsFavorites.lua
-- The Dungeons and Raids sections' "Show Favorites at Top of List" rows:
-- whether favorite instances and wings (right-click a card) are also copied
-- into a Favorites list group at the top of that tab's list. Their stars show
-- either way.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local TITLE = "Show Favorites at Top of List"

-- Each tab's row text, by its settings namespace
local DESCRIPTIONS = {
    dungeons = "Right-click a dungeon on the Dungeons tab list, or a wing on a dungeon's wing page, to add it to "
        .. "your Favorites (right-click again to remove it). Favorites show a gold star in their top-right corner.\n\n"
        .. "When enabled, favorite dungeons and wings are also listed under their own Favorites header at the top "
        .. "of the Dungeons tab list, above every dungeon. When disabled, only the stars mark them.",
    raids = "Right-click a raid on the Raids tab list to add it to your Favorites (right-click again to remove it). "
        .. "Favorites show a gold star in their top-right corner.\n\n"
        .. "When enabled, favorite raids are also listed under their own Favorites header at the top of the Raids "
        .. "tab list, above every raid. When disabled, only the stars mark them.",
}

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- Adds the "Show Favorites at Top of List" row for the `namespace` tab ("dungeons" or "raids") under `anchor` (a row
--- label). Returns its label.
--- @param panel Frame
--- @param anchor FontString
--- @param namespace string
--- @return FontString
function SettingsPanel:CreateFavoritesRow(panel, anchor, namespace)
    return self:CreateCheckboxRow(panel, {
        namespace = namespace, key = "showFavoritesGroup", label = TITLE, tooltip = DESCRIPTIONS[namespace],
        anchor = { "TOPLEFT", anchor, "BOTTOMLEFT", 0, -22 },
    }).label
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
