-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/AtlasArt.lua
-- An atlas drawn on a texture, the one place that works out an atlas's
-- texture coordinates: as a picture tiled at its own size, or scaled at one
-- scale to cover the area and cropped evenly (never stretched), for card and
-- slab art; or as an icon with its edges cut off (the class crest, the side
-- tabs' icons, the medallion's dragon).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local math = math

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local NO_TRIM = { 0, 0, 0, 0 }

--- Shows the part of the atlas (`info`, its `file`) `w` x `h` px from `x0`, `y0` (atlas px) on `texture`, flipped
--- left to right when `mirrored`.
local function showPart(texture, info, file, x0, y0, w, h, mirrored)
    local u = (info.rightTexCoord - info.leftTexCoord) / info.width
    local v = (info.bottomTexCoord - info.topTexCoord) / info.height
    local left, right = info.leftTexCoord + x0 * u, info.leftTexCoord + (x0 + w) * u
    if mirrored then
        left, right = right, left
    end
    texture:SetTexture(file)
    texture:SetTexCoord(left, right, info.topTexCoord + y0 * v, info.topTexCoord + (y0 + h) * v)
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local AtlasArt = {}

--- Draws `picture` on `texture`, which fills an area of w x h. `picture`: `{ atlas, mode, trim, region, align }`, or
--- `{ asset, mode, align }` with `asset` naming a Styles.ASSETS entry that holds the atlas and its trim. Mode "tile"
--- repeats the atlas at its own size; otherwise it covers the area with the atlas less its `trim` (`{ left, right,
--- top, bottom }`: that many of the atlas's pixels cut off its edges, such as its own frame), or with its `region`
--- (`{ left, right, top, bottom }`, in atlas pixels, from its top-left), cropped evenly, or kept to its top with
--- `align` "top". Returns false (drawing nothing) when the client lacks the atlas.
--- @param texture Texture
--- @param picture table
--- @param w number
--- @param h number
--- @return boolean
function AtlasArt:Apply(texture, picture, w, h)
    local named = picture.asset and ns.UI.Styles.ASSETS[picture.asset] or picture
    local info, file = ns.GameApi:GetAtlasInfo(named.atlas)
    if not (info and file and info.width > 0 and w > 0 and h > 0) then
        return false
    end
    if picture.mode == "tile" then
        texture:SetAtlas(named.atlas)
        texture:SetHorizTile(true)
        texture:SetVertTile(true)
        return true
    end
    -- Cover: the largest centered (or top) part of the atlas's region (or the atlas less its trim) with the area's
    -- shape
    local x, y, artW, artH
    local region = named.region
    if region then
        x, y, artW, artH = region.left, region.top, region.right - region.left, region.bottom - region.top
    else
        local trim = named.trim or NO_TRIM
        x, y, artW, artH = trim[1], trim[3], info.width - trim[1] - trim[2], info.height - trim[3] - trim[4]
    end
    local scale = math.max(w / artW, h / artH)
    local keepW, keepH = w / scale, h / scale
    local top = picture.align == "top" and y or y + (artH - keepH) / 2
    texture:SetHorizTile(false)
    texture:SetVertTile(false)
    showPart(texture, info, file, x + (artW - keepW) / 2, top, keepW, keepH)
    return true
end

--- Draws `atlas` on `texture` with `share` (0 to 0.5) of its width and height cut off each edge, flipped left to
--- right when `mirrored`. Returns the atlas's info (its `width` and `height` in px), or nil (drawing nothing) when
--- the client lacks the atlas.
--- @param texture Texture
--- @param atlas string
--- @param share number
--- @param mirrored boolean|nil
--- @return table|nil
function AtlasArt:Crop(texture, atlas, share, mirrored)
    local info, file = ns.GameApi:GetAtlasInfo(atlas)
    if not info then
        return nil
    end
    local cutW, cutH = info.width * share, info.height * share
    showPart(texture, info, file, cutW, cutH, info.width - 2 * cutW, info.height - 2 * cutH, mirrored)
    return info
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks = ns.UI.Blocks or {}
ns.UI.Blocks.AtlasArt = AtlasArt
