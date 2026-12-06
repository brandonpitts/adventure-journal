-- ============================================================================
-- Adventure Journal - Core/Templates/Legendary.lua
-- The legendary template: one legendary's pages (its landing page's art and
-- lore, the quest template for a step's details). Marked Work In Progress
-- and used by no screen: a legendary's collection (Taldramir, the Whispering
-- Wood) shows the collectibles book.
-- ============================================================================
local addonName, ns = ...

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
ns.Templates:Extend("base", "legendary", {
    workInProgress = true,
    -- The template for a step's quest details (the right page)
    quests = "quest",
    -- The landing page: its art (an atlas, AtlasArt's `{ atlas, mode }`; none yet: the missing-art question mark)
    -- and its lore snippet's text key
    landing = { lore = "lore" },
    text = {
        workInProgress = "Work In Progress",
        lore = "",
    },
})

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Registered with ns.Templates)
