-- ============================================================================
-- Journal_Raids - Template.lua
-- The raid template: Core's instance template with its instance type and
-- settings, the raid's size in the header, the list by tier, and the words
-- that name a raid.
-- ============================================================================
local addonName, parent = ...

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
-- Template Definition
parent.Templates:Extend("instance", "raid", {
    instanceType = "raid",
    settings = "raids",
    -- The Map Icons setting for raid entrances: the world map's pins and the book's Show on Map button
    mapIcons = "raidIcons",
    -- The raid list has favorites
    favorites = true,
    -- The header's meta line: the raid's size after its level
    headerMeta = { "level", "size", "location" },
    -- The raid list: cards show the group size (raids share one level), black alone marks missing art, and
    -- raids can be grouped by tier
    listInfo = "size",
    listGroups = { field = "tier", setting = "groupByTier", text = "tierHeader" },
    layout = { list = { MISSING_ART_ICON = false } },
    text = {
        overviewTab = "Raid Overview",
        overviewTabHint = "View raid lore, artwork, and world map entrance.",
        overviewTabOff = "Overview is only available on the main raid page.",
        overviewTabHow = "Click the raid portrait in the upper-left to enable.",
        allLoot = "All Raid Loot",
        allLootHint = "View every item drop across the entire raid.",
        questsTab = "Raid Quests",
        questsTabHint = "View all quests, questlines, and rewards for this raid.",
        questsTabOff = "No quests available for your faction or class in this raid.",
        noQuests = "No quests available for this raid.",
        headerToAllLoot = "<Click to view All Raid Loot & enable Overview tab>",
        headerToOverview = "<Click to return to Raid Overview>",
        headerSelected = "Main Raid Page selected",
        thisInstance = "the raid",
        noInstanceLoot = "No item drops recorded for this raid.",
        mapEntranceUnnamed = "Click to view raid entrance on the World Map.",
        wingLabel = "Raid Wing",
        allHeader = "Raids",
    },
})

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Registered with parent.Templates)
