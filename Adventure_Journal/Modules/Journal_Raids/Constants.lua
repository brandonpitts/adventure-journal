-- ============================================================================
-- Journal_Raids - Constants.lua
-- Raids module metadata.
-- ============================================================================
local addonName, parent = ...
local ns = parent.Raids or {} ; parent.Raids = ns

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
    MODULE_ID = "raids",
    TITLE = "Raids",
    DESCRIPTION = "Explore raids on WoW Forever: raid sizes, boss encounters, and item drops.",
    TAB_ORDER = 20,
    ICON = "Interface\\Icons\\INV_Misc_Head_Dragon_01",
}

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Constants = Constants
ns.UI = ns.UI or {}
