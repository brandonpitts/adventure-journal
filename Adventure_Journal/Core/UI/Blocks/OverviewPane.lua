-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/OverviewPane.lua
-- An instance's overview: its loading-screen art in a dialog-border frame
-- with its name across the top, a divider, its description, and a Show on
-- Map button that opens the world map at its entrance.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local format = string.format
local setmetatable = setmetatable
local CreateFrame = CreateFrame
local CreateColor = CreateColor
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Blocks = ns.UI.Blocks
local Styles = ns.UI.Styles
local LORE = Styles.COLORS.LORE

local function createMapButton(pane, anchor)
    local btn = CreateFrame("Button", nil, pane, "UIPanelButtonTemplate")
    btn:SetSize(200, 32)
    btn:SetPoint("TOP", anchor, "BOTTOM", 0, -18)
    btn:RegisterForClicks("LeftButtonUp")
    local icon = btn:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetAtlas(Styles.ASSETS.ENTRANCE_ATLAS)
    icon:SetPoint("LEFT", btn, "LEFT", 36, 0)
    local label = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    Styles:TextColor(label, "LABEL_GOLD")
    label:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    btn.label = label
    btn:SetScript("OnEnter", function(b)
        if not b.entrance then
            return
        end
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        Styles:TooltipLine(GameTooltip, b.text.title, "GOLD")
        if b.entrance.name then
            Styles:TooltipLine(GameTooltip, format(b.text.named, b.entrance.name), "WHITE", true)
        else
            Styles:TooltipLine(GameTooltip, b.text.unnamed, "WHITE", true)
        end
        GameTooltip:Show()
    end)
    btn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    btn:SetScript("OnClick", function(b)
        ns.GameApi:PlaySound("SELECT")
        if b.entrance then
            ns.GameApi:OpenWorldMap(b.entrance.uiMapID)
        end
    end)
    return btn
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local OverviewPane = {}
OverviewPane.__index = OverviewPane

--- An overview pane filling `page` (less its margins), with an art frame of `artWidth` x `artHeight`.
function OverviewPane:Create(page, artWidth, artHeight)
    local pane = CreateFrame("Frame", nil, page)
    pane:SetPoint("TOPLEFT", page, "TOPLEFT", 6, -8)
    pane:SetPoint("BOTTOMRIGHT", page, "BOTTOMRIGHT", -12, 6)
    local overview = setmetatable({ frame = pane }, OverviewPane)

    local artBox = CreateFrame("Frame", nil, pane)
    artBox:SetSize(artWidth, artHeight)
    artBox:SetPoint("TOPLEFT", pane, "TOPLEFT", 4, -22)

    local backing = artBox:CreateTexture(nil, "BACKGROUND")
    backing:SetAllPoints(artBox)
    backing:SetTexture(Styles.ASSETS.WHITE_8X8)
    Styles:Tint(backing, "ART_BACKING")

    local art = artBox:CreateTexture(nil, "ARTWORK", nil, 0)
    art:SetPoint("TOPLEFT", artBox, "TOPLEFT", 2, -2)
    art:SetPoint("BOTTOMRIGHT", artBox, "BOTTOMRIGHT", -2, 2)
    overview.art = art

    -- Darkens the art's top so the name reads
    local shade = artBox:CreateTexture(nil, "ARTWORK", nil, 2)
    shade:SetPoint("TOPLEFT", artBox, "TOPLEFT", 2, -2)
    shade:SetPoint("TOPRIGHT", artBox, "TOPRIGHT", -2, -2)
    shade:SetHeight(48)
    shade:SetTexture(Styles.ASSETS.WHITE_8X8)
    shade:SetGradient("VERTICAL", CreateColor(Styles:Color("ART_SHADE_BOTTOM")),
        CreateColor(Styles:Color("ART_SHADE_TOP")))

    local banner = artBox:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    banner:SetPoint("TOP", artBox, "TOP", 0, -14)
    Styles:TextColor(banner, "ART_BANNER")
    overview.banner = banner

    local border = CreateFrame("Frame", nil, artBox, "BackdropTemplate")
    border:SetPoint("TOPLEFT", artBox, "TOPLEFT", -8, 8)
    border:SetPoint("BOTTOMRIGHT", artBox, "BOTTOMRIGHT", 8, -8)
    border:SetFrameLevel(artBox:GetFrameLevel() + 5)
    border:SetBackdrop({ edgeFile = Styles.ASSETS.ART_BORDER, edgeSize = 24 })
    border:SetBackdropBorderColor(Styles:Color("WHITE"))

    local divider = Blocks.Divider:CreateHorizontal(pane, 4)
    divider:SetPoint("TOPLEFT", artBox, "BOTTOMLEFT", 0, -14)
    divider:SetPoint("TOPRIGHT", artBox, "BOTTOMRIGHT", 0, -14)

    local lore = pane:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    lore:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 4, -12)
    lore:SetWidth(artWidth - 8)
    lore:SetJustifyH("LEFT")
    lore:SetJustifyV("TOP")
    lore:SetSpacing(4)
    lore:SetTextColor(LORE[1], LORE[2], LORE[3])
    overview.lore = lore

    overview.mapButton = createMapButton(pane, lore)
    return overview
end

--- Shows `instance` with `lore` under its art (nil leaves it blank). `entrance` (InstanceAccess:GetEntrance) shows
--- the Show on Map button; nil hides it. `mapText`: the button's words, `{ button, title (the tooltip's first line),
--- named (a format taking the entrance's name), unnamed }`.
function OverviewPane:Show(instance, entrance, lore, mapText)
    self.banner:SetText((instance.fullName or ""):upper())
    Blocks.InstanceArt:Apply(self.art, instance)
    self.lore:SetText(lore or "")
    self.mapButton.text = mapText
    self.mapButton.label:SetText(mapText.button)
    ns.UI.WindowBackground:ColorBodyText(self.lore, LORE[1], LORE[2], LORE[3])
    self.mapButton.entrance = entrance
    self.mapButton:SetShown(entrance ~= nil)
    self.frame:Show()
end

function OverviewPane:Hide()
    self.frame:Hide()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks.OverviewPane = OverviewPane
