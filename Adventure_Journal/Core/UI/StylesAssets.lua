-- ============================================================================
-- Adventure Journal - Core/UI/StylesAssets.lua
-- The named art and sounds of Styles (Styles.lua holds the colors, fonts and
-- sizes): the game's textures and atlases the screens draw with, and the
-- game's sounds they play.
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
local Styles = ns.UI.Styles

-- The game's art the screens use, by name: texture paths, and atlases (names ending in ATLAS)
Styles.ASSETS = {
    WHITE_8X8 = "Interface\\Buttons\\WHITE8X8",
    MISSING_ICON = "Interface\\Icons\\INV_Misc_QuestionMark",
    PORTRAIT_MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask",
    -- The window: its portrait, the journal's own icon (the Settings page, the minimap button, a module without
    -- one), the header's gear and its highlight
    JOURNAL_PORTRAIT = "Interface\\EncounterJournal\\UI-EJ-PortraitIcon",
    JOURNAL_ICON = "Interface\\Icons\\INV_Misc_Book_09",
    GEAR_ICON = "Interface\\Buttons\\UI-OptionsButton",
    BUTTON_HIGHLIGHT = "Interface\\Buttons\\UI-Common-MouseHilight",
    -- The breadcrumb's steps (the Home button's art) and the overflow button's arrow (BreadcrumbStepArt crops
    -- them)
    BREADCRUMB_STEP = "Interface\\HelpFrame\\CS_HelpTextures",
    BREADCRUMB_ARROW = "Interface\\Buttons\\SquareButtonTextures",
    -- The minimap button
    MINIMAP_BG = "Interface\\Minimap\\UI-Minimap-Background",
    MINIMAP_BORDER = "Interface\\Minimap\\MiniMap-TrackingBorder",
    MINIMAP_HIGHLIGHT = "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight",
    -- The keybind box's border, and the alert icon on the Settings banner and Advanced Searching's warning
    TOOLTIP_BORDER = "Interface\\Tooltips\\UI-Tooltip-Border",
    ALERT_ICON = "Interface\\DialogFrame\\UI-Dialog-Icon-AlertNew",
    -- The Settings panel's horizontal line, under section headers in the instance lists
    SECTION_LINE_ATLAS = "Options_HorizontalDivider",
    -- The game's favorites star (the Pet Journal's; Wowpedia Iconsmall-obj111), on favorite instance cards
    FAVORITE_ATLAS = "PetJournal-FavoritesIcon",
    -- A page header's faction crest
    CREST = { Horde = "Interface\\Timer\\Horde-Logo", Alliance = "Interface\\Timer\\Alliance-Logo" },
    -- The medallion's classification dragons: gold for bosses, silver for rares (the rare one isn't on Forever,
    -- so a rare shows none)
    ELITE_DRAGON_ATLAS = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold",
    RARE_DRAGON_ATLAS = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver",
    -- The slabs' fills: parchment, pale parchment, and the renown plate (the item rows' and the collections'
    -- cards), its own frame at its left and right ends cut off (AtlasArt's trim, in atlas px)
    PARCHMENT = "Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal",
    PALE_PARCHMENT = "Interface\\AchievementFrame\\UI-Achievement-Parchment-Horizontal-Desaturated",
    RENOWN_PLATE = { atlas = "UI-Journeys-Renown-Button", trim = { 16, 16, 0, 0 } },
    -- A loot row's name plate, and a reward's hover highlight
    ITEM_PLATE = "Interface\\QuestFrame\\UI-QuestItemNameFrame",
    REWARD_HIGHLIGHT = "Interface\\Buttons\\ButtonHilight-Square",
    -- The hand cursor over the waypoint and quest log buttons
    POINTER_CURSOR = "Interface\\CURSOR\\Point",
    -- The overview: the Show on Map button's entrance icon and the art's frame
    ENTRANCE_ATLAS = "Dungeon",
    ART_BORDER = "Interface\\DialogFrame\\UI-DialogBox-Border",
    -- The Zone Drops entry's icon in the boss list
    ZONE_DROPS_ICON = "Interface\\Icons\\INV_Box_01",
    -- Quest markers: done (a check), in progress and available, and a questline's campaign shields (Wowpedia
    -- Iconsmall-obj311 with "!"; obj312 with "?" while in progress, greyed whole)
    QUEST_DONE = "Interface\\RaidFrame\\ReadyCheck-Ready",
    QUEST_ACTIVE_ATLAS = "QuestTurnin",
    QUEST_AVAILABLE_ATLAS = "QuestNormal",
    QUESTLINE_ACTIVE_ATLAS = "quest-campaign-turnin",
    QUESTLINE_AVAILABLE_ATLAS = "quest-campaign-available",
}

-- The journal's sounds: our name -> the game's sound name (a SOUNDKIT key), played with GameApi:PlaySound(name)
Styles.SOUNDS = {
    CLICK = "IG_MAINMENU_OPTION",               -- a button: breadcrumbs, reload, module rows, map pins
    SELECT = "IG_MAINMENU_OPTION_CHECKBOX_ON",  -- choosing a card, boss, quest, wing or the page header
    CHECKBOX_ON = "IG_MAINMENU_OPTION_CHECKBOX_ON",
    CHECKBOX_OFF = "IG_MAINMENU_OPTION_CHECKBOX_OFF",
    TAB = "IG_CHARACTER_INFO_TAB",
    PAGE_TURN = "IG_ABILITY_PAGE_TURN",
    OPEN = "IG_CHARACTER_INFO_OPEN",
    CLOSE = "IG_CHARACTER_INFO_CLOSE",
    PIN_TRACK = "UI_MAP_WAYPOINT_SUPER_TRACK_ON", -- the game's chime for tracking a map pin: Pin to Map
}

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds ASSETS and SOUNDS to ns.UI.Styles)
