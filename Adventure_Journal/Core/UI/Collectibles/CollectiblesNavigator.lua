-- ============================================================================
-- Adventure Journal - Core/UI/Collectibles/CollectiblesNavigator.lua
-- Navigation for the Collectibles tab: the list of collections (`Home`) and a
-- collection's book page (`Home > <Collection> > <the selected collectible>`; the collection's
-- step returns to its overview). Keeps the breadcrumbs in step and passes the
-- search box's text to the list and the book.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local setmetatable = setmetatable
local CreateFrame = CreateFrame

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectiblesNavigator = {}
CollectiblesNavigator.__index = CollectiblesNavigator

--- A navigator over `def.list` and `def.book` (CollectiblesList, CollectiblesBook). `def.icon`: the window's
--- portrait on the list.
function CollectiblesNavigator:New(def)
    return setmetatable({ list = def.list, book = def.book, icon = def.icon }, CollectiblesNavigator)
end

--- Builds the list and book inside `canvas`.
function CollectiblesNavigator:Init(canvas, headerBar)
    if self.rootFrame then
        return
    end
    self.headerBar = headerBar
    local root = CreateFrame("Frame", nil, canvas)
    root:SetAllPoints(canvas)
    self.rootFrame = root
    self.list:Init(root, function(collection)
        self:OpenCollection(collection)
    end)
    self.book:Init(root, function()
        self:UpdateBreadcrumbs()
    end)
end

--- Brings the breadcrumbs and the window's portrait in step with what's open: Home, the open collection, then the
--- selected collectible; the tab's icon on the list, the open collection's in its book (the question mark until
--- it has one).
function CollectiblesNavigator:UpdateBreadcrumbs()
    local MainFrame = ns.UI.MainFrame
    if MainFrame then
        local collectionIcon = self.current and (self.current.icon or ns.UI.Styles.ASSETS.MISSING_ICON)
        MainFrame:SetPortraitIcon(collectionIcon or self.icon)
    end
    local bar = self.headerBar
    if not bar then
        return
    end
    bar:ResetBreadcrumbs(function()
        self:ShowRoot()
    end)
    if self.current then
        bar:PushStep(self.current.name, function()
            self.book:Select(nil)
        end)
        local selected = self.book:SelectedName()
        if selected then
            bar:PushStep(selected, function() end)
        end
    end
end

--- Shows the list, closing any open collection.
function CollectiblesNavigator:ShowRoot(headerBar)
    self.headerBar = headerBar or self.headerBar
    if not self.rootFrame then
        return
    end
    self.current = nil
    self:UpdateBreadcrumbs()
    self.rootFrame:Show()
    self.book:Hide()
    self.list:Show()
end

--- Restores the collection left open when the tab is shown again, else the list.
function CollectiblesNavigator:Show(headerBar)
    self.headerBar = headerBar or self.headerBar
    if not self.rootFrame then
        return
    end
    if self.current then
        self.rootFrame:Show()
        self.list:Hide()
        self.book:Show()
        self:UpdateBreadcrumbs()
        return
    end
    self:ShowRoot()
end

--- Opens `collection`'s book page.
function CollectiblesNavigator:OpenCollection(collection)
    self.current = collection
    ns.GameApi:PlaySound("PAGE_TURN")
    self.list:Hide()
    self.book:SetCollection(collection)
    self.book:Show()
    self:UpdateBreadcrumbs()
end

--- Sends the search box's text to the list (which collections match) and the book (which rows match).
function CollectiblesNavigator:OnSearch(queryText)
    self.searchQuery = queryText or ""
    self.list:SetSearchQuery(self.searchQuery)
    self.book:SetSearchQuery(self.searchQuery)
end

function CollectiblesNavigator:Hide()
    if self.rootFrame then
        self.rootFrame:Hide()
    end
    self.book:Hide()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.CollectiblesNavigator = CollectiblesNavigator
