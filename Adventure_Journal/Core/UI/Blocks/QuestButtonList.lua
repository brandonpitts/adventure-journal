-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/QuestButtonList.lua
-- A quest list on a book's left page (a dungeon's or raid's Quests side
-- tab), drawn from QuestPages's rows: one pale slab button per quest with its
-- status marker (the questline marker for a questline), name, and level in
-- its difficulty color. A section can open with a divider (the other
-- faction's quests). With icons (the Collectibles tab), a row's icon sits in
-- a medallion in place of the marker, reaching past the slab's left edge like
-- a boss portrait, hovering it shows a tooltip, Ctrl- or Shift-clicking it
-- hands its `itemLink` to the game, an owned row's icon carries the quests'
-- green check, and the row's marker (how it's obtained) sits at its right
-- edge, any level tag left of it; hovering the marker explains it.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local max = math.max
local setmetatable = setmetatable
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip
local IsModifiedClick = IsModifiedClick

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local Blocks = ns.UI.Blocks
local BUTTON_GAP = 26
local HEADER_HEIGHT = 26 -- a section header: its title over a divider
local NAME = Styles.COLORS.GOLD
local NAME_SELECTED = Styles.COLORS.QUEST_NAME_SELECTED

local function shadowed(fs)
    fs:SetShadowColor(Styles:Color("TEXT_SHADOW"))
    fs:SetShadowOffset(1, -1)
    return fs
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local QuestButtonList = {}
QuestButtonList.__index = QuestButtonList

