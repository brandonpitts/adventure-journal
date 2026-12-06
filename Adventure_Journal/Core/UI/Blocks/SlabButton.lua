-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/SlabButton.lua
-- The slab behind list buttons: drop shadow, dark rim, parchment fill and 1px
-- bevel edges, with a hover light and a selected state. Four variants: the
-- encounter list's warm parchment, the quest list's pale parchment, the
-- questline banner (pale, no selection glow), and the item rows' renown plate
-- (the game's art cropped to the button, over a dark backing).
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
local ASSETS = Styles.ASSETS
local COLORS = Styles.COLORS
local RIM = COLORS.SLAB_RIM
local RIM_SELECTED = COLORS.SLAB_RIM_SELECTED

-- fill: art and tint (`fillArt`: AtlasArt's `{ atlas, trim }` cropped to the button instead, over a dark backing);
-- fillSelected: tint when selected; rimSelects: the rim turns gold when selected;
-- glow: selection glow color (none for banners); rightShadow: the right bevel edge
local VARIANTS = {
    encounter = {
        fill = ASSETS.PARCHMENT, fillColor = COLORS.SLAB_ENCOUNTER_FILL, fillSelected = COLORS.SLAB_ENCOUNTER_SELECTED,
        rightShadow = COLORS.SLAB_ENCOUNTER_RIGHT, glow = COLORS.SLAB_ENCOUNTER_GLOW, pushText = true,
    },
    quest = {
        fill = ASSETS.PALE_PARCHMENT, fillColor = COLORS.SLAB_PALE_FILL, fillUnselected = COLORS.SLAB_PALE_UNSELECTED,
        fillSelected = COLORS.SLAB_PALE_SELECTED, rimSelects = true,
        rightShadow = COLORS.SLAB_PALE_RIGHT, glow = COLORS.SLAB_QUEST_GLOW,
    },
    item = {
        fillArt = ASSETS.RENOWN_PLATE, fillColor = COLORS.WHITE, fillSelected = COLORS.WHITE,
        rimSelects = true,
        rightShadow = COLORS.SLAB_PALE_RIGHT, glow = COLORS.SLAB_QUEST_GLOW,
    },
    banner = {
        fill = ASSETS.PALE_PARCHMENT, fillColor = COLORS.SLAB_PALE_UNSELECTED,
        fillUnselected = COLORS.SLAB_PALE_UNSELECTED, fillSelected = COLORS.SLAB_PALE_SELECTED, rimSelects = true,
        rightShadow = COLORS.SLAB_PALE_RIGHT,
    },
}

local function tint(tex, c)
    tex:SetVertexColor(c[1], c[2], c[3], c[4])
end

--- A flat-white texture on `btn` in `layer`:`sublevel`, inset by `inset` px (negative reaches outside).
local function flat(btn, layer, sublevel, inset, color)
    local tex = btn:CreateTexture(nil, layer, nil, sublevel)
    tex:SetPoint("TOPLEFT", btn, "TOPLEFT", inset, -inset)
    tex:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -inset, inset)
    tex:SetTexture(ASSETS.WHITE_8X8)
    if color then
        tint(tex, color)
    end
    return tex
end

--- A 1px bevel edge along one side, inset 1px.
local function edge(btn, side, color)
    local tex = btn:CreateTexture(nil, "BACKGROUND", nil, -2)
    tex:SetTexture(ASSETS.WHITE_8X8)
    tint(tex, color)
    if side == "top" or side == "bottom" then
        local y = side == "top" and -1 or 1
        local anchor = side == "top" and "TOP" or "BOTTOM"
        tex:SetHeight(1)
        tex:SetPoint(anchor .. "LEFT", btn, anchor .. "LEFT", 1, y)
        tex:SetPoint(anchor .. "RIGHT", btn, anchor .. "RIGHT", -1, y)
    else
        local x = side == "left" and 1 or -1
        local anchor = side == "left" and "LEFT" or "RIGHT"
        tex:SetWidth(1)
        tex:SetPoint("TOP" .. anchor, btn, "TOP" .. anchor, x, -1)
        tex:SetPoint("BOTTOM" .. anchor, btn, "BOTTOM" .. anchor, x, 1)
    end
    return tex
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SlabButton = {}

--- Dresses `btn` (already sized) as a slab of `variant` ("encounter", "quest", "item" or "banner"). Sets `btn.slab`:
--- `{ variant, shadow, rim, fill, glow, hover, parts }`; `parts` lists every texture of the slab. `art` (optional,
--- AtlasArt's `{ atlas, mode, trim }`) replaces an art-filled variant's own art.
function SlabButton:Style(btn, variant, art)
    local v = VARIANTS[variant]
    local slab = { variant = variant }
    slab.shadow = flat(btn, "BACKGROUND", -6, -1, COLORS.SLAB_SHADOW)
    slab.rim = flat(btn, "BACKGROUND", -5, 0, RIM)
    slab.fill = btn:CreateTexture(nil, "BACKGROUND", nil, -3)
    slab.fill:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -1)
    slab.fill:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    if v.fillArt then
        slab.backing = flat(btn, "BACKGROUND", -4, 1, COLORS.SLAB_BACKING)
        art = art or v.fillArt
        if not ns.UI.Blocks.AtlasArt:Apply(slab.fill, art, btn:GetWidth() - 2, btn:GetHeight() - 2) then
            slab.fill:SetTexture(ASSETS.MISSING_ICON)
        end
    else
        slab.fill:SetTexture(v.fill)
    end
    tint(slab.fill, v.fillColor)
    slab.parts = { slab.shadow, slab.rim, slab.fill,
        edge(btn, "top", COLORS.SLAB_EDGE_TOP), edge(btn, "left", COLORS.SLAB_EDGE_LEFT),
        edge(btn, "bottom", COLORS.SLAB_EDGE_BOTTOM), edge(btn, "right", v.rightShadow) }
    if slab.backing then
        slab.parts[#slab.parts + 1] = slab.backing
    end
    if v.glow then
        slab.glow = flat(btn, "ARTWORK", 1, 1, v.glow)
        slab.glow:Hide()
    end
    slab.hover = flat(btn, "HIGHLIGHT", nil, 1, COLORS.SLAB_HOVER)
    slab.hover:SetBlendMode("ADD")
    slab.parts[#slab.parts + 1] = slab.hover
    if v.pushText then
        btn:SetPushedTextOffset(1, -1)
    end
    btn.slab = slab
    return slab
end

--- Shows `btn` selected (or open, for banners) or not.
function SlabButton:SetSelected(btn, isSelected)
    local slab = btn.slab
    local v = VARIANTS[slab.variant]
    if slab.glow then
        slab.glow:SetShown(isSelected)
    end
    if v.rimSelects then
        tint(slab.rim, isSelected and RIM_SELECTED or RIM)
    end
    tint(slab.fill, isSelected and v.fillSelected or (v.fillUnselected or v.fillColor))
end

--- Shows or hides every texture of the slab (a banner swaps it for the Forever theme's header art).
function SlabButton:SetShown(btn, shown)
    for _, tex in ipairs(btn.slab.parts) do
        tex:SetShown(shown)
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks = ns.UI.Blocks or {}
ns.UI.Blocks.SlabButton = SlabButton
