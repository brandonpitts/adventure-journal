-- ============================================================================
-- Journal_Dungeons - Template.lua
-- The dungeon template: Core's instance template with its instance type,
-- settings and favorites, and the words that name a dungeon.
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
parent.Templates:Extend("instance", "dungeon", {
    instanceType = "dungeon",
    settings = "dungeons",
    -- The Map Icons setting for dungeon entrances: the world map's pins and the book's Show on Map button
    mapIcons = "dungeonIcons",
    -- The dungeon list has favorites
    favorites = true,
    text = {
        overviewTab = "Dungeon Overview",
        overviewTabHint = "View dungeon lore, artwork, and world map entrance.",
        overviewTabOff = "Overview is only available on the main dungeon page.",
        overviewTabHow = "Click the dungeon portrait in the upper-left to enable.",
        allLoot = "All Dungeon Loot",
        allLootHint = "View every item drop across the entire dungeon.",
        questsTab = "Dungeon Quests",
        questsTabHint = "View all quests, questlines, and rewards for this dungeon.",
        questsTabOff = "No quests available for your faction or class in this dungeon.",
        noQuests = "No quests available for this dungeon.",
        headerToAllLoot = "<Click to view All Dungeon Loot & enable Overview tab>",
        headerToOverview = "<Click to return to Dungeon Overview>",
        headerSelected = "Main Dungeon Page selected",
        thisInstance = "the dungeon",
        noInstanceLoot = "No item drops recorded for this dungeon.",
        mapEntranceUnnamed = "Click to view dungeon entrance on the World Map.",
        wingLabel = "Dungeon Wing",
        allHeader = "Dungeons",
    },
})

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Registered with parent.Templates)
