-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/QuestSections.lua
-- The sections of a quest's detail (QuestPage.lua's section models):
-- Objectives, a Quest Source or Turn-In row with its map pin, Requirements,
-- and Rewards. Each draws through a QuestDetail writer (`detail`) at a given
-- x and y and returns the y below it, so the questline view and the single-quest
-- view share them with their own spacing.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local select = select
local max = math.max
local min = math.min
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local GOLD = Styles.COLORS.SECTION_HEADER
local BODY = Styles.COLORS.QUEST_BODY
local XP = Styles.COLORS.QUEST_XP
local META = Styles.COLORS.HEADER_META
local LORE = Styles.COLORS.LORE
local LORE_SPACING = 4 -- between a lore text's lines, as on an instance's overview
local PIN_SIZE = 36
local LINE = 16 -- a header line, and the step from a header to its body
local LOG_BUTTON_DROP = 5 -- the quest log button sits this far below the header line's top
local DESCRIPTION_GAP = 8 -- the space above a description, and twice it below
local TALLY_MARKER = 18 -- a tally line's marker
local TALLY_TEXT_X = 26 -- a tally line's text, from the section's left; its marker centered in the room before it
-- A lead's portrait: the size a boss's page shows it (EncounterDetail), and the room it takes before the title
local PORTRAIT_SIZE, PORTRAIT_RING, PORTRAIT_ROOM = 40, 55, 56

local function header(detail, text, x, y, width)
    local fs = detail:Text("GameFontNormal", GOLD[1], GOLD[2], GOLD[3], false, width)
    fs:SetPoint("TOPLEFT", detail.child, "TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

local function body(detail, text, x, y, width)
    local fs = detail:Text("GameFontHighlightSmall", BODY[1], BODY[2], BODY[3], true, width)
    fs:SetPoint("TOPLEFT", detail.child, "TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

--- Text in the instance overview's lore style (larger than the quest body; the window theme's ink).
local function lore(detail, text, x, y, width)
    local fs = detail:Text("GameFontNormal", LORE[1], LORE[2], LORE[3], true, width)
    ns.UI.WindowBackground:ColorBodyText(fs, LORE[1], LORE[2], LORE[3])
    fs:SetSpacing(LORE_SPACING)
    fs:SetPoint("TOPLEFT", detail.child, "TOPLEFT", x, y)
    fs:SetText(text)
    return fs
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local QuestSections = {}

--- A page's lead, before its sections: `lead.title` (where it comes from: a quest's title, a boss) and `lead.meta`
--- under it; with `lead.portrait` (an encounter view), the boss's portrait and dragon left of them; with `lead.link`
--- (`{ onClick, tooltip, hint }`), the portrait and title are one button that lights on hover. Returns the next y.
function QuestSections:Lead(detail, lead, x, y)
    local top, textX, medallion = y, x, nil
    local Medallion = ns.UI.Blocks.Medallion
    if lead.portrait then
        medallion = detail:Medallion(PORTRAIT_SIZE, PORTRAIT_RING)
        medallion:SetPoint("TOPLEFT", detail.child, "TOPLEFT", x + (PORTRAIT_RING - PORTRAIT_SIZE) / 2, y - 6)
        Medallion:SetEncounterPortrait(medallion, lead.portrait, lead.portrait.icon)
        Medallion:SyncRing(medallion)
        Medallion:SetClassification(medallion, lead.portrait)
        textX = x + PORTRAIT_ROOM
        y = y - 8
    end
    local width = detail.textWidth - (textX - x)
    local title = detail:Text("GameFontNormalLarge", GOLD[1], GOLD[2], GOLD[3], true, width)
    title:SetPoint("TOPLEFT", detail.child, "TOPLEFT", textX, y)
    title:SetText(lead.title)
    y = y - title:GetStringHeight() - 3
    if lead.meta then
        local meta = detail:Text("GameFontNormalSmall", META[1], META[2], META[3], false, width)
        meta:SetPoint("TOPLEFT", detail.child, "TOPLEFT", textX, y)
        meta:SetText(lead.meta)
        y = y - meta:GetStringHeight()
    end
    if lead.portrait then
        y = min(y, top - PORTRAIT_RING)
    end
    if lead.link then
        self:LeadLink(detail, lead.link, title, medallion, x, (textX - x) + title:GetStringWidth() + 8, top, y)
    end
    return y - 14
end

--- The lead's link: a button `width` wide over the portrait and title, from `top` to `bottom`; hovering lights the
--- portrait and the title and shows the tooltip.
function QuestSections:LeadLink(detail, link, title, medallion, x, width, top, bottom)
    local Medallion = ns.UI.Blocks.Medallion
    local button = detail:LinkButton()
    button:SetPoint("TOPLEFT", detail.child, "TOPLEFT", x, top)
    button:SetPoint("BOTTOMLEFT", detail.child, "TOPLEFT", x, bottom)
    button:SetWidth(min(detail.textWidth, width))
    button:SetScript("OnClick", function()
        ns.GameApi:PlaySound("SELECT")
        link.onClick()
    end)
    button:SetScript("OnEnter", function(b)
        Styles:TextColor(title, "HEADER_TITLE_HOVER")
        if medallion then
            Medallion:SetHighlighted(medallion, true)
        end
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        Styles:TooltipLine(GameTooltip, link.tooltip, "GOLD")
        Styles:TooltipLine(GameTooltip, link.hint, "TOOLTIP_HINT")
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function()
        title:SetTextColor(GOLD[1], GOLD[2], GOLD[3])
        if medallion then
            Medallion:SetHighlighted(medallion, false)
        end
        GameTooltip:Hide()
    end)
