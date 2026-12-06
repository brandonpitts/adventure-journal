-- ============================================================================
-- Adventure Journal - Core/UI/Styles.lua
-- The named styles every screen draws with: colors, fonts and sizes here,
-- art and sounds in StylesAssets.lua. A file asks for a style by name instead
-- of writing its own numbers, color codes or art paths.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local floor = math.floor
local format = string.format

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local Styles = {
    -- A major section header in the instance lists ("Tier 1"): centered between the two halves of its line, `gap`
    -- px from each; outlined for weight (Friz Quadrata has no bold face). The line is `lineThickness` px thick
    -- and each half fades out over its last `lineFade` px at both ends.
    LIST_HEADER = { font = "GameFontNormalLarge", size = 18, flags = "OUTLINE", gap = 12, lineThickness = 2,
        lineFade = 60 },

    -- Colors: { r, g, b } or { r, g, b, a }
    COLORS = {
        -- Signature divider: bronze highlight line and recessed shadow line
        DIVIDER_HIGHLIGHT = { 0.65, 0.52, 0.28, 0.80 },
        DIVIDER_SHADOW = { 0.08, 0.06, 0.04, 0.55 },
        -- A list group header's line: the Settings panel's line color
        LIST_HEADER_LINE = { 0.84, 0.62, 0.42, 0.65 },
        -- Every dividing line on a light background (the Parchment theme): dark bronze
        DIVIDER_ON_LIGHT = { 0.30, 0.19, 0.07, 0.95 },
        -- Medallion: the dark well behind the icon and the hover glow
        MEDALLION_WELL = { 0.04, 0.04, 0.03, 0.96 },
        MEDALLION_GLOW = { 1.0, 0.92, 0.65, 0.35 },
        MEDALLION_RING_GLOW = { 1.0, 0.90, 0.60, 0.70 },

        -- Text shared by many blocks
        GOLD = { 1.0, 0.82, 0.0 },                -- the game's gold: tooltip titles, quest names and titles
        WHITE = { 1.0, 1.0, 1.0, 1.0 },
        TEXT_SHADOW = { 0, 0, 0, 1 },
        LORE = { 0.92, 0.86, 0.72 },              -- lore and descriptions on the right page
        QUIET_TEXT = { 0.80, 0.72, 0.55 },        -- an empty list's note, a level tag without difficulty colors
        CAPTION = { 0.75, 0.70, 0.60 },           -- small captions and an item's type line
        LABEL_GOLD = { 1.0, 0.82, 0.15 },         -- a button's or card's gold label
        -- A book page's header
        HEADER_TITLE = { 1.0, 1.0, 1.0 },
        HEADER_TITLE_HOVER = { 1.0, 0.96, 0.72 },
        HEADER_META = { 0.82, 0.72, 0.52 },       -- the meta line under a title ("Lv 17-26 • Westfall")
        -- A gold section header on the right page (loot categories, quest sections) and the line under it
        SECTION_HEADER = { 1.0, 0.82, 0.20 },
        SECTION_LINE = { 0.68, 0.52, 0.20, 0.40 },
        -- Tooltips
        TOOLTIP_HINT = { 0.25, 0.92, 0.32 },      -- a click hint: "<Left-click to ...>" (style rule 9)
        TOOLTIP_DETAIL = { 0.70, 0.70, 0.70 },    -- coordinates
        TOOLTIP_OFF = { 0.75, 0.75, 0.75 },       -- an unavailable action's title
        TOOLTIP_REASON = { 0.60, 0.60, 0.60 },    -- why it's unavailable
        TOOLTIP_BODY = { 0.90, 0.90, 0.90 },      -- a side tab's explanation
        TOOLTIP_NOTE = { 0.85, 0.85, 0.85 },      -- a longer note (an instance's description, a module's)
        TOOLTIP_META = { 0.90, 0.82, 0.62 },      -- an instance tooltip's levels and size
        TOOLTIP_LABEL = { 0.95, 0.95, 0.95 },     -- a wing's name in an instance tooltip
        TOOLTIP_ERROR = { 1.0, 0.25, 0.25 },      -- "can't do that in combat"
        TOOLTIP_WARNING = { 1.0, 0.40, 0.40 },
        -- The game's red for an error at the top of the screen, and our chat messages' "[Adventure Journal]"
        ERROR_MESSAGE = { 1.0, 0.10, 0.10 },
        CHAT_PREFIX = { 0.85, 0.70, 0.30 },
        -- The window: the header's pushed settings button, the landing page's subtitle, parchment ink
        BUTTON_PUSHED = { 0.80, 0.80, 0.80 },
        PAGE_SUBTITLE = { 0.75, 0.75, 0.75 },
        PARCHMENT_INK = { 0.10, 0.07, 0.04 },
        -- The breadcrumb track: its fill, inner shadow, center rail and bronze edges
        CRUMB_FILL = { 0.13, 0.12, 0.10, 0.92 },
        CRUMB_INNER_SHADOW = { 0.03, 0.03, 0.03, 0.65 },
        CRUMB_RAIL = { 0.32, 0.26, 0.17, 0.42 },
        CRUMB_EDGE_TOP = { 0.28, 0.23, 0.15, 0.95 },
        CRUMB_EDGE_BOTTOM = { 0.48, 0.39, 0.24, 0.95 },
        CRUMB_EDGE_SIDE = { 0.36, 0.29, 0.18, 0.95 },
        -- The keybind box: fill, border, border while listening, and "Not Bound"
        KEYBIND_FILL = { 0.085, 0.066, 0.074, 1 },
        KEYBIND_BORDER = { 0.46, 0.45, 0.43, 1 },
        KEYBIND_BORDER_ACTIVE = { 0.95, 0.85, 0.35, 1 },
        KEYBIND_UNBOUND = { 0.55, 0.54, 0.52 },
        -- The Settings panel: the banner, notes, dividers, a disabled row, the boxed Advanced Search and module rows
        SETTINGS_SUBTITLE = { 0.75, 0.72, 0.66 },
        SETTINGS_DIVIDER = { 0.68, 0.52, 0.20, 0.45 },
        SETTINGS_BANNER_FILL = { 0.18, 0.12, 0.04, 0.94 },
        SETTINGS_BANNER_EDGE = { 0.95, 0.78, 0.25, 0.95 },
        SETTINGS_BANNER_SIDE = { 0.95, 0.78, 0.25, 1.0 },
        SETTINGS_BANNER_TEXT = { 0.91, 0.87, 0.82 },
        SETTINGS_WARNING = { 1.0, 0.38, 0.38 },   -- Advanced Searching's "Warning:"
        SETTINGS_NOTE = { 0.68, 0.64, 0.56 },
        SETTINGS_ROW_DIVIDER = { 0.68, 0.52, 0.20, 0.35 },
        SETTINGS_DISABLED = { 0.50, 0.50, 0.50 },
        SETTINGS_HELP = { 0.82, 0.79, 0.72 },
        SETTINGS_BOX_FILL = { 0.11, 0.09, 0.07, 0.85 },
        SETTINGS_BOX_TOP = { 0.45, 0.36, 0.21, 0.70 },
        SETTINGS_BOX_BOTTOM = { 0.28, 0.22, 0.13, 0.70 },
        MODULE_ROW_FILL = { 0.12, 0.11, 0.09, 0.88 },
        MODULE_ROW_TOP = { 0.45, 0.36, 0.21, 0.78 },
        MODULE_ROW_BOTTOM = { 0.26, 0.21, 0.13, 0.78 },
        MODULE_ROW_SIDE = { 0.36, 0.29, 0.17, 0.78 },
        -- A module row's addon name and its state: unloaded, enabled, waiting on a reload
        MODULE_QUIET = { 0.50, 0.50, 0.50 },
        MODULE_ENABLED = { 0.25, 1.0, 0.25 },
        MODULE_RELOAD = { 1.0, 0.80, 0.0 },
        -- Small icon buttons (map pin, quest log): hovered, unavailable, and the highlight
        ICON_HOVER = { 1.0, 0.95, 0.60, 1.0 },
        ICON_OFF = { 0.40, 0.40, 0.40, 0.50 },
        ICON_HIGHLIGHT = { 0.95, 0.80, 0.35, 0.35 },
        -- Boss list names
        ENCOUNTER_NAME = { 1.0, 0.88, 0.55 },
        ENCOUNTER_NAME_HOVER = { 1.0, 0.94, 0.68 },
        ENCOUNTER_NAME_SELECTED = { 1.0, 0.98, 0.82 },
        -- Level tags without difficulty colors, and a level the data doesn't know
        LEVEL_EVENT = { 1.0, 0.75, 0.30 },
        LEVEL_RARE = { 0.75, 0.85, 0.95 },
        LEVEL_UNKNOWN = { 0.92, 0.86, 0.70 },
        -- The boss list's Rares header (the other sections' headers use CAPTION, SECTION_HEADER and LEVEL_EVENT)
        SECTION_RARE = { 0.85, 0.90, 1.0 },
        -- Loot rows and quest rewards
        UNUSABLE = { 0.90, 0.20, 0.20 },          -- an armor or weapon type the player can't use
        LOOT_SOURCE = { 0.92, 0.78, 0.42 },       -- where an item drops
        ROW_HIGHLIGHT = { 1.0, 0.90, 0.65, 0.08 },
        REWARD_LOADING = { 0.80, 0.80, 0.80 },    -- a reward's name while the client loads it
        -- Quest pages and lists
        QUEST_NAME_SELECTED = { 1.0, 0.94, 0.50 },
        QUEST_BODY = { 0.92, 0.88, 0.80 },
        QUEST_XP = { 0.80, 0.95, 0.80 },
        QUEST_MARKER_ACTIVE = { 0.85, 0.85, 0.85 }, -- an in-progress marker, desaturated
        STEP_DONE = { 0.40, 0.90, 0.45 },
        STEP_ACTIVE = { 0.88, 0.88, 0.88 },
        STEP_ARROW = { 0.85, 0.75, 0.50 },
        -- Instance art: the overview's banner, its dark backing and fade, and a black box where art is missing
        ART_BANNER = { 1.0, 0.84, 0.18 },
        ART_BACKING = { 0.06, 0.05, 0.04, 0.98 },
        ART_SHADE_TOP = { 0, 0, 0, 0.80 },
        ART_SHADE_BOTTOM = { 0, 0, 0, 0.05 },
        ART_BLANK = { 0, 0, 0, 1 },
        -- Stone cards: the line under the name, a loading screen in the window (dimmed so the text reads), an
        -- atlas picture in the window (UI art made to carry text: full brightness), and a disabled card's text
        CARD_SUBTEXT = { 0.92, 0.86, 0.70 },
        CARD_WINDOW_DIM = { 0.60, 0.60, 0.60 },
        CARD_ATLAS_ART = { 1.0, 1.0, 1.0 },
        -- A card picture's tint (drawn in grey, then colored): the collectible kinds' renown plates
        CARD_TINT_STEEL = { 0.75, 0.82, 0.92 },
        CARD_TINT_CRIMSON = { 0.90, 0.22, 0.20 },
        CARD_TINT_GOLD = { 1.00, 0.82, 0.32 },
        CARD_TINT_MOSS = { 0.55, 0.78, 0.35 },
        CARD_TINT_AZURE = { 0.38, 0.64, 1.00 },
        CARD_TINT_ROSE = { 1.00, 0.56, 0.66 },
        CARD_TINT_LEGENDARY = { 1.00, 0.55, 0.05 },  -- over the plate's own colors (not greyed), for a deeper orange
        CARD_DISABLED = { 0.55, 0.55, 0.55 },
        -- Slab buttons (SlabButton): shared edges and the variants' fills
        SLAB_SHADOW = { 0.02, 0.02, 0.01, 0.60 },
        SLAB_RIM = { 0.12, 0.09, 0.06, 0.95 },
        SLAB_RIM_SELECTED = { 0.85, 0.65, 0.20, 1.0 },
        SLAB_EDGE_TOP = { 0.56, 0.44, 0.26, 0.70 },
        SLAB_EDGE_LEFT = { 0.48, 0.38, 0.22, 0.60 },
        SLAB_EDGE_BOTTOM = { 0.04, 0.03, 0.02, 0.95 },
        SLAB_HOVER = { 0.95, 0.80, 0.35, 0.18 },
        SLAB_ENCOUNTER_FILL = { 0.85, 0.75, 0.60, 0.90 },
        SLAB_ENCOUNTER_SELECTED = { 1.0, 0.92, 0.72, 1.0 },
        SLAB_ENCOUNTER_RIGHT = { 0.05, 0.04, 0.02, 0.95 },
        SLAB_ENCOUNTER_GLOW = { 0.85, 0.62, 0.18, 0.24 },
        SLAB_PALE_FILL = { 1.0, 1.0, 1.0, 1.0 },
        SLAB_PALE_UNSELECTED = { 0.88, 0.86, 0.82, 0.95 },
        SLAB_PALE_SELECTED = { 1.0, 0.96, 0.85, 1.0 },
        SLAB_PALE_RIGHT = { 0.04, 0.03, 0.02, 0.95 },
        SLAB_QUEST_GLOW = { 0.85, 0.62, 0.18, 0.28 },
        SLAB_BACKING = { 0.05, 0.04, 0.03, 1.0 },   -- under an art fill, so its see-through parts show dark
        -- Map Icons: a flight path's faction in its tooltip (Neutral is GOLD), a flight pin's highlight, and the
        -- zone label's fishing line
        MAP_FLIGHT_ALLIANCE = { 0.25, 0.60, 1.0 },
        MAP_FLIGHT_HORDE = { 1.0, 0.25, 0.25 },
        MAP_FLIGHT_HIGHLIGHT = { 1.0, 1.0, 1.0, 0.45 },
        MAP_FISHING = { 0.82, 0.78, 0.70 },
    },

    -- Our own fonts (the game's font objects, such as GameFontNormal, are used by name where they're needed)
    FONTS = {
        -- A stone card's name: the game's Morpheus face; QuestTitleFont where the file can't be set
        CARD_NAME = { file = "Fonts\\MORPHEUS.TTF", size = 14, flags = "" },
    },

    SIZES = {
        DIVIDER_FADE = 28,         -- length of the fade at each end of a divider
        DIVIDER_THICKNESS = 4,
        -- A book page's header, from the left page's top: the medallion, the title's drop below the medallion's
        -- top, and the divider under it. The right page sits RIGHT_PAGE_DROP lower; its headers add it back.
        HEADER_MEDALLION_Y = -7,
        HEADER_MEDALLION = 38,
        HEADER_RING = 52,
        HEADER_TITLE_DROP = 2,
        HEADER_DIVIDER_Y = -52,
        RIGHT_PAGE_DROP = 10,
    },
}

