-- ============================================================================
-- Journal_Collectibles - Constants.lua
-- Collectibles module metadata.
-- ============================================================================
local addonName, parent = ...
local ns = parent.Collectibles or {} ; parent.Collectibles = ns

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local Constants = {
    ADDON_NAME = addonName,
    MODULE_ID = "collectibles",
    TITLE = "Collectibles",
    DESCRIPTION = "Bags, mounts, pets, cosmetics, toys, keepsakes, titles and legendaries from quests, drops and "
        .. "vendors, checked off as you collect them.",
    TAB_ORDER = 30,
    ICON = "Interface\\Icons\\INV_Misc_Map02",
}

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Constants = Constants
ns.UI = ns.UI or {}
