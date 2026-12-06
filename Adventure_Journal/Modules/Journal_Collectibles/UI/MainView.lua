-- ============================================================================
-- Journal_Collectibles - UI/MainView.lua
-- The Collectibles tab's navigator (list of collections, a collection's book), built from
-- the collectibles template, with the tab's icon as the list's portrait.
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
local MainView = parent.UI.CollectiblesModule:Navigator(parent.Templates:Get("collectibles"), ns.Constants.ICON)

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.MainView = MainView