--- Applies a named color to a texture's vertex color.
function Styles:Tint(texture, name)
    local c = self.COLORS[name]
    texture:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
end

--- A named color as r, g, b, a.
function Styles:Color(name)
    local c = self.COLORS[name]
    return c[1], c[2], c[3], c[4] or 1
end

--- A named color as r, g, b (no alpha), for calls whose next argument isn't an alpha.
function Styles:RGB(name)
    local c = self.COLORS[name]
    return c[1], c[2], c[3]
end

--- Colors a font string's text with a named color.
function Styles:TextColor(fontString, name)
    fontString:SetTextColor(self:Color(name))
end

--- `text` in a color code for r, g, b (0-1), for a part of a line in its own color.
function Styles:ColorizeRGB(text, r, g, b)
    return format("|cff%02x%02x%02x%s|r", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5), text)
end

--- `text` in a color code for a named color.
function Styles:Colorize(text, name)
    return self:ColorizeRGB(text, self:RGB(name))
end

--- Adds a tooltip line in a named color; `wrap` wraps long text.
function Styles:TooltipLine(tooltip, text, name, wrap)
    local r, g, b = self:RGB(name)
    tooltip:AddLine(text, r, g, b, wrap)
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI = ns.UI or {}
ns.UI.Styles = Styles
