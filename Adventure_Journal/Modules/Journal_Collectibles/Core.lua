-- ============================================================================
-- Journal_Collectibles - Core.lua
-- Registers the Collectibles module with the Journal (Core's
-- CollectiblesModule).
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
local CollectiblesModule = parent.UI.CollectiblesModule:Register(ns, "Collectibles", ns.Constants, ns.UI.MainView)

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Module = CollectiblesModule
