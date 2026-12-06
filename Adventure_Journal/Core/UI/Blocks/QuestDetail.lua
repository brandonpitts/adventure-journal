-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/QuestDetail.lua
-- A quest's page: a header (DetailHeader: title, meta line, crests, divider)
-- over a scrolling body, drawn from QuestPage.lua's models. A page can open
-- with a lead (QuestSections:Lead: the quest's title and meta line, on the
-- Collectibles tab, whose header is the item's). A questline shows each step
-- as a banner that opens to its sections (the first unfinished step starts
-- open; Questline.lua); a single quest shows its sections directly. Also the
-- writer the sections draw through: pooled texts, dividers, rewards, banners
-- and pins.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local pairs = pairs
local max = math.max
local min = math.min
local setmetatable = setmetatable
local CreateFrame = CreateFrame

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Blocks = ns.UI.Blocks
local Styles = ns.UI.Styles
local DEFAULT_WIDTH = 340

local function acquire(pools, kind, index, create)
    local widget = pools[kind][index]
    if not widget then
        widget = create()
        pools[kind][index] = widget
    end
    widget:ClearAllPoints()
    widget:Show()
    return widget
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local QuestDetail = {}
QuestDetail.__index = QuestDetail

--- A quest page filling `container` (the right page). Its header lines up with the left page's header through
--- the shared header sizes (Styles.SIZES).
function QuestDetail:Create(container, contentWidth)
    local detail = setmetatable({ container = container, counts = {},
        pools = { text = {}, reward = {}, banner = {}, pin = {}, logButton = {}, divider = {}, medallion = {},
            linkButton = {}, marker = {} } },
        QuestDetail)
    detail.header = Blocks.DetailHeader:Create(container)

    local scroll = ns.UI.ScrollFrame:Create(container)
    scroll:SetPoint("TOPLEFT", detail.header.divider, "BOTTOMLEFT", 0, -8)
    scroll:SetPoint("BOTTOMRIGHT", container, "BOTTOMRIGHT", -22, 10)
    detail.scroll = scroll
    local child = CreateFrame("Frame", nil, scroll)
    child:SetWidth(contentWidth or DEFAULT_WIDTH)
    child:SetHeight(100)
    scroll:SetScrollChild(child)
    detail.child = child
    return detail
end

--- Fills the header from `header` (`{ title, meta, faction, classOnly, marker }`, DetailHeader:Set).
function QuestDetail:SetHeader(header)
    self.header:Set(header)
end

--- Empties the page.
function QuestDetail:Clear()
    self.header:Clear()
    self:Begin()
end

-- Writer -------------------------------------------------------------------------

function QuestDetail:Begin()
    for kind, pool in pairs(self.pools) do
        self.counts[kind] = 0
        for _, widget in ipairs(pool) do
            widget:Hide()
        end
    end
end

function QuestDetail:Next(kind)
    self.counts[kind] = self.counts[kind] + 1
    return self.counts[kind]
end

--- A pooled font string in `font`, colored r, g, b (body text follows the window theme's ink), `width` wide
--- (default: the body's text width), wrapping unless `wrap` is false.
function QuestDetail:Text(font, r, g, b, wrap, width)
    local fs = self.pools.text[self:Next("text")]
    if not fs then
        fs = self.child:CreateFontString(nil, "OVERLAY", font or "GameFontNormal")
        self.pools.text[self.counts.text] = fs
    else
        fs:SetFontObject(font or "GameFontNormal")
    end
    fs:ClearAllPoints()
    fs:SetWidth(width or self.textWidth)
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(wrap ~= false)
    fs:SetSpacing(0)
    if font == "GameFontHighlightSmall" then
        ns.UI.WindowBackground:ColorBodyText(fs, r or 1.0, g or 1.0, b or 1.0)
    else
        fs:SetTextColor(r or 1.0, g or 1.0, b or 1.0)
        fs:SetShadowOffset(1, -1)
    end
    fs:Show()
    return fs
end

function QuestDetail:Reward()
    return acquire(self.pools, "reward", self:Next("reward"), function()
        return Blocks.RewardGrid:CreateButton(self.child)
    end)
end

function QuestDetail:Banner()
    return acquire(self.pools, "banner", self:Next("banner"), function()
        return Blocks.QuestlineBanner:Create(self.child)
    end)
end

function QuestDetail:Pin()
    return acquire(self.pools, "pin", self:Next("pin"), function()
        return Blocks.MapPinButton:Create(self.child)
    end)
end

function QuestDetail:LogButton()
    return acquire(self.pools, "logButton", self:Next("logButton"), function()
        return Blocks.QuestLogButton:Create(self.child)
    end)
end

--- A pooled medallion of `iconSize` in a `ringSize` ring (the lead's portrait).
function QuestDetail:Medallion(iconSize, ringSize)
    return acquire(self.pools, "medallion", self:Next("medallion"), function()
        return Blocks.Medallion:Create(self.child, iconSize, ringSize)
    end)
end

--- A pooled texture for a marker beside a line of text (a tally line's source).
function QuestDetail:Marker()
    local marker = acquire(self.pools, "marker", self:Next("marker"), function()
        return self.child:CreateTexture(nil, "OVERLAY")
    end)
    marker:SetTexCoord(0, 1, 0, 1)
    marker:SetDesaturated(false)
    Styles:Tint(marker, "WHITE")
    return marker
end

--- A pooled, invisible button (a lead's link over its portrait and title).
function QuestDetail:LinkButton()
    return acquire(self.pools, "linkButton", self:Next("linkButton"), function()
        local button = CreateFrame("Button", nil, self.child)
        button:SetFrameLevel(self.child:GetFrameLevel() + 20)
        button:RegisterForClicks("LeftButtonUp")
        return button
    end)
end

function QuestDetail:Divider()
    local bar = acquire(self.pools, "divider", self:Next("divider"), function()
        return Blocks.Divider:CreateHorizontal(self.child, 4)
    end)
    bar:SetHeight(4)
    return bar
end

-- Body ---------------------------------------------------------------------------

--- Draws `page` (QuestPage.lua's model): its lead when it has one, then a questline's steps or a single quest's
--- sections.
function QuestDetail:Render(page)
    self.page = page
    local width = self.scroll:GetWidth()
    if width <= 20 then
        width = DEFAULT_WIDTH
    end
    self.contentWidth, self.textWidth = width, width - 8
    self.child:SetWidth(width)
    self:Begin()

    self.pendingScroll = nil
    local y = -4
    if page.lead then
        y = Blocks.QuestSections:Lead(self, page.lead, 4, y)
    end
    if page.steps then
        y = self:RenderQuestline(page, y)
    else
        local textX = 58
        y = self:RenderSections(page.sections, page.pinText, {
            x = 4, pinX = 14, textX = textX, fieldWidth = self.textWidth - textX, giverGap = 16,
            rewardsInset = 4, gridWidth = self.contentWidth - 8,
        }, y)
    end
    local height = max(1, -y + 20)
    self.child:SetHeight(height)
    ns.UI.ScrollFrame:UpdateBar(self.scroll, height)

    -- A questline opened fresh lands on its open step (Questline.lua); every other draw keeps the scroll as is
    local target = self.pendingScroll
    if target then
        self.pendingScroll = nil
        local range = max(0, height - self.scroll:GetHeight())
        self.scroll:SetVerticalScroll(min(target, range))
    end
end

--- Draws `sections` from `y` (a single quest's, or a questline's open step's) and returns the next y. `at`: `x`
--- and `width` (nil: the writer's text width) for the text sections; `pinX`, `textX`, `fieldWidth` and `giverGap`
--- for the giver rows (a source row has 12 under it); `rewardsInset` and `gridWidth` for the rewards.
function QuestDetail:RenderSections(sections, pinText, at, y)
    local Sections = Blocks.QuestSections
    local x, width = at.x, at.width
    for _, section in ipairs(sections) do
        local kind = section.kind
        if kind == "objectives" then
            y = Sections:Objectives(self, section, x, y, width)
        elseif kind == "giver" then
            y = Sections:GiverRow(self, section, pinText, at.pinX, at.textX, y, at.fieldWidth,
                section.role == "source" and 12 or at.giverGap)
        elseif kind == "requirements" or kind == "unlocks" or kind == "list" then
            y = Sections:Requirements(self, section, x, y, width)
        elseif kind == "description" then
            y = Sections:Description(self, section, x, y, width)
        elseif kind == "tally" then
            y = Sections:Tally(self, section, x, y, width)
        elseif kind == "rewards" then
            y = Sections:Rewards(self, section, x, y, at.rewardsInset, width, at.gridWidth)
        end
    end
    return y
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks.QuestDetail = QuestDetail
