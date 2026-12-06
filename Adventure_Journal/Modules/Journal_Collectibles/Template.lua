-- ============================================================================
-- Journal_Collectibles - Template.lua
-- The collectibles template: the collections in their list order (each with
-- the tags that make it and its owned check), the sources in order, the book
-- page's sections, the list groups, the tab's words, its settings namespace,
-- the book's sizes, and the quest template for a collectible's quest page.
-- Its check: TemplateCheck.lua.
-- ============================================================================
local addonName, parent = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- The collections' card picture: the renown plate (Styles' RENOWN_PLATE), in `tint` (a Styles color name; nil for
-- its own colors), greyed first unless `keepColors` (the tint laid over its own colors, stronger)
local function renownCard(tint, keepColors)
    return { asset = "RENOWN_PLATE", mode = "cover", tint = tint, keepColors = keepColors }
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
-- Template Definition
parent.Templates:Extend("base", "collectibles", {
    settings = "collectibles",
    -- The template for a collectible's quest page (the right page)
    quests = "quest",
    -- The book: the left page and its list, the rows (a quest button with the item in a boss-sized medallion, on
    -- the item slab: ROW_SLAB, a SlabButton variant), and the right page's content width (the same as a dungeon's)
    layout = {
        -- The cards' icons (each collection's `icon`) by list layout: `{ size, ring }`; none on four per row
        list = {
            LAYOUTS = {
                two_compact = { icon = { size = 36, ring = 49 } },
                three = { icon = { size = 36, ring = 49 } },
                two_large = { icon = { size = 50, ring = 68 } },
            },
        },
        book = { LEFT_WIDTH = 330, LIST_WIDTH = 304, BTN_WIDTH = 276, BTN_HEIGHT = 44, ICON_SIZE = 50, RING_SIZE = 68,
            RIGHT_CONTENT_WIDTH = 376, ROW_SLAB = "item",
            -- The rows' art in place of the item slab's renown plate
            ROW_ART = { atlas = "GarrLanding-MiddleTile", mode = "tile" } },
    },
    -- How a collectible is obtained: each source's marker (an atlas, on its row and in its page's header), its
    -- name (the page's subtitle: "Mount • Quest Reward"), the line its marker's tooltip explains it with, and its
    -- line in a collection's overview ("Quest Rewards: 5")
    sources = {
        quest = { marker = "QuestNormal", label = "sourceQuest", hint = "sourceQuestHint", count = "countQuest" },
        drop = { marker = "UI-HUD-Nameplates-LevelIndicator-Skull", label = "sourceDrop", hint = "sourceDropHint",
            count = "countDrop" },
        find = { marker = "ShipMissionIcon-Treasure-Map", label = "sourceFind", hint = "sourceFindHint",
            count = "countFind" },
        vendor = { marker = "Auctioneer", label = "sourceVendor", hint = "sourceVendorHint", count = "countVendor" },
        shop = { marker = "128-Store-Main", label = "sourceShop", hint = "sourceShopHint", count = "countShop" },
    },
    -- The sources in order: a collectible from more than one stands under the first (its row, page and level),
    -- and a collection's overview counts them in this order
    sourceOrder = { "quest", "drop", "vendor", "shop", "find" },
    -- The sections on a collection's page, in order: "both" (both factions' collectibles, no header), "player"
    -- (the player's faction's, under its name), "other" (the other faction's, under theirs, while the setting
    -- lists them), "collected" (owned ones, under `title`). A collection with its own `sections` shows those in
    -- place of "both" and "player".
    sections = {
        { key = "both" },
        { key = "player" },
        { key = "other" },
        { key = "collected", title = "sectionCollected" },
    },
    -- Which collection an item is, by its tags: the collections tried in this order, the first whose `tags` the
    -- item carries taking it (keepsakes are hand-tagged, so they come before the tags a keepsake may also carry)
    tagOrder = { "keepsakes", "toys", "mounts", "pets", "bags", "shirts", "tabards", "transmog" },
    -- The landing page's list groups after the first (which has no header), in order: `{ key, title }`
    listGroups = {
        { key = "cosmetics", title = "groupCosmetics" },
        { key = "legendaries", title = "groupLegendaries" },
    },
    -- The collections, in list order: one card each. `key` names it in code, `title` is its text key,
    -- `collectibleTitle` the text key of what one of its collectibles is called ("Mount"), `about` the lines
    -- describing it (its card's tooltip and its book's overview);
    -- `listGroup` the list group it sits in (none: the first, without a header); `art` the card's picture (AtlasArt:
    -- an atlas, or an `asset` named in Styles, `mode` "tile" to repeat it at its own size, else it covers the card,
    -- less its `trim`; `tint` a Styles color it's drawn in, greyed first; none: the missing-art question mark);
    -- `sections`: its page split under headers by the item's equip slot (`{ title, slots }`, the last without slots
    -- taking the rest); `learned`: the item is used up to learn it (a mount, a pet), so its Loot and Purchase say
    -- "To learn:" (else "To collect:"); `icon`: its card's medallion and the window's portrait while its book is
    -- open (none: the question mark); `elite`: the elite dragon around that icon; `total`: how many it will hold,
    -- when known before they're listed; `underConstruction` shows the card disabled, marked Under Construction;
    -- `tags`: the item tags that put an item in it (see `tagOrder`); `holdsTitles`: it holds the titles the quests
    -- tagged `title` reward instead of items; `owned`: the game's check that says it's owned, after its quests
    -- (CollectibleOwned: "mount", "pet", "toy", "appearance", "title", "carried"; none: its quests only).
    collections = {
        { key = "bags", title = "collectionBags", collectibleTitle = "collectibleTitleBags", about = "aboutBags",
            tags = { "bag" }, owned = "carried",
            icon = "Interface\\Icons\\INV_Misc_Bag_08",
            art = renownCard() },
        { key = "mounts", title = "collectionMounts", collectibleTitle = "collectibleTitleMounts",
            about = "aboutMounts", learned = true,
            tags = { "mount" }, owned = "mount",
            icon = "Interface\\Icons\\Ability_Mount_RidingHorse",
            art = renownCard("CARD_TINT_STEEL") },
        { key = "pets", title = "collectionPets", collectibleTitle = "collectibleTitlePets", about = "aboutPets",
            learned = true,
            tags = { "pet" }, owned = "pet",
            icon = "Interface\\Icons\\Ability_Hunter_BeastCall",
            art = renownCard("CARD_TINT_CRIMSON") },
        { key = "toys", title = "collectionToys", collectibleTitle = "collectibleTitleToys", about = "aboutToys",
            tags = { "toy" }, owned = "toy",
            icon = "Interface\\Icons\\INV_Misc_Toy_10",
            art = renownCard("CARD_TINT_GOLD") },
        { key = "keepsakes", title = "collectionKeepsakes", collectibleTitle = "collectibleTitleKeepsakes",
            about = "aboutKeepsakes",
            tags = { "collectible" }, owned = "carried",
            icon = "Interface\\Icons\\INV_Misc_OrnateBox",
            art = renownCard("CARD_TINT_MOSS") },
        { key = "titles", title = "collectionTitles", collectibleTitle = "collectibleTitleTitles",
            about = "aboutTitles",
            holdsTitles = true, owned = "title",
            icon = "Interface\\Icons\\INV_Scroll_11",
            art = renownCard("CARD_TINT_AZURE") },
        -- Cosmetics: shirts and tabards by their slot; transmog the rest (outfits, headwear), the game's Cosmetic armor
        { key = "shirts", title = "collectionShirts", collectibleTitle = "collectibleTitleShirts",
            about = "aboutShirts",
            listGroup = "cosmetics", tags = { "shirt" }, owned = "appearance",
            icon = "Interface\\Icons\\INV_Shirt_Red_01",
            art = renownCard("CARD_TINT_ROSE") },
        { key = "tabards", title = "collectionTabards", collectibleTitle = "collectibleTitleTabards",
            about = "aboutTabards",
            listGroup = "cosmetics", tags = { "tabard" }, owned = "appearance",
            icon = "Interface\\Icons\\INV_Shirt_GuildTabard_01",
            art = renownCard("CARD_TINT_ROSE") },
        { key = "transmog", title = "collectionTransmog", collectibleTitle = "collectibleTitleTransmog",
            about = "aboutTransmog",
            listGroup = "cosmetics", tags = { "cosmetic" }, owned = "appearance",
            icon = "Interface\\Icons\\Spell_Nature_AstralRecalGroup",
            art = renownCard("CARD_TINT_ROSE"),
            -- Its page by slot: each section's equip slots (the game's tokens); the last, with none, takes the rest
            sections = {
                { title = "slotHead", slots = { "INVTYPE_HEAD" } },
                { title = "slotShoulder", slots = { "INVTYPE_SHOULDER" } },
                { title = "slotBack", slots = { "INVTYPE_CLOAK" } },
                { title = "slotChest", slots = { "INVTYPE_CHEST", "INVTYPE_ROBE" } },
                { title = "slotWrist", slots = { "INVTYPE_WRIST" } },
                { title = "slotHands", slots = { "INVTYPE_HAND" } },
                { title = "slotWaist", slots = { "INVTYPE_WAIST" } },
                { title = "slotLegs", slots = { "INVTYPE_LEGS" } },
                { title = "slotFeet", slots = { "INVTYPE_FEET" } },
                { title = "slotOther" },
            } },
        -- Legendaries: one collection each
        { key = "taldramir", title = "collectionTaldramir", collectibleTitle = "collectibleTitleLegendary",
            about = "aboutTaldramir",
            listGroup = "legendaries", elite = true, total = 1, icon = "Interface\\Icons\\INV_Misc_QuestionMark",
            art = renownCard("CARD_TINT_LEGENDARY", true) },
    },
    text = {
        collectionBags = "Bags",
        collectionMounts = "Mounts",
        collectionPets = "Pets",
        collectionShirts = "Shirts",
        collectionTabards = "Tabards",
        collectionTransmog = "Transmog",
        groupCosmetics = "Cosmetics",
        groupLegendaries = "Legendaries",
        collectionTaldramir = "Taldramir, the Whispering Wood",
        collectibleTitleLegendary = "Legendary",
        aboutTaldramir = "A legendary, and a collection of its own. We don't know anything about Taldramir, the "
            .. "Whispering Wood yet: how it's obtained and what it takes will be added here once they're found.",
        collectionToys = "Toys",
        collectionKeepsakes = "Keepsakes",
        collectionTitles = "Titles",
        underConstruction = "Under Construction",
        ownedCount = "%d / %d",
        collectibleTitleBags = "Bag",
        collectibleTitleMounts = "Mount",
        collectibleTitlePets = "Pet",
        collectibleTitleShirts = "Shirt",
        collectibleTitleTabards = "Tabard",
        collectibleTitleTransmog = "Transmog",
        collectibleTitleToys = "Toy",
        collectibleTitleKeepsakes = "Keepsake",
        collectibleTitleTitles = "Title",
        sourceQuest = "Quest Reward",
        sourceDrop = "Drop",
        sourceFind = "World Find",
        sourceVendor = "Vendor",
        sourceQuestHint = "Earned by completing a quest.",
        sourceDropHint = "Dropped by a boss or creature.",
        sourceFindHint = "Found out in the world.",
        sourceVendorHint = "Sold by a vendor.",
        sourceShop = "Shop",
        sourceShopHint = "Comes with a pack from the Blizzard Shop.",
        shopName = "Blizzard Shop",
        shopIncludedIn = "Included In",
        -- "%s": the smallest pack that includes it
        shopPackLine = "The %s, and every larger pack.",
        location = "Location",
        droppedBy = "Dropped by %s in %s.",
        dropsAnywhere = "Drops anywhere in %s.",
        unknownPlace = "Unknown location",
        dropInside = "It stands inside an instance.",
        noCoords = "Location coordinates unavailable.",
        pinTarget = "Drop Location",
        loot = "Loot",
        openBoss = "<Click to open its page>",
        openInstance = "<Click to open its page>",
        vendorSoldBy = "Sold By",
        soldIn = "Sold by %s in %s.",
        alsoSoldBy = "Also Sold By",
        vendorLine = "%s, %s",
        requirements = "Requirements",
        requiresStanding = "%s with %s",
        requiresRank = "PvP Rank: %s",
        factionFallback = "Faction #%s",
        slotHead = "Head",
        slotShoulder = "Shoulder",
        slotBack = "Back",
        slotChest = "Chest",
        slotWrist = "Wrist",
        slotHands = "Hands",
        slotWaist = "Waist",
        slotLegs = "Legs",
        slotFeet = "Feet",
        slotOther = "Other",
        purchase = "Purchase",
        toCollect = "To collect:",
        toLearn = "To learn:",
        sectionCollected = "Collected",
        underConstructionHint = "Not available yet.",
        noCollectibles = "No collectibles listed yet.",
        -- "%s": the search, colored by the screen
        noMatches = "No collectibles matching\n\"%s\"",
        unknownTitle = "Unknown Title",
        overviewMeta = "Collection Overview",
        overviewTally = "In This Collection",
        tallyCollected = "Collected: %d of %d",
        countQuest = "Quest Rewards: %d",
        countDrop = "Drops: %d",
        countVendor = "Sold by Vendors: %d",
        countFind = "World Finds: %d",
        countShop = "From the Shop: %d",
        headerToOverview = "<Click to return to the Collection Overview>",
        headerSelected = "Collection Overview selected",
        aboutBags = "Bags worth seeking out: quest rewards, rare drops and the special stock of a few vendors. "
            .. "The plain bags sold in every town aren't listed.",
        aboutMounts = "Mounts to ride across Azeroth, from faction vendors, quests and the bosses that drop them. "
            .. "Each is learned when used and kept in your Collections window.",
        aboutPets = "Companion pets that follow you on your travels, from quests, vendors and the creatures that "
            .. "drop them. Each is learned when used and kept in your Collections window.",
        aboutToys = "Toys with a playful use, from party tricks to an unusual hearthstone. Each is learned when used "
            .. "and kept in your Collections window.",
        aboutKeepsakes = "Curious items kept in your bags for their use or their story. Unlike toys they aren't "
            .. "learned: lose one and it's gone.",
        aboutTitles = "Titles to show beside your name, each earned by completing a quest.",
        aboutShirts = "Shirts worn under your armor for their look, from quests, vendors and the creatures that drop "
            .. "them.",
        aboutTabards = "Tabards that show where your loyalties lie: cities, factions and battlegrounds. Many ask for "
            .. "a reputation before a vendor will sell them.",
        aboutTransmog = "Outfits and headwear worn for their look alone, sorted by the slot each piece is worn in.",
    },
})

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Registered with parent.Templates)
