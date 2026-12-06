-- ============================================================================
-- Adventure Journal - Core/UI/Collectibles/CollectiblesBook.lua
-- A collection's page on the Collectibles tab: the open book (BookLayout)
-- with the collection in the left page's header ("owned / total" under it)
-- and one row per collectible under it (a QuestButtonList row led by the
-- item: its name, its icon in the row's medallion with its tooltip on hover,
-- its source's marker), and the selected collectible's page on the right
-- (QuestDetail): its quest's page (QuestPages), or its drop's, vendor's or
-- shop pack's (CollectiblePages). The page's sections (factions, slots, Collected):
-- CollectiblesSections.lua. Opening a collection shows its overview on the
-- right (the collection's description) until a row is selected; the left
-- page's header returns to it. The header and the overview:
-- CollectiblesOverview.lua; what reloads it: CollectiblesBookUpdates.lua.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local setmetatable = setmetatable
local CreateFrame = CreateFrame

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Blocks = ns.UI.Blocks

-- The CollectiblePages composer of each source's page other than a quest's
local SOURCE_PAGES = { drop = "DropPage", vendor = "VendorPage", shop = "ShopPage" }

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectiblesBook = {}
CollectiblesBook.__index = CollectiblesBook

--- A book for the collections in `template` (a registered collectibles template). Call Init to build it.
function CollectiblesBook:New(template)
    return setmetatable({ template = template, query = "" }, CollectiblesBook)
end

--- The template's text for `key`.
function CollectiblesBook:T(key, ...)
    return ns.Templates:Text(self.template, key, ...)
end

--- Builds the book inside `parent`, hidden. `onSelected()` runs whenever a collectible is selected (the
--- breadcrumbs follow it).
--- @param parent Frame
function CollectiblesBook:Init(parent, onSelected)
    self.onSelected = onSelected
    if self.frame then
        return
    end
    local cfg = self.template.layout.book
    local book = Blocks.BookLayout:Create(parent, cfg.LEFT_WIDTH, cfg.LIST_WIDTH)
    self.book = book
    self.frame = book.frame
    self:CreateHeader(book.leftPage)

    self.list = Blocks.QuestButtonList:Create(book.listScroll, book.listChild, cfg.BTN_WIDTH, cfg.BTN_HEIGHT,
        function(_, row)
            self:Select(row.key)
        end, {
            size = cfg.ICON_SIZE, ring = cfg.RING_SIZE, slab = cfg.ROW_SLAB, slabArt = cfg.ROW_ART,
            onEnter = function(row, owner)
                if row.spellID then
                    ns.GameApi:ShowSpellTooltip(owner, row.spellID)
                elseif row.itemID then
                    ns.GameApi:ShowItemTooltip(owner, row.itemID)
                end
            end,
        })

    local detailFrame = CreateFrame("Frame", nil, book.rightPage)
    detailFrame:SetAllPoints(book.rightPage)
    self.detail = Blocks.QuestDetail:Create(detailFrame, cfg.RIGHT_CONTENT_WIDTH)
    -- The quest pages' composer, from the template's quest template; this book is its host
    self.quests = ns.UI.QuestPages:New(ns.Templates:Get(self.template.quests), self)
    -- The pages for other sources (a drop, a vendor), from this template
    self.pages = ns.UI.CollectiblePages:New(self.template)
    -- Reloads on loaded data, collection changes and the faction setting (CollectiblesBookUpdates.lua)
    self:RegisterUpdates()
    self.frame:Hide()
end

--- What a collectible's row and header call it: its item's name, else (a title, which has no item) the title's name
--- (Unknown Title while we don't know it).
function CollectiblesBook:NameOf(collectible)
    if not collectible.itemID then
        return collectible.name or self:T("unknownTitle")
    end
    return ns.Data.ItemAccess:GetItem(collectible.itemID).name or self:T("unnamedItem", collectible.itemID)
end

--- The link a row's icon passes to the game on a modified click (Ctrl: the dressing room, Shift: chat): the item's
--- link once loaded, else its item string; nil for a title.
function CollectiblesBook:LinkOf(collectible)
    if not collectible.itemID then
        return nil
    end
    return ns.Data.ItemAccess:GetItem(collectible.itemID).link or ("item:" .. collectible.itemID)
end

--- A source marker's tooltip: `{ title, body }` (the source's name and what it means).
function CollectiblesBook:MarkerTip(source)
    return { title = self:T(source.label), body = self:T(source.hint) }
end

--- One of the tab's settings, for the quest pages (their host's way to read a setting).
function CollectiblesBook:Setting(key)
    return ns.Settings:Get(self.template.settings, key)
end

--- Shows `collection` (one from CollectiblesList:Collections) with its overview on the right, nothing selected.
function CollectiblesBook:SetCollection(collection)
    self.collection = collection
    -- The quest pages' owner, with no name: a quest with no known start names no place
    self.owner = {}
    self:Load()
    self.selectedKey = nil
    self:Render()
end

--- Reads the open collection's collectibles, those matching the search, into their sections.
function CollectiblesBook:Load()
    local all = ns.Data.CollectibleAccess:GetCollectibles(self.collection.key)
    local match = self.pages:Matcher(self.collection, self.query)
    self.collectibles = all
    self.isStale = false
    if match then
        self.collectibles = {}
        for _, view in ipairs(all) do
            if match(view) then
                self.collectibles[#self.collectibles + 1] = view
            end
        end
    end
    self.sections = self:Sections()
end

--- Narrows the open collection's rows to those matching `query` (the header search).
function CollectiblesBook:SetSearchQuery(query)
    self.query = query or ""
    if self.collection then
        self:Reload()
    end
end

--- Reads the open collection's collectibles again, keeping the selected one selected (the overview, when it's gone).
function CollectiblesBook:Reload()
    local key = self.selectedKey
    self:Load()
    local kept = nil
    for _, section in ipairs(self.sections) do
        for _, collectible in ipairs(section.items) do
            kept = kept or (collectible.key == key and key or nil)
        end
    end
    self.selectedKey = kept
    self:Render()
end

--- Selects the collectible with `key` (a collectible view's key); nil shows the collection's overview.
function CollectiblesBook:Select(key)
    self.selectedKey = key
    self:Render()
end

--- The selected collectible's name (the breadcrumbs' last step), or nil.
function CollectiblesBook:SelectedName()
    return self.selected and self:NameOf(self.selected)
end

--- Draws the header, the rows and the selected collectible's page: the item in the header ("Mount • Quest
--- Reward", its source's marker by the crests), then its quest's title and the quest page.
function CollectiblesBook:Render()
    self:RenderHeader()
    self.book.emptyText:Hide()
    local listed = false
    for _, section in ipairs(self.sections) do
        listed = listed or #section.items > 0
    end
    if not listed then
        self.list:Hide()
        self.selected = nil
        self:ShowOverview()
        local searching = not ns.Search:Parse(self.query).isEmpty
        local text = searching and self:T("noMatches", ns.UI.Styles:Colorize(self.query, "GOLD"))
            or self:T("noCollectibles")
        Blocks.BookLayout:ShowEmpty(self.book, text)
        if self.onSelected then
            self.onSelected()
        end
        return
    end
    -- A row leads with the item: its name and icon, and its source's marker; no level tag (the page's lead shows
    -- the source's level)
    local sections, selected = {}, nil
    for i, section in ipairs(self.sections) do
        local rows = {}
        for j, collectible in ipairs(section.items) do
            local source = self.template.sources[collectible.source]
            rows[j] = { key = collectible.key, quest = collectible.quest, itemID = collectible.itemID,
                spellID = collectible.spellID, itemLink = self:LinkOf(collectible),
                name = self:NameOf(collectible), icon = collectible.icon,
                isOwned = collectible.isOwned, marker = source.marker, markerTip = self:MarkerTip(source),
                isSelected = collectible.key == self.selectedKey }
            if rows[j].isSelected then
                selected = collectible
            end
        end
        sections[i] = { header = section.header, rows = rows }
    end
    self.list:Render(sections)
    self.selected = selected
    if selected then
        self:ShowCollectible(selected)
    else
        self:ShowOverview()
    end
    if self.onSelected then
        self.onSelected()
    end
end

--- The right page for `collectible`: the item's header, then its source: a quest's title and page, a drop's
--- boss (or dungeon) and Location, a vendor's page or a Blizzard Shop pack's (CollectiblePages).
function CollectiblesBook:ShowCollectible(collectible)
    local source = self.template.sources[collectible.source]
    local header = {
        title = self:NameOf(collectible),
        meta = self:T(self.collection.collectibleTitle) .. self:T("metaSeparator") .. self:T(source.label),
        marker = source.marker,
        markerTip = self:MarkerTip(source),
    }
    if collectible.source ~= "quest" then
        -- A vendor's or drop's item shows its own faction's crest (a quest's page takes its quest's)
        header.faction = collectible.faction ~= "Both" and collectible.faction or nil
        self.detail:SetHeader(header)
        local composer = SOURCE_PAGES[collectible.source]
        self.detail:Render(self.pages[composer](self.pages, collectible, self.collection))
        return
    end
    local questHeader = self.quests:Header(collectible.quest, self.owner)
    header.faction, header.classOnly = questHeader.faction, questHeader.classOnly
    self.detail:SetHeader(header)
    local page = self.quests:Page(collectible.quest, self.owner)
    -- A dungeon or raid quest's title opens its dungeon or raid
    page.lead = { title = questHeader.title, meta = questHeader.meta,
        link = self.pages:InstanceLink(collectible.quest.instanceKey) }
    self.detail:Render(page)
end

function CollectiblesBook:Show()
    if self.frame then
        self.frame:Show()
    end
end

function CollectiblesBook:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.CollectiblesBook = CollectiblesBook
