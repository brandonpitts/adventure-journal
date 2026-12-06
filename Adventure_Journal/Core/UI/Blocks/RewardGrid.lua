-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/RewardGrid.lua
-- A quest's reward items in two columns under a caption the caller gives
-- (e.g. "You will receive:"), drawn as the game's quest window draws them
-- (LargeItemButtonTemplate: the icon beside the quest item name plate). Each
-- shows its full icon, its name in its quality color and, under the name,
-- its type; one the client hasn't loaded yet shows the
-- caller's loading text. Hover and modified clicks act as on loot rows.
-- Reward spells (what a quest teaches) use the same button: the spell's icon
-- and name, its tooltip on hover, Shift-click to link it.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local floor = math.floor
local ceil = math.ceil
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local GameApi = ns.GameApi
local COLUMN_GAP = 8
local ROW_HEIGHT = 41 -- the template's height
local ROW_GAP = 4
local NAME_WIDTH = 100 -- inside the name plate

local function showTooltip(row)
    if row.spellID then
        GameApi:ShowSpellTooltip(row, row.spellID)
    elseif row.itemID then
        GameApi:ShowItemTooltip(row, row.itemID, row.itemLink)
    end
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local RewardGrid = {}

--- One reward button on `parent`.
--- @return Button
function RewardGrid:CreateButton(parent)
    local row = CreateFrame("Button", nil, parent, "LargeItemButtonTemplate")
    row.Count:SetText("")

    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(row.Icon)
    hl:SetTexture(Styles.ASSETS.REWARD_HIGHLIGHT)
    hl:SetBlendMode("ADD")

    local nameText = row.Name
    nameText:ClearAllPoints()
    nameText:SetPoint("LEFT", row.NameFrame, "LEFT", 15, 6)
    nameText:SetSize(NAME_WIDTH, 22)
    nameText:SetFontObject("GameFontHighlightSmall")
    nameText:SetJustifyV("MIDDLE")
    nameText:SetMaxLines(2)
    row.nameText = nameText

    local subText = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    subText:SetPoint("TOPLEFT", nameText, "BOTTOMLEFT", 0, -1)
    subText:SetWidth(NAME_WIDTH)
    subText:SetJustifyH("LEFT")
    subText:SetWordWrap(false)
    subText:SetMaxLines(1)
    row.subText = subText

    row.UpdateTooltip = showTooltip
    row:SetScript("OnEnter", showTooltip)
    row:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    row:SetScript("OnClick", function(r)
        if r.spellID then
            GameApi:HandleSpellClick(r.spellID)
        else
            GameApi:HandleItemClick(r.itemLink)
        end
    end)
    return row
end

--- Fills a reward button with an item reward (`{ itemID, name, link, texture, quality, typeOrSlotLabel, isLoaded }`);
--- `loadingText` shows while the client loads it.
function RewardGrid:SetButton(row, reward, loadingText)
    row.itemID, row.spellID = reward.itemID, nil
    row.itemLink = reward.isLoaded and reward.link or nil
    row.Icon:SetTexture(reward.texture or Styles.ASSETS.MISSING_ICON)
    row.nameText:SetText(reward.name)
    if reward.isLoaded then
        local r, g, b = GameApi:GetQualityColor(reward.quality or 1)
        row.nameText:SetTextColor(r, g, b)
        row.subText:SetText(reward.typeOrSlotLabel or "")
    else
        Styles:TextColor(row.nameText, "REWARD_LOADING")
        row.subText:SetText(loadingText)
    end
end

--- Fills a reward button with a spell reward (`{ spellID, name, icon, isLoaded }`: white name, no type line);
--- `loadingText` shows until the client has its name.
function RewardGrid:SetSpellButton(row, reward, loadingText)
    row.itemID, row.itemLink, row.spellID = nil, nil, reward.spellID
    row.Icon:SetTexture(reward.icon or Styles.ASSETS.MISSING_ICON)
    row.nameText:SetText(reward.name)
    Styles:TextColor(row.nameText, "WHITE")
    row.subText:SetText(reward.isLoaded and "" or loadingText)
end

--- Lays out `rewards` (item or spell rewards, see SetButton and SetSpellButton) as a two-column grid at x, y on
--- `parent`, `width` wide, under `captionText`. `writer` provides `Text(font, r, g, b, wrap, width)` and
--- `Reward()` (pooled widgets). Returns the y below.
function RewardGrid:Layout(writer, parent, rewards, x, y, width, captionText, loadingText)
    if not rewards or #rewards == 0 then
        return y
    end
    local r, g, b = Styles:RGB("CAPTION")
    local caption = writer:Text("GameFontDisableSmall", r, g, b, false, width)
    caption:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    caption:SetText(captionText)
    local top = y - 16
    local itemWidth = floor((width - COLUMN_GAP) / 2)
    for i, reward in ipairs(rewards) do
        local column = (i - 1) % 2
        local rowIndex = floor((i - 1) / 2)
        local row = writer:Reward()
        row:SetSize(itemWidth, ROW_HEIGHT)
        row:SetPoint("TOPLEFT", parent, "TOPLEFT", x + column * (itemWidth + COLUMN_GAP),
            top - rowIndex * (ROW_HEIGHT + ROW_GAP))
        if reward.spellID then
            self:SetSpellButton(row, reward, loadingText)
        else
            self:SetButton(row, reward, loadingText)
        end
    end
    return top - ceil(#rewards / 2) * (ROW_HEIGHT + ROW_GAP) - 8
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks.RewardGrid = RewardGrid
