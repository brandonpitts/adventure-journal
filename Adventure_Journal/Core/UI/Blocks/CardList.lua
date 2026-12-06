-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/CardList.lua
-- A scrolling list of picture cards (StoneCard), one per entry, in one of
-- several layouts (columns and card size). A card shows its entry's art, name
-- and a line under it, and in a layout that sizes one, an icon in a medallion
-- left of them; hovering shows a tooltip the caller fills. Cards can be
-- grouped in list groups, each under its header (ListGroupHeader).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local pairs = pairs
local floor = math.floor
local ceil = math.ceil
local max = math.max
local abs = math.abs
local setmetatable = setmetatable
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Blocks = ns.UI.Blocks
local Styles = ns.UI.Styles
local HEADER_HEIGHT = Blocks.ListGroupHeader.HEIGHT
local GROUP_GAP = 10   -- extra space above every header but the first
local MEDALLION_X = 12 -- a card's medallion: its ring's distance from the card's left edge
local MEDALLION_GAP = 10 -- from the ring to the name

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CardList = {}
CardList.__index = CardList

--- A card list filling `parent`. `options`:
--- - `geometry`: `{ GAP_X, GAP_Y, START_X, START_Y, SCROLL_TOP_Y, SCROLL_BOTTOM_Y, SCROLL_LEFT_X, SCROLL_RIGHT_X }`
--- - `layouts`: layout key -> `{ columns, width, height, centered, noFade, icon }` (`icon`: `{ size, ring }`, the
---   medallion's size on a card; none: no icon)
--- - `onSelect(entry)`, `onTooltip(entry)` (GameTooltip owned and shown by the list)
--- - `onRightClick(entry)` (optional): a right-click on a card; the list redraws itself through its owner
--- - `isMarked(entry)` (optional): true shows the favorite star in the card's top-right corner
--- - `nameFor(entry)` (optional): the card's name; default `entry.name`
--- - `isDisabled(entry)` (optional): true greys the card out and it can't be clicked (StoneCard:SetDisabled)
--- - `iconFor(entry)` (optional): the icon in the card's medallion, in the layouts with an `icon` size;
---   `eliteFor(entry)` (optional): true puts the elite dragon around it
--- - `pictureFor(entry)` (optional): an atlas picture for the card (`{ atlas, mode }`, AtlasArt) instead of the
---   entry's loading screen; nil, or an atlas the client lacks, falls back to the loading screen (or missing art)
function CardList:Create(parent, options)
    local list = setmetatable({ options = options, pools = {} }, CardList)
    local g = options.geometry
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetAllPoints(parent)
    list.frame = frame

    local scroll = ns.UI.ScrollFrame:Create(frame)
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", g.SCROLL_LEFT_X, g.SCROLL_TOP_Y)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", g.SCROLL_RIGHT_X, g.SCROLL_BOTTOM_Y)
    list.scroll = scroll
    local child = CreateFrame("Frame", nil, scroll)
    child:SetSize(742, 400)
    scroll:SetScrollChild(child)
    list.child = child
    return list
end

--- A card of `layoutKey`'s size (pooled per layout).
function CardList:Card(index, layoutKey)
    local pool = self.pools[layoutKey] or {}
    self.pools[layoutKey] = pool
    local card = pool[index]
    if card then
        card:Show()
        return card
    end
    local layout = self.options.layouts[layoutKey]
    -- Centered: the name and the line in the middle; otherwise the name in gold on the left, the line under it
    card = Blocks.StoneCard:Create(self.child, layout.width, layout.height,
        { picture = true, noFade = layout.noFade, centered = layout.centered })
    if not layout.centered then
        card.subText:SetPoint("RIGHT", card, "RIGHT", -16, 0)
        card.subText:SetWordWrap(false)
    end
    if layout.icon and self.options.iconFor then
        self:AddMedallion(card, layout.icon)
    end
    local function showTooltip(c)
        if c.entry then
            GameTooltip:SetOwner(c, "ANCHOR_RIGHT")
            self.options.onTooltip(c.entry)
            GameTooltip:Show()
        end
    end
    local onRightClick = self.options.onRightClick
    if onRightClick then
        card:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    end
    card:SetScript("OnClick", function(c, button)
        ns.GameApi:PlaySound("SELECT")
        if not c.entry then
            return
        end
        if button == "RightButton" then
            onRightClick(c.entry)
            -- The redraw can move another entry under the mouse; show that one's tooltip
            if c:IsVisible() and c:IsMouseOver() then
                showTooltip(c)
            end
        else
            self.options.onSelect(c.entry)
        end
    end)
    -- Hooked, not set: the card's own hover and press visuals are hooks too
    card:HookScript("OnEnter", showTooltip)
    card:HookScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    if self.options.isMarked then
        Blocks.StoneCard:AddFavoriteStar(card)
    end
    pool[index] = card
    return card
end