--- A quest list drawn into `child` (the left page's scroll child; `scroll` its scroll frame). Buttons are
--- `width` x `height`. `onSelect(quest, row)` runs on a click. `icons` (optional): `{ size, ring, onEnter(row, owner),
--- slab }` shows each row's `icon` in a medallion of that size, `onEnter` filling and showing the tooltip on hover;
--- `slab` is the rows' SlabButton variant (default "quest"), `slabArt` its art in place of the variant's own.
function QuestButtonList:Create(scroll, child, width, height, onSelect, icons)
    local list = setmetatable({ scroll = scroll, child = child, width = width, height = height,
        onSelect = onSelect, icons = icons, buttons = {}, dividers = {}, dividerCount = 0 }, QuestButtonList)
    return list
end

--- The row icon's medallion on `btn`: past the slab's left edge, clicks passing to the button.
function QuestButtonList:AddIcon(btn)
    local icons = self.icons
    local medallion = Blocks.Medallion:Create(btn, icons.size, icons.ring)
    medallion:SetPoint("LEFT", btn, "LEFT", -10, 0)
    medallion:SetFrameLevel(btn:GetFrameLevel() + 5)
    medallion:EnableMouse(true)
    medallion:SetScript("OnEnter", function(m)
        Blocks.Medallion:SetHighlighted(m, true)
        if btn.row then
            icons.onEnter(btn.row, m)
        end
    end)
    medallion:SetScript("OnLeave", function(m)
        Blocks.Medallion:SetHighlighted(m, false)
        GameTooltip:Hide()
    end)
    -- A modified left-click goes to the game (Ctrl: the dressing room; Shift: link it in chat); a plain one selects
    medallion:SetScript("OnMouseUp", function(_, mouseButton)
        if mouseButton ~= "LeftButton" then
            return
        end
        if IsModifiedClick() and btn.row and btn.row.itemLink then
            ns.GameApi:HandleItemClick(btn.row.itemLink)
        else
            btn:Click()
        end
    end)
    btn.medallion = medallion
    local sourceFrame = CreateFrame("Frame", nil, btn)
    sourceFrame:SetSize(22, 22)
    sourceFrame:SetPoint("RIGHT", btn, "RIGHT", -10, 0)
    sourceFrame:SetFrameLevel(btn:GetFrameLevel() + 5)
    sourceFrame:EnableMouse(true)
    sourceFrame:SetScript("OnEnter", function(f)
        local tip = btn.row and btn.row.markerTip
        if tip then
            Blocks.DetailHeader:ShowMarkerTip(f, tip)
        end
    end)
    sourceFrame:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    sourceFrame:SetScript("OnMouseUp", function(_, mouseButton)
        if mouseButton == "LeftButton" then
            btn:Click()
        end
    end)
    local source = sourceFrame:CreateTexture(nil, "OVERLAY")
    source:SetAllPoints(sourceFrame)
    btn.source, btn.sourceFrame = source, sourceFrame
    btn.levelText:ClearAllPoints()
    btn.levelText:SetPoint("RIGHT", sourceFrame, "LEFT", -6, 0)
    -- The collected check: the quest list's done marker, on the icon's lower right, above the ring
    local badge = CreateFrame("Frame", nil, medallion)
    badge:SetAllPoints(medallion)
    badge:SetFrameLevel(medallion:GetFrameLevel() + 8)
    local check = badge:CreateTexture(nil, "OVERLAY")
    check:SetPoint("CENTER", medallion, "BOTTOMRIGHT", -6, 6)
    Blocks.QuestMarker:Apply(check, "done", "list")
    btn.check = check
end

function QuestButtonList:CreateButton()
    local btn = CreateFrame("Button", nil, self.child)
    btn:SetSize(self.width, self.height)
    local icons = self.icons or {}
    Blocks.SlabButton:Style(btn, icons.slab or "quest", icons.slabArt)

    local marker = btn:CreateTexture(nil, "OVERLAY")
    marker:SetSize(24, 24)
    marker:SetPoint("CENTER", btn, "LEFT", 22, 0)
    marker:SetAtlas(Styles.ASSETS.QUEST_AVAILABLE_ATLAS)
    btn.marker = marker

    local levelText = shadowed(btn:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    levelText:SetPoint("RIGHT", btn, "RIGHT", -12, 0)
    levelText:SetJustifyH("RIGHT")
    btn.levelText = levelText

    local nameText = shadowed(btn:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
    nameText:SetTextColor(NAME[1], NAME[2], NAME[3])
    nameText:SetPoint("LEFT", btn, "LEFT", self.icons and 52 or 40, 0)
    nameText:SetPoint("RIGHT", levelText, "LEFT", -6, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetJustifyV("MIDDLE")
    nameText:SetWordWrap(true)
    nameText:SetHeight(btn:GetHeight() - 6)
    btn.nameText = nameText

    if self.icons then
        marker:Hide()
        self:AddIcon(btn)
    end

    btn:RegisterForClicks("LeftButtonUp")
    btn:SetScript("OnClick", function(b)
        ns.GameApi:PlaySound("SELECT")
        self.onSelect(b.quest, b.row)
    end)
    return btn
end

--- Fills one button from `row` (QuestPages:Rows).
function QuestButtonList:SetButton(btn, row)
    btn.quest, btn.row = row.quest, row
    btn.nameText:SetText(row.name)
    -- A row without a level tag (the Collectibles tab's) leaves the name the room
    btn.levelText:SetText(row.levelText or "")
    if row.levelText then
        btn.levelText:SetTextColor(ns.LevelColors:ForText(row.level))
    end
    if btn.medallion then
        Blocks.Medallion:SetIcon(btn.medallion, row.icon)
        Blocks.Medallion:SyncRing(btn.medallion)
        btn.check:SetShown(row.isOwned == true)
        if row.marker then
            btn.source:SetAtlas(row.marker)
        end
        btn.sourceFrame:SetShown(row.marker ~= nil)
    else
        Blocks.QuestMarker:Apply(btn.marker, Blocks.QuestMarker:Status(row.isCompleted, row.isActive), "list",
            row.isQuestline)
    end

    Blocks.SlabButton:SetSelected(btn, row.isSelected)
    local c = row.isSelected and NAME_SELECTED or NAME
    btn.nameText:SetTextColor(c[1], c[2], c[3])
end

--- A section header (pooled): its title over a divider.
function QuestButtonList:Header(index)
    self.headers = self.headers or {}
    local header = self.headers[index]
    if not header then
        header = CreateFrame("Frame", nil, self.child)
        header:SetHeight(HEADER_HEIGHT)
        local title = shadowed(header:CreateFontString(nil, "OVERLAY", "GameFontNormal"))
        title:SetPoint("TOPLEFT", header, "TOPLEFT", 6, 0)
        title:SetJustifyH("LEFT")
        header.title = title
        local divider = Blocks.Divider:CreateHorizontal(header, 4)
        divider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 4, 0)
        divider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -8, 0)
        self.headers[index] = header
    end
    header:Show()
    return header
end

--- The next divider between sections (pooled).
function QuestButtonList:SectionDivider()
    self.dividerCount = self.dividerCount + 1
    local divider = self.dividers[self.dividerCount]
    if not divider then
        divider = Blocks.Divider:CreateHorizontal(self.child, 4)
        self.dividers[self.dividerCount] = divider
    end
    return divider
end

--- Draws `sections` (QuestPages:Rows: `{ { header, dividerBefore, rows } }`) in order. A section with a header
--- opens with it; one with `dividerBefore`, or following a headed section, opens with a divider when buttons are
--- drawn above it. Empty sections are skipped. Sizes the scroll child.
function QuestButtonList:Render(sections)
    self:Hide()
    local y, index, headers, afterHeader = -16, 0, 0, false
    local function add(row)
        index = index + 1
        local btn = self.buttons[index]
        if not btn then
            btn = self:CreateButton()
            self.buttons[index] = btn
        end
        btn:ClearAllPoints()
        btn:SetPoint("TOPLEFT", self.child, "TOPLEFT", 18, y)
        btn:SetSize(self.width, self.height)
        self:SetButton(btn, row)
        btn:Show()
        y = y - (self.height + BUTTON_GAP)
    end
    for _, section in ipairs(sections) do
        if #section.rows > 0 then
            if section.header then
                headers = headers + 1
                local header = self:Header(headers)
                header:ClearAllPoints()
                local headerTop = y + 6
                header:SetPoint("TOPLEFT", self.child, "TOPLEFT", 10, headerTop)
                header:SetPoint("RIGHT", self.child, "RIGHT", -14, 0)
                header.title:SetText(section.header)
                y = headerTop - HEADER_HEIGHT - 12
            elseif (section.dividerBefore or afterHeader) and index > 0 then
                local divider = self:SectionDivider()
                local dividerY = y + 13
                divider:ClearAllPoints()
                divider:SetPoint("TOPLEFT", self.child, "TOPLEFT", 10, dividerY)
                divider:SetPoint("TOPRIGHT", self.child, "TOPRIGHT", -14, dividerY)
                divider:Show()
                y = dividerY - 20
            end
            afterHeader = section.header ~= nil
            for _, row in ipairs(section.rows) do
                add(row)
            end
        end
    end
    local height = -y + 16
    self.child:SetHeight(max(1, height))
    ns.UI.ScrollFrame:UpdateBar(self.scroll, height)
end

--- Hides every button, header and divider.
function QuestButtonList:Hide()
    for _, btn in ipairs(self.buttons) do
        btn:Hide()
    end
    for _, divider in ipairs(self.dividers) do
        divider:Hide()
    end
    self.dividerCount = 0
    for _, header in ipairs(self.headers or {}) do
        header:Hide()
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks.QuestButtonList = QuestButtonList
