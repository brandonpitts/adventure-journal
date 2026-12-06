-- ============================================================================
-- Adventure Journal - Core/Templates/Instance.lua
-- The base template for instance pages (dungeons and raids): the book and
-- list sizes, the side tabs, the loot categories, the boss list's sections,
-- the slots with their placeholders, and the page's text. The Quests side tab
-- draws from its own quest template (`quests`). Dungeons and Raids extend it
-- with the words that name a dungeon or a raid (each writes its own out in
-- full), their settings and anything else of their own; it is never shown
-- itself (`extendedOnly`). Its check (Templates:AddCheck) covers the sections
-- and the loot categories.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local pairs = pairs
local type = type

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
-- Template Definition
ns.Templates:Extend("base", "instance", {
    -- Shown only through the templates that extend it; their words fill its tabs' titles
    extendedOnly = true,
    -- The template for the Quests side tab
    quests = "quest",

    layout = {
        book = {
            LEFT_WIDTH = 330, BOSS_BTN_WIDTH = 268, BOSS_BTN_HEIGHT = 44, BOSS_BTN_GAP = 30,
            WING_BTN_HEIGHT = 67, WING_BTN_GAP = 18, BOSS_ICON_SIZE = 50, BOSS_RING_SIZE = 68,
            ART_FRAME_WIDTH = 376, ART_FRAME_HEIGHT = 186, RIGHT_CONTENT_WIDTH = 376,
        },
    },

    -- The list cards' second line leads with: "level" (the level range, behind the show-levels setting) or
    -- "size" (the group size)
    listInfo = "level",
    -- Grouping the list under headers: nil for none, or `{ field, setting, text }`: the view field to group by,
    -- the setting (its saved key in the template's settings namespace) that turns it on, and the header's text key
    -- ("%s" the value). Entries without the field come last, under no header.
    listGroups = nil,
    -- Favorites (Core/UI/InstanceFavorites.lua): right-click a list card or wing card to add or remove it;
    -- favorites show a star, and (behind the `showFavoritesGroup` setting) favorite instances and wings are copied
    -- into a Favorites list group above the rest of the list. Saved in the template's settings namespace as
    -- `favorites` and `showFavoritesGroup`. Off for templates that leave it false.
    favorites = false,

    -- The left page header's meta line, in order, joined with `metaSeparator`: "level" (colored by the difficulty-color
    -- setting), "location", "size" (the `header.size` slot; raids list it)
    headerMeta = { "level", "location" },

    -- Side tabs down the window's right edge, in order
    tabs = {
        { key = "overview", title = "overviewTab", icon = "Interface\\Icons\\INV_Misc_Bone_HumanSkull_01" },
        { key = "loot", title = "lootTab", icon = "Interface\\Icons\\INV_Box_02" },
        { key = "quests", title = "questsTab", atlas = "QuestNormal" },
    },

    -- The loot list's categories, in order: `id` the item's category (ItemStore), `title` its header's text key
    lootCategories = {
        { id = "EQUIPMENT", title = "categoryEquipment" },
        { id = "RECIPE", title = "categoryRecipes" },
        { id = "QUEST", title = "categoryQuest" },
        { id = "COLLECTIBLE", title = "categoryCollectibles" },
        { id = "MISC", title = "categoryOther" },
    },

    -- The boss list's sections, in order (InstanceAccess:SectionEncounters sorts encounters into these kinds; one
    -- with none listed isn't drawn). `label`: its header's text key, in `color` (a Styles color name); "zone"
    -- holds the Zone Drops entry.
    encounterSections = {
        { kind = "boss" },
        { kind = "rare", label = "sectionRare", color = "SECTION_RARE" },
        { kind = "minor", label = "sectionMinor", color = "CAPTION" },
        { kind = "challenge", label = "sectionChallenge", color = "SECTION_HEADER" },
        -- Holiday bosses, always listed, last before Zone Drops
        { kind = "event", label = "sectionEvent", color = "LEVEL_EVENT" },
        { kind = "zone", dividerBefore = true },
    },

    -- Fields the page shows and what shows when one is missing (false: nothing). Display overrides target these.
    slots = {
        ["header.title"] = { field = "fullName", placeholder = "?" },
        ["header.crest"] = { field = "crest", placeholder = false },
        ["header.size"] = { field = "maxPlayers", placeholder = false },
        -- A list card's picture crop: nothing by default (the standard crop); a `replace` display override sets
        -- `{ centerV }`, where the crop centers down the picture (0 top, 1 bottom)
        ["card.crop"] = { placeholder = false },
        ["overview.lore"] = { field = "description", placeholder = false },
        ["encounter.description"] = { field = "description", placeholder = false },
        -- The icon an encounter's medallion shows when it has no creature portrait; the medallion shows the
        -- missing-icon question mark when there is none. A `replace` display override sets it (an icon path).
        ["encounter.icon"] = { field = "icon", placeholder = false },
        ["bossList"] = { placeholder = false },
    },

    text = {
        size = "%s Players",
        -- Between the parts of a list card's second line ("Lv 18-23 - Westfall")
        cardSeparator = " - ",
        tierHeader = "Tier %s",
        comingSoon = "Coming Soon",
        lootTab = "Loot",
        encounterLoot = "%s — Loot",
        encounterLootHint = "Viewing categorized item drops for this encounter.",
        zoneDrops = "Zone Drops",
        zoneDropsSearch = "zone drops",
        zoneDropsDescription = "Notable zone-wide drops from creatures throughout %s.",
        -- "%s": the search, colored by the screen
        noMatches = "No encounters or items matching\n\"%s\"",
        noLoot = "No item drops recorded for this encounter.",
        noLootMatches = "No drops matching \"%s\".",
        mapEntrance = "Click to view %s entrance on the World Map.",
        listLevel = "Level %s",
        levelZone = "Zone",
        levelEvent = "Event ??",
        levelRare = "Rare %s",
        unnamedBoss = "Boss",
        mapButton = "Show on Map",
        mapButtonTitle = "Show on World Map",
        lootOffHand = "Off-hand",
        lootRecipe = "Recipe",
        lootQuest = "Quest",
        lootCollectible = "Collectible",
        lootOther = "Other",
        categoryEquipment = "Equipment",
        categoryRecipes = "Recipes",
        categoryQuest = "Quest Items & Keys",
        categoryCollectibles = "Collectibles",
        categoryOther = "Other",
        sectionRare = "Rare Encounters",
        sectionMinor = "Minor & Quest Encounters",
        sectionChallenge = "Dungeon Set Challenges (Tier 0.5)",
        sectionEvent = "Event Encounters",
        listWings = "Wings",
        favoritesHeader = "Favorites",
        favoriteAdd = "<Right-click to add to Favorites>",
        favoriteRemove = "<Right-click to remove from Favorites>",
    },
})

-- Template Check: every boss-list section has a kind and its label's text; every loot category its title's text
ns.Templates:AddCheck("instance", function(template, problem)
    local text = template.text or {}
    for i, section in pairs(template.encounterSections or {}) do
        if not section.kind then
            problem("encounter section " .. i .. " has no kind")
        end
        if section.label and not text[section.label] then
            problem("encounter section " .. i .. " has no label text")
        end
        if section.label and type(section.color) ~= "string" then
            problem("encounter section " .. i .. " has no color name")
        end
    end
    for i, category in pairs(template.lootCategories or {}) do
        if not text[category.title] then
            problem("loot category " .. i .. " has no title text")
        end
    end
end)

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Registered with ns.Templates)