--- Puts a medallion (`icon`: `{ size, ring }`) at `card`'s left, its ring clear of the frame's edge, and starts
--- the name right of it; hovering the card lights it.
function CardList:AddMedallion(card, icon)
    local overhang = (icon.ring - icon.size) / 2
    local medallion = Blocks.Medallion:Create(card, icon.size, icon.ring)
    medallion:SetPoint("LEFT", card, "LEFT", MEDALLION_X + overhang, 0)
    card.medallion = medallion
    card.nameText:ClearAllPoints()
    card.nameText:SetPoint("BOTTOMLEFT", medallion, "RIGHT", overhang + MEDALLION_GAP, 1)
    card.nameText:SetPoint("RIGHT", card, "RIGHT", -16, 0)
    card:HookScript("OnEnter", function(c)
        Blocks.Medallion:SetHighlighted(medallion, c:IsEnabled())
    end)
    card:HookScript("OnLeave", function()
        Blocks.Medallion:SetHighlighted(medallion, false)
    end)
end

--- A list group header (pooled).
function CardList:Header(index)
    self.headers = self.headers or {}
    local header = self.headers[index]
    if header then
        header:Show()
        return header
    end
    header = Blocks.ListGroupHeader:Create(self.child)
    self.headers[index] = header
    return header
end

--- Draws `listGroups` (`{ { title, entries } }`, `title` nil for none) in `layoutKey`, each under its header, the
--- cards of each starting a new row. `lineFor(entry, layout)` gives each card's second line; `showMissingArt`
--- false leaves a card without art plain black (no question mark); `cropFor(entry)` gives a card's crop center
--- (StoneCard:CropPicture), nil for the standard crop.
function CardList:Render(listGroups, layoutKey, lineFor, showMissingArt, cropFor)
    local g = self.options.geometry
    local layout = self.options.layouts[layoutKey]
    for _, pool in pairs(self.pools) do
        for _, card in ipairs(pool) do
            card:Hide()
        end
    end
    for _, header in ipairs(self.headers or {}) do
        header:Hide()
    end
    local cols, index, headers, y = layout.columns, 0, 0, g.START_Y
    local width = cols * layout.width + (cols - 1) * g.GAP_X
    for n, listGroup in ipairs(listGroups) do
        if listGroup.title and #listGroup.entries > 0 then
            headers = headers + 1
            local header = self:Header(headers)
            header:ClearAllPoints()
            header:SetPoint("TOPLEFT", self.child, "TOPLEFT", g.START_X, y - (n > 1 and GROUP_GAP or 0))
            header:SetWidth(width)
            header.title:SetText(listGroup.title)
            y = y - HEADER_HEIGHT - (n > 1 and GROUP_GAP or 0) - g.GAP_Y
        end
        for i, entry in ipairs(listGroup.entries) do
            index = index + 1
            local card = self:Card(index, layoutKey)
            card.entry = entry
            local col = (i - 1) % cols
            local row = floor((i - 1) / cols)
            card:ClearAllPoints()
            card:SetPoint("TOPLEFT", self.child, "TOPLEFT", g.START_X + col * (layout.width + g.GAP_X),
                y - row * (layout.height + g.GAP_Y))
            local name = (self.options.nameFor and self.options.nameFor(entry)) or entry.name or ""
            card.nameText:SetText(card.upperName and name:upper() or name)
            card.subText:SetText(lineFor(entry, layout))
            local picture = self.options.pictureFor and self.options.pictureFor(entry)
            if not (picture and self:ShowAtlasPicture(card, picture)) then
                Blocks.StoneCard:SetInstancePicture(card, entry, showMissingArt ~= false, cropFor and cropFor(entry))
            end
            if card.medallion then
                Blocks.Medallion:SyncRing(card.medallion)
                Blocks.Medallion:SetIcon(card.medallion, self.options.iconFor(entry))
                local elite = self.options.eliteFor and self.options.eliteFor(entry)
                Blocks.Medallion:SetDragon(card.medallion, elite and "elite" or nil)
            end
            if card.favoriteStar then
                Blocks.StoneCard:ShowFavoriteStar(card, self.options.isMarked(entry) == true)
            end
            local disabled = self.options.isDisabled and self.options.isDisabled(entry) == true
            Blocks.StoneCard:SetDisabled(card, disabled)
            if card.medallion then
                card.medallion.icon:SetDesaturated(disabled)
            end
        end
        y = y - ceil(#listGroup.entries / cols) * (layout.height + g.GAP_Y)
    end
    local height = max(abs(g.START_Y) + layout.height + g.GAP_Y, abs(y)) + 12
    self.child:SetHeight(max(1, height))
    ns.UI.ScrollFrame:UpdateBar(self.scroll, height)
end

--- Shows `picture` (AtlasArt) in `card`'s window at its own brightness (CARD_ATLAS_ART), or with `picture.tint`
--- (a Styles color name) drawn in grey, then colored (over its own colors with `picture.keepColors`). False when the
--- client lacks the atlas.
function CardList:ShowAtlasPicture(card, picture)
    card.window:SetDesaturated(false)
    local w, h = Blocks.StoneCard:WindowSize(card)
    if not Blocks.AtlasArt:Apply(card.window, picture, w, h) then
        return false
    end
    if card.window.missingIcon then
        card.window.missingIcon:Hide()
    end
    card.window:Show()
    card.window:SetDesaturated(picture.tint ~= nil and not picture.keepColors)
    Styles:Tint(card.window, picture.tint or "CARD_ATLAS_ART")
    return true
end

function CardList:Show()
    self.frame:Show()
end

function CardList:Hide()
    self.frame:Hide()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks.CardList = CardList
