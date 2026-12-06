-- ============================================================================
-- Journal_Dungeons - UI/MainView.lua
-- The Dungeons tab: Core's instance list and instance book drawn from the
-- dungeon template, under Core's InstanceNavigator.
-- ============================================================================
local addonName, parent = ...
local ns = parent.Dungeons or {} ; parent.Dungeons = ns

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
local MainView = parent.UI.InstanceModule:Navigator(parent.Templates:Get("dungeon"))

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.MainView = MainView
