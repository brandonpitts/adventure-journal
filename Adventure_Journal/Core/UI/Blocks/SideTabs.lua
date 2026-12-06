-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/SideTabs.lua
-- Large side tabs down the outside of the Journal window's right edge
-- (Forever's LargeSideTabButtonTemplate). Tabs that would run past the
-- window's bottom scroll: arrows above and below them (and the mouse wheel)
-- move the list a tab at a time. The checked tab is the open one; a disabled
-- tab's icon is greyed out and its clicks are ignored; hidden tabs leave no
-- gap.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local math = math
local setmetatable = setmetatable
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local TAB_GAP = 2
local DISABLED_ALPHA = 0.45
local TOP_Y = -70 -- the first tab, down from the window's top
local BOTTOM_MARGIN = 0 -- kept clear above the window's bottom
local ARROW_SIZE = 18
local ARROW_GAP = 6 -- between an arrow and the tab beside it
local ICON_TRIM = 0.03125 -- the template's own crop of a tab icon, on each side

-- Shows atlas `atlas` in a tab's icon (its own part of the atlas file, cropped as the template crops icons), or
-- the missing-icon question mark. The template resets the icon's crop as its state changes, so this runs after.
local function applyAtlasIcon(icon, atlas)
    if not ns.UI.Blocks.AtlasArt:Crop(icon, atlas, ICON_TRIM) then
        icon:SetTexture(ns.UI.Styles.ASSETS.MISSING_ICON)
    end
end

-- An arrow button (the minimal scroll bar's art) that moves the list by `step`
local function createArrow(tabs, direction, step)
    local arrow = CreateFrame("Button", nil, tabs.holder)
    arrow:SetSize(ARROW_SIZE, ARROW_SIZE)
    local art = "minimal-scrollbar-arrow-" .. direction
    arrow:SetNormalAtlas(art)
    arrow:SetHighlightAtlas(art .. "-over")
    arrow:SetPushedAtlas(art .. "-down")
    arrow:SetScript("OnClick", function()
        tabs:Scroll(step)
    end)
    arrow:Hide()
    return arrow
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SideTabs = {}
SideTabs.__index = SideTabs

--- Side tabs on `parent`, hung off `window`'s right edge. `defs`: `{ key, title, setIcon(texture) | atlas }` in
--- order (`atlas`: an icon cut from an atlas file). `onClick(key)` runs when an enabled tab is clicked;
--- `onTooltip(tab)` fills the tooltip (GameTooltip owned).
function SideTabs:Create(parent, window, defs, onClick, onTooltip)
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(48, 170)
    holder:SetPoint("TOPLEFT", window, "TOPRIGHT", 0, TOP_Y)
    holder:SetFrameStrata("HIGH")
    holder:SetFrameLevel(window:GetFrameLevel() + 15)
    local tabs = setmetatable({ holder = holder, window = window, list = {}, byKey = {}, offset = 0 }, SideTabs)
    tabs.upArrow = createArrow(tabs, "top", -1)
    tabs.downArrow = createArrow(tabs, "bottom", 1)
    holder:EnableMouseWheel(true)
    holder:SetScript("OnMouseWheel", function(_, delta)
        tabs:Scroll(delta > 0 and -1 or 1)
    end)

    for _, def in ipairs(defs) do
        local tab = CreateFrame("Frame", nil, holder, "LargeSideTabButtonTemplate")
        tab:EnableMouse(true)
        tab.tabKey = def.key
        tab.tooltipText = def.title
        tab.icon = tab.Icon
        tab.atlas = def.atlas
        if def.setIcon then
            def.setIcon(tab.Icon)
        end
        tab:SetFillToInterior(true)
        if tab.atlas then
            applyAtlasIcon(tab.icon, tab.atlas)
        end
        tab:SetCustomOnMouseUpHandler(function(_, button, upInside)
            if button == "LeftButton" and upInside and tab.isEnabled then
                onClick(tab.tabKey)
            end
        end)
        -- Runs after the template's own OnEnter and replaces its tooltip
        tab:HookScript("OnEnter", function(t)
            GameTooltip:SetOwner(t, "ANCHOR_RIGHT")
            onTooltip(t)
            GameTooltip:Show()
        end)
        tab:HookScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        tab:SetChecked(false)
        tabs.list[#tabs.list + 1] = tab
        tabs.byKey[def.key] = tab
    end
    return tabs
end

--- The tab with `key`.
function SideTabs:Get(key)
    return self.byKey[key]
end

--- Moves the scrolling tabs by `step` tabs (negative: up), kept in range.
function SideTabs:Scroll(step)
    self.offset = self.offset + step
    self:Layout()
end

--- Applies `states[key] = { shown, active, enabled }` and stacks the shown tabs 2px apart.
function SideTabs:Update(states)
    for _, tab in ipairs(self.list) do
        local state = states[tab.tabKey]
        tab:SetShown(state.shown)
        tab.isActive = state.active
        tab.isEnabled = state.enabled
        tab:SetChecked(state.active)
        if tab.atlas then
            applyAtlasIcon(tab.icon, tab.atlas)
        end
        tab.icon:SetDesaturated(not state.enabled)
        tab.icon:SetAlpha(state.enabled and 1 or DISABLED_ALPHA)
        tab.wanted = state.shown
    end
    self:Layout()
end

--- Places as many of the shown tabs as fit above the window's bottom (arrows above and below them when not all
--- fit).
function SideTabs:Layout()
    local edge = "TOPLEFT"
    local shown = {}
    for _, tab in ipairs(self.list) do
        tab:ClearAllPoints()
        tab:Hide()
        if tab.wanted then
            shown[#shown + 1] = tab
        end
    end
    local y, space = 0, self.window:GetHeight() + TOP_Y - BOTTOM_MARGIN
    local tabHeight = shown[1] and shown[1]:GetHeight() or 0
    local step = tabHeight + TAB_GAP
    local fitsAll = -y + #shown * step <= space
    local visible = #shown
    if not fitsAll and step > 0 then
        visible = math.max(1, math.floor((space + y - 2 * (ARROW_SIZE + ARROW_GAP)) / step))
        visible = math.min(visible, #shown)
        fitsAll = visible == #shown
    end
    self.offset = math.max(0, math.min(self.offset, #shown - visible))
    self.upArrow:SetShown(not fitsAll)
    self.downArrow:SetShown(not fitsAll)
    if not fitsAll then
        self.upArrow:ClearAllPoints()
        self.upArrow:SetPoint("TOP", self.holder, "TOP", 0, y)
        self.upArrow:SetEnabled(self.offset > 0)
        self.upArrow:GetNormalTexture():SetDesaturated(self.offset == 0)
        y = y - ARROW_SIZE - ARROW_GAP
    end
    for i = self.offset + 1, self.offset + visible do
        local tab = shown[i]
        tab:SetPoint(edge, self.holder, edge, 0, y)
        tab:Show()
        y = y - step
    end
    if not fitsAll then
        self.downArrow:ClearAllPoints()
        self.downArrow:SetPoint("TOP", self.holder, "TOP", 0, y + TAB_GAP - ARROW_GAP)
        self.downArrow:SetEnabled(self.offset + visible < #shown)
        self.downArrow:GetNormalTexture():SetDesaturated(self.offset + visible >= #shown)
        y = y + TAB_GAP - ARROW_GAP - ARROW_SIZE
    end
    self.holder:SetHeight(math.max(1, -y))
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks.SideTabs = SideTabs
