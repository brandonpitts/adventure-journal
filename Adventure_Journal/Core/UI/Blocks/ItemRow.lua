-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/ItemRow.lua
-- One loot row, styled as the game's quest reward items: the item's full
-- icon, as tall as the row, beside the quest item name plate stretched
-- across the row. Inside the plate: its name in its quality color with where
-- it drops (when given) at the right of the same line; under them a type
-- line on the left (slot, recipe kind, ...) and on the right (armor or weapon
-- type, red when the player can't use it). Hover shows the item tooltip;
-- Shift-click links it, Ctrl-click previews it.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local _G = _G
local ipairs = ipairs
local format = string.format
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local GameApi = ns.GameApi
local SUBTEXT = Styles.COLORS.CAPTION
local UNUSABLE = Styles.COLORS.UNUSABLE
-- Slots any class wears: no armor or weapon type shown
local UNIVERSAL_SLOTS = {
    INVTYPE_NECK = true, INVTYPE_FINGER = true, INVTYPE_TRINKET = true, INVTYPE_CLOAK = true,
    INVTYPE_HOLDABLE = true, INVTYPE_BODY = true, INVTYPE_TABARD = true,
}
-- Client subtype words that say nothing about the item
local VAGUE = { Miscellaneous = true, Junk = true }

-- Also the row's UpdateTooltip, which the tooltip calls while hovered, so Shift-compare follows Shift mid-hover
local function showTooltip(row)
    if row.itemID then
        GameApi:ShowItemTooltip(row, row.itemID, row.itemLink)
    end
end

-- The quest item name plate (the game's reward button art) cut in three: its ends kept, its middle stretched
local PLATE = Styles.ASSETS.ITEM_PLATE
local PLATE_LEFT, PLATE_RIGHT = 0.25, 0.65 -- where the stretched middle starts and ends (tex coord x)
local PLATE_LEFT_PX, PLATE_RIGHT_PX = 32, 45
local PLATE_SCALE = 1.6 -- the plate texture's height to the row's (its art fills the middle of the texture)
local ROW_HEIGHT = 40
local TEXT_X = 10 -- the text's start, right of the icon
local TEXT_INSET_Y = 7 -- the text lines' gap to the plate's top and bottom
local TEXT_INSET_RIGHT = 14 -- clear of the plate's rounded right end
-- The hover highlight fills the name plate's box: right of the icon, inside the plate's frame
local HIGHLIGHT_INSET = { left = 3, right = 10, top = 2, bottom = 2 }

local function platePiece(row, left, right)
    local tex = row:CreateTexture(nil, "BACKGROUND")
    tex:SetTexture(PLATE)
    tex:SetTexCoord(left, right, 0, 1)
    return tex
end

--- The left and right type lines for an item in `category`; `words` names what the client's types don't
--- (`{ offHand, recipe, quest, collectible, other }`).
local function typeLines(item, category, words)
    if category == "EQUIPMENT" then
        local slot = (item.equipLoc and _G[item.equipLoc]) or item.itemType or ""
        if item.equipLoc == "INVTYPE_HOLDABLE" then
            slot = words.offHand
        end
        local subType = item.typeLabel or ""
        if UNIVERSAL_SLOTS[item.equipLoc] or VAGUE[subType] then
            return slot, ""
        end
        return slot, subType, not item.isUsable
    elseif category == "RECIPE" then
        return item.itemSubType or words.recipe, ""
    elseif category == "QUEST" then
        local sub = item.itemSubType or words.quest
        if VAGUE[sub] or item.isArmor or sub == "" then
            sub = words.quest
        end
        return sub, ""
    elseif category == "COLLECTIBLE" then
        local label = (item.equipLoc == "INVTYPE_TABARD" and _G.INVTYPE_TABARD) or item.itemSubType or words.collectible
        return VAGUE[label] and words.collectible or label, ""
    end
    local label = item.itemSubType or item.itemType or words.other
    return VAGUE[label] and words.other or label, ""
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local ItemRow = {}

--- A loot row on `parent`; anchor its left and right edges.
--- @return Button
function ItemRow:Create(parent)
    local white = Styles.ASSETS.WHITE_8X8
    local row = CreateFrame("Button", nil, parent)
    row:SetHeight(ROW_HEIGHT)

    row.plate = { platePiece(row, 0, PLATE_LEFT), platePiece(row, PLATE_LEFT, PLATE_RIGHT),
        platePiece(row, PLATE_RIGHT, 1) }

    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetPoint("TOPLEFT", row, "TOPLEFT", ROW_HEIGHT + HIGHLIGHT_INSET.left, -HIGHLIGHT_INSET.top)
    hl:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -HIGHLIGHT_INSET.right, HIGHLIGHT_INSET.bottom)
    hl:SetTexture(white)
    Styles:Tint(hl, "ROW_HIGHLIGHT")

    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(ROW_HEIGHT, ROW_HEIGHT)
    icon:SetPoint("LEFT", row, "LEFT", 0, 0)
    row.icon = icon

    local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    row.nameText = nameText

    local subLeft = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    subLeft:SetHeight(12)
    subLeft:SetJustifyH("LEFT")
    subLeft:SetWordWrap(false)
    subLeft:SetMaxLines(1)
    subLeft:SetTextColor(SUBTEXT[1], SUBTEXT[2], SUBTEXT[3])
    row.subLeftText = subLeft

    local subRight = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    subRight:SetHeight(12)
    subRight:SetJustifyH("RIGHT")
    subRight:SetWordWrap(false)
    subRight:SetMaxLines(1)
    row.subRightText = subRight

    local source = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    source:SetJustifyH("RIGHT")
    source:SetWordWrap(false)
    Styles:TextColor(source, "LOOT_SOURCE")
    source:Hide()
    row.sourceText = source

    row.UpdateTooltip = showTooltip
    row:SetScript("OnEnter", showTooltip)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function(r)
        GameApi:HandleItemClick(r.itemLink)
    end)
    return row
