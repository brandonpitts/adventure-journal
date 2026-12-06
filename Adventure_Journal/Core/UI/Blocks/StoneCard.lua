-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/StoneCard.lua
-- The card button: the Group Finder's category card frame (bevel, inner
-- border and socket, with its pressed and hover states) around the journal
-- window's own stone or a picture, with a gold name and a second line. The
-- frame atlas is cut into pieces drawn at their own size; only its one middle
-- row stretches when the card is taller than the art.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local math = math
local CreateFrame = CreateFrame

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local GameApi = ns.GameApi
local FRAME = "groupfinder-button-cover"
local PRESSED = "groupfinder-button-cover-down"
local HOVER = "groupfinder-button-cover-hover"
local LEFT_END = 190                    -- the frame is plain from here on; cuts land in the plain part
local RIGHT_END = 48                    -- the right end with its rounded corner
local WINDOW = { 5, 7, 5, 5 }           -- the frame's window: left, top, right, bottom
-- Pictures are drawn at one scale on every card (4:3 loading screens at the frame's full width), centered a
-- little below the middle (past the title banner), and cropped to the card's window
local PICTURE = { w = 418, h = 418 * 3 / 4, centerV = 0.53 }

local stoneTile -- { atlas } or { file }, read once from CollectionsBackgroundTemplate

--- Columns { srcStart, srcSize, drawnSize, flip } across `width`. Normally the left end (with the dark fade
--- behind the name) and the matching right end. Without the fade (narrow cards, where cutting into the fade
--- leaves a seam): the right end mirrored as the left end, the plain middle, then the right end.
local function columns(artWidth, width, noFade)
    if noFade then
        return { { artWidth - RIGHT_END, RIGHT_END, RIGHT_END, true },
            { LEFT_END, width - 2 * RIGHT_END, width - 2 * RIGHT_END }, { artWidth - RIGHT_END, RIGHT_END, RIGHT_END } }
    end
    local first = math.min(LEFT_END, width)
    return { { 0, first, first }, { artWidth - (width - first), width - first, width - first } }
end

--- Draws `atlas` at width x height on `button`: across, see `columns`; down, its top and bottom halves with
--- the middle row stretched between them. Returns the pieces.
local function drawFrame(button, sublevel, atlas, width, height, noFade)
    local info, file = GameApi:GetAtlasInfo(atlas)
    if not info then
        local tex = button:CreateTexture(nil, "ARTWORK", nil, sublevel)
        tex:SetAllPoints()
        tex:SetTexture(Styles.ASSETS.MISSING_ICON)
        return { tex }
    end
    width = math.min(width, info.width)
    height = math.max(height, info.height)
    local cols = columns(info.width, width, noFade)
    local mid = math.floor(info.height / 2)
    local rows = { { 0, mid, mid }, { mid, 1, height - info.height + 1 },
        { mid + 1, info.height - mid - 1, info.height - mid - 1 } }
    local u = (info.rightTexCoord - info.leftTexCoord) / info.width
    local v = (info.bottomTexCoord - info.topTexCoord) / info.height
    local pieces, y = {}, 0
    for _, row in ipairs(rows) do
        local x = 0
        for _, col in ipairs(cols) do
            if col[3] > 0 and row[3] > 0 then
                local tex = button:CreateTexture(nil, "ARTWORK", nil, sublevel)
                tex:SetSize(col[3], row[3])
                tex:SetPoint("TOPLEFT", x, -y)
                local left, right = info.leftTexCoord + col[1] * u, info.leftTexCoord + (col[1] + col[2]) * u
                if col[4] then
                    left, right = right, left
                end
                tex:SetTexture(file)
                tex:SetTexCoord(left, right, info.topTexCoord + row[1] * v, info.topTexCoord + (row[1] + row[2]) * v)
                pieces[#pieces + 1] = tex
            end
            x = x + col[3]
        end
        y = y + row[3]
    end
    return pieces
end

local function showPieces(pieces, shown)
    for _, tex in ipairs(pieces) do
        tex:SetShown(shown)
    end
end

--- Tiles the journal window's stone (CollectionsBackgroundTemplate's BackgroundTile) across `tex`.
local function setStone(tex)
    if not stoneTile then
        stoneTile = {}
        local frame = GameApi:CreateCollectionsBackground(nil)
        stoneTile.atlas = frame.BackgroundTile:GetAtlas()
        stoneTile.file = frame.BackgroundTile:GetTexture()
        frame:Hide()
    end
    if stoneTile.atlas then
        tex:SetAtlas(stoneTile.atlas)
    elseif stoneTile.file then
        tex:SetTexture(stoneTile.file, "REPEAT", "REPEAT")
    else
        tex:SetTexture(Styles.ASSETS.MISSING_ICON)
        return
    end
    tex:SetHorizTile(true)
    tex:SetVertTile(true)
end

local function shadowed(fontString)
    fontString:SetShadowColor(Styles:Color("TEXT_SHADOW"))
    fontString:SetShadowOffset(1, -1)
    return fontString
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local StoneCard = {}

--- Creates a card button of width x height on `parentFrame`. Hover lights the rim; pressing sinks the socket.
--- `options`: `noFade` (narrow cards), `picture` (the window is left for `SetPicture` instead of the stone),
--- `noText` (the caller lays out its own text), `centered` (the text centered, see `AddCenteredText`).
--- Unless `noText`, `button.nameText` (gold) and `button.subText` (white) are there to fill. `button.window` is
--- the texture in the frame's window.
--- @return Button
function StoneCard:Create(parentFrame, width, height, options)
    options = options or {}
    local button = CreateFrame("Button", nil, parentFrame)
    button:SetSize(width, height)

    local window = button:CreateTexture(nil, "BACKGROUND")
    window:SetPoint("TOPLEFT", WINDOW[1], -WINDOW[2])
    window:SetPoint("BOTTOMRIGHT", -WINDOW[3], WINDOW[4])
    if not options.picture then
        setStone(window)
    end
    button.window = window

    drawFrame(button, 0, FRAME, width, height, options.noFade)
    local pressed = drawFrame(button, 1, PRESSED, width, height, options.noFade)
    local hover = drawFrame(button, 2, HOVER, width, height, options.noFade)
    showPieces(pressed, false)
    showPieces(hover, false)
    -- A disabled card neither lights nor sinks
    button:HookScript("OnMouseDown", function(b) showPieces(pressed, b:IsEnabled()) end)
    button:HookScript("OnMouseUp", function() showPieces(pressed, false) end)
    button:HookScript("OnEnter", function(b) showPieces(hover, b:IsEnabled()) end)
    button:HookScript("OnLeave", function() showPieces(hover, false) end)
    button:HookScript("OnHide", function() showPieces(pressed, false) showPieces(hover, false) end)
    if options.noText then
        return button
    end
    if options.centered then
        return self:AddCenteredText(button)
    end

    local nameText = shadowed(button:CreateFontString(nil, "OVERLAY",
        GameFontNormalMed3 and "GameFontNormalMed3" or "GameFontNormal"))
    nameText:SetPoint("BOTTOMLEFT", button, "LEFT", 20, 1)
    nameText:SetPoint("RIGHT", button, "RIGHT", -16, 0)
    nameText:SetJustifyH("LEFT")
    nameText:SetWordWrap(false)
    Styles:TextColor(nameText, "GOLD")
    button.nameText = nameText
    button.nameColor = "GOLD"

    local subText = shadowed(button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
    subText:SetPoint("TOPLEFT", nameText, "BOTTOMLEFT", 0, -2)
    subText:SetJustifyH("LEFT")
    Styles:TextColor(subText, "WHITE")
    button.subText = subText
    button.subColor = "WHITE"

    return button
end

--- Adds the favorite star (the game's favorites star) to `button`, hidden: `button.favoriteStar`. Show it with
--- `ShowFavoriteStar`.
--- @param button Button
function StoneCard:AddFavoriteStar(button)
    local star = button:CreateTexture(nil, "OVERLAY", nil, 7)
    star:SetAtlas(Styles.ASSETS.FAVORITE_ATLAS)
    star:SetSize(20, 20)
    star:Hide()
    button.favoriteStar = star
end

--- Shows or hides `button`'s favorite star (call after `SetInstancePicture`). It sits in the top-right corner, or
--- just left of the missing-art question mark when the card shows one there.
--- @param button Button a card with `AddFavoriteStar`
--- @param shown boolean
function StoneCard:ShowFavoriteStar(button, shown)
    local star = button.favoriteStar
    if not star then
        return
    end
    star:ClearAllPoints()
    local missingIcon = button.window.missingIcon
    if missingIcon and missingIcon:IsShown() then
        star:SetPoint("RIGHT", missingIcon, "LEFT", -3, 0)
    else
        star:SetPoint("TOPRIGHT", button, "TOPRIGHT", -9, -9)
    end
    star:SetShown(shown)
end

--- The small cards' text: the name in capitals (Morpheus, gold) centered on the card, wrapping when it must,
--- and `subText` (the levels) centered under it.
--- @param button Button
--- @return Button
function StoneCard:AddCenteredText(button)
    local nameText = shadowed(button:CreateFontString(nil, "OVERLAY"))
    local font = Styles.FONTS.CARD_NAME
    nameText:SetFont(font.file, font.size, font.flags)
    -- Raised by half the levels line so the two read as one centered block
    nameText:SetPoint("LEFT", button, "LEFT", 12, 6)
    nameText:SetPoint("RIGHT", button, "RIGHT", -12, 6)
    nameText:SetJustifyH("CENTER")
    nameText:SetWordWrap(true)
    Styles:TextColor(nameText, "LABEL_GOLD")
    button.nameText = nameText
    button.nameColor = "LABEL_GOLD"
    button.upperName = true

    local subText = shadowed(button:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"))
    subText:SetPoint("TOP", nameText, "BOTTOM", 0, -3)
    subText:SetJustifyH("CENTER")
    Styles:TextColor(subText, "CARD_SUBTEXT")
    button.subText = subText
    button.subColor = "CARD_SUBTEXT"
    return button
end

--- Enables or disables `button` (a card with text): a disabled card can't be clicked, doesn't light, and its text
--- is grey.
--- @param button Button
--- @param disabled boolean
function StoneCard:SetDisabled(button, disabled)
    button:SetEnabled(not disabled)
    Styles:TextColor(button.nameText, disabled and "CARD_DISABLED" or button.nameColor)
    Styles:TextColor(button.subText, disabled and "CARD_DISABLED" or button.subColor)
end

--- Shows an instance's (or wing's) loading screen in a picture card, cropped to it. With no art the window is
--- black and the missing-art question mark sits small in the top-right corner, clear of the text; with
--- `showMissingArt` false the black alone is the placeholder.
--- @param button Button a card created with `picture = true`
--- @param instance table an instance or wing view (InstanceAccess)
--- @param showMissingArt boolean|nil false hides the question mark
--- @param centerV number|nil where the crop centers vertically on the picture, 0 (top) to 1 (bottom); nil for the
--- standard crop
function StoneCard:SetInstancePicture(button, instance, showMissingArt, centerV)
    ns.UI.Blocks.InstanceArt:Apply(button.window, instance)
    local missingIcon = button.window.missingIcon
    if missingIcon and missingIcon:IsShown() then
        missingIcon:ClearAllPoints()
        missingIcon:SetPoint("TOPRIGHT", button, "TOPRIGHT", -10, -10)
        missingIcon:SetSize(18, 18)
        missingIcon:SetShown(showMissingArt ~= false)
    else
        self:CropPicture(button, centerV)
    end
end

--- The size of `button`'s window (the card inside its frame): width, height.
function StoneCard:WindowSize(button)
    return button:GetWidth() - WINDOW[1] - WINDOW[3], button:GetHeight() - WINDOW[2] - WINDOW[4]
end

--- Crops the picture already set on `button.window` to the card: drawn at one scale on every card, centered
--- across and at `centerV` down (default the standard crop; kept inside the picture), dimmed a little so the
--- text reads.
function StoneCard:CropPicture(button, centerV)
    local windowW, windowH = self:WindowSize(button)
    local halfU = math.min(windowW / PICTURE.w, 1) / 2
    local halfV = math.min(windowH / PICTURE.h, 1) / 2
    local center = math.max(halfV, math.min(1 - halfV, centerV or PICTURE.centerV))
    button.window:SetTexCoord(0.5 - halfU, 0.5 + halfU, center - halfV, center + halfV)
    Styles:Tint(button.window, "CARD_WINDOW_DIM")
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks = ns.UI.Blocks or {}
ns.UI.Blocks.StoneCard = StoneCard
