-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/ListGroupHeader.lua
-- A list group's header: its title centered between the two halves of the
-- Settings panel's line (Styles.LIST_HEADER), each half fading out toward
-- the header's ends.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local CreateFrame = CreateFrame

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local HEIGHT = 26 -- the title with the line on either side

--- The Settings panel's line across `bar`, fading out evenly at both ends: the atlas fades at its left end only,
--- so the line is that faded half, then the same half mirrored.
local function fadingLine(bar)
    local info, file = ns.GameApi:GetAtlasInfo(Styles.ASSETS.SECTION_LINE_ATLAS)
    if not info then
        return
    end
    local l, r, t, b = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
    local mid = (l + r) / 2
    for i = 1, 2 do
        local piece = bar:CreateTexture(nil, "ARTWORK")
        piece:SetTexture(file)
        piece:SetHeight(info.height or 1)
        if i == 1 then
            piece:SetTexCoord(l, mid, t, b)
            piece:SetPoint("LEFT", bar, "LEFT", 0, 0)
            piece:SetPoint("RIGHT", bar, "CENTER", 0, 0)
        else
            piece:SetTexCoord(mid, l, t, b)
            piece:SetPoint("LEFT", bar, "CENTER", 0, 0)
            piece:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
        end
    end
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
