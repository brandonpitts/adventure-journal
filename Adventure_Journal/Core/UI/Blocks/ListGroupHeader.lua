-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/ListGroupHeader.lua
-- A list group's header: its title centered between the two halves of a line
-- (Styles.LIST_HEADER), each half fading out at both its ends.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local CreateFrame = CreateFrame
local CreateColor = CreateColor
local PixelUtil = PixelUtil

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local HEIGHT = 26 -- the title with the line on either side

--- A line across `bar`: two fading end pieces and a solid middle. Its thickness is a whole number of screen pixels and
--- the game's pixel snapping is off (it rounds the line's two edges separately, changing its thickness as the list
--- scrolls), so the line is equally thick wherever it lands on the screen.
local function fadingLine(bar)
    local style = Styles.LIST_HEADER
    local first = bar:CreateTexture(nil, "ARTWORK")
    local last = bar:CreateTexture(nil, "ARTWORK")
    local middle = bar:CreateTexture(nil, "ARTWORK")
    for _, piece in ipairs({ first, last, middle }) do
        piece:SetTexture(Styles.ASSETS.WHITE_8X8)
        piece:SetSnapToPixelGrid(false)
        piece:SetTexelSnappingBias(0)
        PixelUtil.SetHeight(piece, style.lineThickness, style.lineThickness)
    end
    first:SetWidth(style.lineFade)
    first:SetPoint("LEFT", bar, "LEFT", 0, 0)
    last:SetWidth(style.lineFade)
    last:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
    middle:SetPoint("LEFT", first, "RIGHT", 0, 0)
    middle:SetPoint("RIGHT", last, "LEFT", 0, 0)
    ns.UI.WindowBackground:ColorLine(function(onLight)
        local r, g, b, a = Styles:Color(onLight and "DIVIDER_ON_LIGHT" or "LIST_HEADER_LINE")
        local clear, solid = CreateColor(r, g, b, 0), CreateColor(r, g, b, a)
        first:SetGradient("HORIZONTAL", clear, solid)
        last:SetGradient("HORIZONTAL", solid, clear)
        middle:SetVertexColor(r, g, b, a)
    end)
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local ListGroupHeader = {
    HEIGHT = HEIGHT,
}

--- A header on `parent`, `HEIGHT` tall; the caller sets its width and `header.title`'s text.
function ListGroupHeader:Create(parent)
    local header = CreateFrame("Frame", nil, parent)
    header:SetHeight(HEIGHT)
    local style = Styles.LIST_HEADER
    local title = header:CreateFontString(nil, "OVERLAY", style.font)
    local path, size = title:GetFont()
    title:SetFont(path, style.size or size, style.flags)
    title:SetPoint("CENTER", header, "CENTER", 0, 0)
    title:SetShadowColor(Styles:Color("TEXT_SHADOW"))
    title:SetShadowOffset(1, -1)
    header.title = title
    for _, side in ipairs({ "left", "right" }) do
        local bar = CreateFrame("Frame", nil, header)
        bar:SetHeight(HEIGHT)
        if side == "left" then
            bar:SetPoint("LEFT", header, "LEFT", 0, 0)
            bar:SetPoint("RIGHT", title, "LEFT", -style.gap, 0)
        else
            bar:SetPoint("LEFT", title, "RIGHT", style.gap, 0)
            bar:SetPoint("RIGHT", header, "RIGHT", 0, 0)
        end
        fadingLine(bar)
    end
    return header
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks.ListGroupHeader = ListGroupHeader