end

--- Stretches the name plate from just inside the icon to the row's right edge, its ends unstretched.
function ItemRow:PlacePlate(row)
    local left, middle, right = row.plate[1], row.plate[2], row.plate[3]
    local height = row:GetHeight() * PLATE_SCALE
    for _, piece in ipairs(row.plate) do
        piece:ClearAllPoints()
        piece:SetHeight(height)
    end
    left:SetWidth(PLATE_LEFT_PX)
    left:SetPoint("LEFT", row.icon, "RIGHT", -10, 0)
    right:SetWidth(PLATE_RIGHT_PX)
    right:SetPoint("RIGHT", row, "RIGHT", 0, 0)
    middle:SetPoint("TOPLEFT", left, "TOPRIGHT")
    middle:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
end

--- Fills a row with `item` (an ItemAccess view) of loot `category`, and `source` (where it drops) at the right of
--- the name's line when given. `words`: the type line's words (typeLines).
function ItemRow:Set(row, item, category, source, words)
    row.itemID = item.id
    row.itemLink = item.link or ("item:" .. item.id)
    row.icon:SetTexture(item.texture or Styles.ASSETS.MISSING_ICON)
    local r, g, b = GameApi:GetQualityColor(item.quality or 1)
    self:PlacePlate(row)

    local hasSource = source ~= nil and source ~= ""
    row.nameText:ClearAllPoints()
    row.subLeftText:ClearAllPoints()
    row.subRightText:ClearAllPoints()
    row.sourceText:ClearAllPoints()
    row.nameText:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", TEXT_X, -TEXT_INSET_Y)
    row.subLeftText:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", TEXT_X, TEXT_INSET_Y)
    row.subRightText:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -TEXT_INSET_RIGHT, TEXT_INSET_Y)
    if hasSource then
        row.sourceText:SetPoint("TOPRIGHT", row, "TOPRIGHT", -TEXT_INSET_RIGHT, -TEXT_INSET_Y)
        row.sourceText:SetText(source)
        row.sourceText:Show()
        row.nameText:SetPoint("RIGHT", row.sourceText, "LEFT", -8, 0)
    else
        row.sourceText:Hide()
        row.nameText:SetPoint("RIGHT", row, "RIGHT", -TEXT_INSET_RIGHT, 0)
    end

    row.nameText:SetText(item.name or format(words.unnamed, item.id))
    row.nameText:SetTextColor(r, g, b)

    local left, right, unusable = typeLines(item, category, words)
    row.subLeftText:SetText(left)
    row.subRightText:SetText(right)
    local c = unusable and UNUSABLE or SUBTEXT
    row.subRightText:SetTextColor(c[1], c[2], c[3])
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks = ns.UI.Blocks or {}
ns.UI.Blocks.ItemRow = ItemRow