end

--- The objectives header and text. `width` nil uses the writer's text width. A section with `logQuestID` (a
--- quest in the player's log) puts the quest log button at their right, two lines tall, the text narrowed for it.
function QuestSections:Objectives(detail, section, x, y, width)
    local top = y
    if section.logQuestID then
        local LogButton = ns.UI.Blocks.QuestLogButton
        local button = detail:LogButton()
        local full = width or detail.textWidth
        button:SetPoint("TOPLEFT", detail.child, "TOPLEFT", x + full - LogButton.WIDTH, y - LOG_BUTTON_DROP)
        LogButton:Configure(button, section.logQuestID, section.logText)
        width = full - LogButton.WIDTH - 8
    end
    header(detail, section.header, x, y, width)
    y = y - LINE
    local fs = body(detail, section.body, x, y, width)
    y = y - (fs:GetStringHeight() or 14)
    if section.logQuestID then
        y = min(y, top - LOG_BUTTON_DROP - ns.UI.Blocks.QuestLogButton.HEIGHT)
    end
    return y - 24
end

--- One Quest Source or Turn-In row: the map pin at `pinX`, then the header and text at `textX`, `fieldWidth`
--- wide. A section without a point greys the pin out with its reason. `pinText` is the page's pin wording.
--- `gapAfter` is the space under the row.
function QuestSections:GiverRow(detail, section, pinText, pinX, textX, y, fieldWidth, gapAfter)
    local pin = detail:Pin()
    pin:SetPoint("TOPLEFT", detail.child, "TOPLEFT", pinX, y)
    local map = section.point
    local hasCoords = map ~= nil and map.mapID ~= nil and map.x ~= nil and map.y ~= nil
    ns.UI.Blocks.MapPinButton:Configure(pin, hasCoords and map or nil, section.label, section.reason, pinText)
    header(detail, section.header, textX, y - 2, fieldWidth)
    local fs = body(detail, section.body, textX, y - 2 - LINE, fieldWidth)
    local bodyHeight = max(14, fs:GetStringHeight() or 14)
    return y - max(PIN_SIZE, 2 + LINE + bodyHeight) - gapAfter
end

--- A paragraph of lore-style text with no header (a collection's description), set a little below the line above.
function QuestSections:Description(detail, section, x, y, width)
    y = y - DESCRIPTION_GAP
    local fs = lore(detail, section.body, x, y, width)
    return y - (fs:GetStringHeight() or 14) - 2 * DESCRIPTION_GAP
end

--- A header over one lore-style line per `section.lines` entry (`{ text, marker, done }`), every line's text at one
--- indent with its marker centered on it in the column before: `marker` an atlas, `done` the quests' done check.
function QuestSections:Tally(detail, section, x, y, width)
    header(detail, section.header, x, y, width)
    y = y - LINE - 6
    for _, line in ipairs(section.lines) do
        local fs = lore(detail, line.text, x + TALLY_TEXT_X, y, (width or detail.textWidth) - TALLY_TEXT_X)
        local height = fs:GetStringHeight() or 14
        local lineHeight = select(2, fs:GetFont()) or 12
        if line.marker or line.done then
            local marker = detail:Marker()
            if line.done then
                ns.UI.Blocks.QuestMarker:Apply(marker, "done", "list")
            else
                marker:SetAtlas(line.marker)
            end
            marker:SetSize(TALLY_MARKER, TALLY_MARKER)
            marker:SetPoint("CENTER", fs, "TOPLEFT", -TALLY_TEXT_X / 2 + 2, -lineHeight / 2)
        end
        y = y - max(TALLY_MARKER, height) - LORE_SPACING
    end
    return y - 16
end

--- A header and its lines: the requirements, what a quest unlocks, or a plain list (a `list` section).
function QuestSections:Requirements(detail, section, x, y, width)
    header(detail, section.header, x, y, width)
    y = y - LINE
    local fs = body(detail, section.body, x, y, width)
    return y - (fs:GetStringHeight() or 14) - 4
end

--- A divider, the rewards header, the experience line and the reward grid.
--- `rightInset` is the divider's distance from the right edge; `width` the header width (nil: the writer's);
--- `gridWidth` the reward grid's width.
function QuestSections:Rewards(detail, section, x, y, rightInset, width, gridWidth)
    y = y - 8
    local divider = detail:Divider()
    divider:SetPoint("TOPLEFT", detail.child, "TOPLEFT", x, y)
    divider:SetPoint("TOPRIGHT", detail.child, "TOPRIGHT", -rightInset, y)
    y = y - 4 - 12
    header(detail, section.header, x, y, width)
    y = y - LINE
    if section.xpText then
        local fs = detail:Text("GameFontHighlightSmall", XP[1], XP[2], XP[3], false, width)
        fs:SetPoint("TOPLEFT", detail.child, "TOPLEFT", x, y)
        fs:SetText(section.xpText)
        y = y - LINE
    end
    if section.items then
        y = ns.UI.Blocks.RewardGrid:Layout(detail, detail.child, section.items, x, y, gridWidth, section.caption,
            section.loading)
    end
    if section.spells then
        y = ns.UI.Blocks.RewardGrid:Layout(detail, detail.child, section.spells, x, y, gridWidth,
            section.spellCaption, section.loading)
    end
    return y
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks.QuestSections = QuestSections
