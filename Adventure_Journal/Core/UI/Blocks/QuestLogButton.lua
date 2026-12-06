-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/QuestLogButton.lua
-- The arrow at the right of a quest's Objectives: opens the world map and quest log to
-- that one quest, as clicking its title in the objective tracker does. Shown
-- only for a quest in the player's quest log. Hover and press follow the map
-- pin (MapPinButton).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip
local SetCursor = SetCursor
local ResetCursor = ResetCursor

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
-- The game's travel-directions arrow (Wowpedia: Iconsmall-obj265), 26x34, drawn two text lines tall
local ATLAS = "poi-traveldirections-arrow"
local WIDTH, HEIGHT = 24, 31

local function setOffset(btn, x, y)
    btn.icon:SetPoint("CENTER", btn, "CENTER", x, y)
    btn.hl:SetPoint("CENTER", btn, "CENTER", x, y)
end

local function onEnter(btn)
    SetCursor(Styles.ASSETS.POINTER_CURSOR)
    Styles:Tint(btn.icon, "ICON_HOVER")
    GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
    Styles:TooltipLine(GameTooltip, btn.text.title, "GOLD")
    Styles:TooltipLine(GameTooltip, btn.text.hint, "TOOLTIP_HINT", true)
    GameTooltip:Show()
end

local function onLeave(btn)
    ResetCursor()
    Styles:Tint(btn.icon, "WHITE")
    GameTooltip:Hide()
end

local function onClick(btn)
    ns.GameApi:PlaySound("CLICK")
    ns.GameApi:OpenQuestInLog(btn.questID)
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local QuestLogButton = {}

QuestLogButton.WIDTH, QuestLogButton.HEIGHT = WIDTH, HEIGHT

--- A quest log button on `parent`, drawn above the parent's other contents.
--- @return Button
function QuestLogButton:Create(parent)
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(WIDTH, HEIGHT)
    btn:SetFrameLevel(parent:GetFrameLevel() + 25)
    btn:SetHitRectInsets(-4, -4, -4, -4)

    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(WIDTH, HEIGHT)
    icon:SetAtlas(ATLAS)
    btn.icon = icon
    local hl = btn:CreateTexture(nil, "HIGHLIGHT")
    hl:SetSize(WIDTH, HEIGHT)
    hl:SetAtlas(ATLAS)
    hl:SetBlendMode("ADD")
    Styles:Tint(hl, "ICON_HIGHLIGHT")
    btn.hl = hl
    setOffset(btn, 0, 0)

    btn:RegisterForClicks("LeftButtonUp")
    btn:SetScript("OnMouseDown", function(b) setOffset(b, 1, -1) end)
    btn:SetScript("OnMouseUp", function(b) setOffset(b, 0, 0) end)
    btn:SetScript("OnEnter", onEnter)
    btn:SetScript("OnLeave", onLeave)
    btn:SetScript("OnClick", onClick)
    return btn
end

--- Points the button at `questID`. `text` is the tooltip's wording: `{ title, hint }`.
function QuestLogButton:Configure(btn, questID, text)
    btn.questID, btn.text = questID, text
    Styles:Tint(btn.icon, "WHITE")
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks = ns.UI.Blocks or {}
ns.UI.Blocks.QuestLogButton = QuestLogButton
