-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/DetailHeader.lua
-- A right page's header: a title and a meta line on the left, and up to three
-- icons on the right (from the right: the faction crest, the class crest, a
-- marker such as the Collectibles source marker, which explains itself on
-- hover), with the divider under it.
-- It lines up with the left page's header through the shared header sizes
-- (Styles.SIZES). Used by the quest page (QuestDetail).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local setmetatable = setmetatable
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Blocks = ns.UI.Blocks
local Styles = ns.UI.Styles
local CREST = Styles.ASSETS.CREST
-- The class crest is a medallion whose ring matches the faction crest's height; the ring reaches past the icon
local CLASS_ICON_SIZE, CLASS_RING_SIZE = 28, 38
local RING_OVERHANG = (CLASS_RING_SIZE - CLASS_ICON_SIZE) / 2
-- Trims the class art's own rim so only our ring frames it
local CLASS_ART_TRIM = 0.06
local MARKER_SIZE = 30

local function shadowed(fs)
    fs:SetShadowColor(Styles:Color("TEXT_SHADOW"))
    fs:SetShadowOffset(1, -1)
    return fs
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local DetailHeader = {}
DetailHeader.__index = DetailHeader

--- A header at the top of `container` (the right page). `header.divider` is the line under it, for the body to
--- hang from.
function DetailHeader:Create(container)
    local header = setmetatable({ container = container }, DetailHeader)
    local sizes = Styles.SIZES
    local drop = sizes.RIGHT_PAGE_DROP
    header.titleY = sizes.HEADER_MEDALLION_Y - sizes.HEADER_TITLE_DROP + drop
    header.centerY = sizes.HEADER_MEDALLION_Y - sizes.HEADER_MEDALLION / 2 + drop

    local divider = Blocks.Divider:CreateHorizontal(container, 4)
    divider:SetPoint("TOPLEFT", container, "TOPLEFT", 6, sizes.HEADER_DIVIDER_Y + drop)
    divider:SetPoint("TOPRIGHT", container, "TOPRIGHT", -12, sizes.HEADER_DIVIDER_Y + drop)
    header.divider = divider

    local crest = container:CreateTexture(nil, "OVERLAY", nil, 6)
    crest:SetSize(38, 38)
    crest:SetPoint("RIGHT", container, "TOPRIGHT", -12, header.centerY)
    crest:Hide()
    header.crest = crest

    local classCrest = Blocks.Medallion:Create(container, CLASS_ICON_SIZE, CLASS_RING_SIZE)
    classCrest:Hide()
    header.classCrest = classCrest

    -- The marker explains itself on hover (`markerTip`)
    local marker = CreateFrame("Frame", nil, container)
    marker:SetSize(MARKER_SIZE, MARKER_SIZE)
    marker:EnableMouse(true)
    marker:SetScript("OnEnter", function(f)
        if header.markerTip then
            DetailHeader:ShowMarkerTip(f, header.markerTip)
        end
    end)
    marker:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    marker.tex = marker:CreateTexture(nil, "OVERLAY")
    marker.tex:SetAllPoints(marker)
    marker:Hide()
    header.marker = marker

    local title = shadowed(container:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge"))
    title:SetJustifyH("LEFT")
    title:SetWordWrap(true)
    title:SetSpacing(2)
    Styles:TextColor(title, "GOLD")
    header.title = title

    local meta = shadowed(container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall"))
    meta:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    meta:SetJustifyH("LEFT")
    meta:SetWordWrap(false)
    Styles:TextColor(meta, "HEADER_META")
    header.meta = meta
    header:Anchor()
    return header
end

--- The icons from the right: the faction crest, the class crest, the marker; each sits left of the ones that
--- show. Title and meta run to the leftmost icon that shows, else to the page's edge.
function DetailHeader:Anchor()
    local right, point, gap = self.container, "TOPRIGHT", 12
    local function place(icon, overhang)
        icon:ClearAllPoints()
        if right == self.container then
            icon:SetPoint("RIGHT", self.container, "TOPRIGHT", -gap - overhang, self.centerY)
        else
            icon:SetPoint("RIGHT", right, "LEFT", -gap - overhang, 0)
        end
        if icon:IsShown() then
            right, point, gap = icon, "LEFT", 4 + overhang
        end
    end
    place(self.crest, 0)
    place(self.classCrest, RING_OVERHANG)
    place(self.marker, 0)
    local x = (right == self.container and -12) or -6 - (right == self.classCrest and RING_OVERHANG or 0)
    local edge = right == self.container and "RIGHT" or point
    self.title:ClearAllPoints()
    self.title:SetPoint("TOPLEFT", self.container, "TOPLEFT", 6, self.titleY)
    self.title:SetPoint("RIGHT", right, edge, x, 0)
    self.meta:SetPoint("RIGHT", right, edge, x, 0)
end

--- Fills the header from `header`: `{ title, meta, faction, classOnly, marker, markerTip }` (the faction and the
--- class pick the crests; `marker` is an atlas; `markerTip` its tooltip, `{ title, body }`).
function DetailHeader:Set(header)
    self.title:SetText(header.title)
    local crest = CREST[header.faction]
    if crest then
        self.crest:SetTexture(crest)
        self.crest:SetTexCoord(0, 1, 0, 1)
        self.crest:SetSize(38, 38)
    end
    self.crest:SetShown(crest ~= nil)
    local shown = header.classOnly ~= nil and Blocks.AtlasArt:Crop(self.classCrest.icon,
        "classicon-" .. header.classOnly:lower(), CLASS_ART_TRIM) ~= nil
    if shown then
        Blocks.Medallion:SyncRing(self.classCrest)
    end
    self.classCrest:SetShown(shown)
    if header.marker then
        self.marker.tex:SetAtlas(header.marker)
    end
    self.markerTip = header.markerTip
    self.marker:SetShown(header.marker ~= nil)
    self:Anchor()
    self.meta:SetText(header.meta)
end

--- Shows a marker's tooltip on `owner`: `tip.title` in gold, `tip.body` under it.
function DetailHeader:ShowMarkerTip(owner, tip)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    Styles:TooltipLine(GameTooltip, tip.title, "GOLD")
    if tip.body then
        Styles:TooltipLine(GameTooltip, tip.body, "WHITE", true)
    end
    GameTooltip:Show()
end

--- Empties the header.
function DetailHeader:Clear()
    self.title:SetText("")
    self.meta:SetText("")
    self.crest:Hide()
    self.classCrest:Hide()
    self.marker:Hide()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks = ns.UI.Blocks or {}
ns.UI.Blocks.DetailHeader = DetailHeader
