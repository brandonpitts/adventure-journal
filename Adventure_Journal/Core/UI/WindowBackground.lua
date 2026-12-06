-- ============================================================================
-- Adventure Journal - Core/UI/WindowBackground.lua
-- The journal window's theme, chosen in Settings: the Collections window's
-- stone (default), the spellbook's parchment page, or Forever (the Legacy
-- window's dark background, with pages using the game's own Forever widgets,
-- such as Reputation-style headers). The stone's corner filigree and edge
-- shading stay on every choice. Pictures cover the window at one scale and are
-- cropped, never stretched.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
-- picture: AtlasArt's, covering the window at one scale and kept to its top; its region the part of the atlas to
-- show, in atlas pixels (the paper without the book's cover), the whole atlas when absent. Forever uses the Legacy
-- window's Progress Track page background; forever = true: pages use the game's Forever widgets.
local OPTIONS = {
    { key = "stone", label = "Stone (Default)" },
    { key = "parchment", label = "Parchment", picture = { atlas = "spellbook-Page-Condensed-C60",
      region = { left = 17, right = 796, top = 65, bottom = 675 }, align = "top" }, ink = true },
    { key = "forever", label = "Forever",
      picture = { atlas = "Legacy-Rewards-Tracker-Background", align = "top" }, forever = true },
}
local DEFAULT_KEY = "stone"
-- Body text on a light background (ink = true): near-black, with no shadow
local INK = Styles.COLORS.PARCHMENT_INK

local function optionFor(key)
    for _, option in ipairs(OPTIONS) do
        if option.key == key then
            return option
        end
    end
    return OPTIONS[1]
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local WindowBackground = {
    inset = nil,
    picture = nil,
    lineColorers = {},    -- the dividing lines' coloring functions (ColorLine)
    linesUseInk = nil,    -- whether the lines were last colored for a light background
}

--- Whether the Forever theme is chosen, so pages use the game's Forever widgets.
--- @return boolean
function WindowBackground:IsForever()
    return optionFor(ns.Settings:Get("window", "background")).forever == true
end

--- Whether the chosen background is light, so body text is drawn in ink.
--- @return boolean
function WindowBackground:UsesInk()
    return optionFor(ns.Settings:Get("window", "background")).ink == true
end

--- Colors body text for the background: ink with no shadow on a light background, otherwise r, g, b with
--- the usual 1, -1 shadow. Headers and gold titles keep their own colors.
--- @param fontString FontString
function WindowBackground:ColorBodyText(fontString, r, g, b)
    if self:UsesInk() then
        fontString:SetTextColor(INK[1], INK[2], INK[3])
        fontString:SetShadowOffset(0, 0)
    else
        fontString:SetTextColor(r, g, b)
        fontString:SetShadowOffset(1, -1)
    end
end

--- Colors a dividing line for the background, now and whenever the theme changes.
--- @param colorLine function called with whether the background is light
function WindowBackground:ColorLine(colorLine)
    self.lineColorers[#self.lineColorers + 1] = colorLine
    colorLine(self:UsesInk())
end

--- Recolors every dividing line when the theme turns from dark to light or back.
function WindowBackground:RecolorLines()
    local usesInk = self:UsesInk()
    if usesInk == self.linesUseInk then
        return
    end
    self.linesUseInk = usesInk
    for _, colorLine in ipairs(self.lineColorers) do
        colorLine(usesInk)
    end
end

--- Saves and shows background `key` (the Settings listeners tell the pages).
--- @param key string
function WindowBackground:Select(key)
    ns.Settings:Set("window", "background", key)
    self:Apply()
end

--- The choices, in Settings order: { key, label }.
function WindowBackground:GetOptions()
    return OPTIONS
end

function WindowBackground:GetDefaultKey()
    return DEFAULT_KEY
end

--- The saved background's key; the first choice when the saved one no longer exists.
function WindowBackground:GetSelectedKey()
    return optionFor(ns.Settings:Get("window", "background")).key
end

--- Attaches to the window's inset (which already carries the Collections stone) and shows the saved choice.
--- @param inset Frame
function WindowBackground:Init(inset)
    self.inset = inset
    local picture = inset:CreateTexture(nil, "BACKGROUND", nil, -1)
    picture:SetAllPoints(inset)
    picture:Hide()
    self.picture = picture
    inset:HookScript("OnSizeChanged", function()
        self:Apply()
    end)
    self:Apply()
end

--- Shows the saved background and, if turned on, the corner filigree (every piece of the stone template but
--- its tile: the four corners and the dark edge shading). A picture the client lacks falls back to the stone.
function WindowBackground:Apply()
    if not self.inset then
        return
    end
    local option = optionFor(ns.Settings:Get("window", "background"))
    local stoneFrame = self.inset.CollectionsBg
    local showPicture = option.picture ~= nil
        and ns.UI.Blocks.AtlasArt:Apply(self.picture, option.picture, self.inset:GetWidth(), self.inset:GetHeight())
    self.picture:SetShown(showPicture)
    stoneFrame.BackgroundTile:SetShown(not showPicture)
    -- The filigree is every piece of the template except its stone tile (the corners and edge shading)
    local showFiligree = ns.Settings:Get("window", "showFiligree") == true
    for _, region in ipairs({ stoneFrame:GetRegions() }) do
        if region ~= stoneFrame.BackgroundTile then
            region:SetShown(showFiligree)
        end
    end
    for _, child in ipairs({ stoneFrame:GetChildren() }) do
        child:SetShown(showFiligree)
    end
    self:RecolorLines()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI = ns.UI or {}
ns.UI.WindowBackground = WindowBackground
