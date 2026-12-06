-- ============================================================================
-- Adventure Journal - Core/UI/InstanceBook/InstanceBook.lua
-- An instance book (dungeons, raids) drawn from a template: the left page's
-- header and boss, wing or quest list, the right page's overview, encounter
-- and loot or quest, and the side tabs. Its text, sections, tabs, slots and
-- sizes all come from the template (Core/Templates), the Quests side tab's from
-- the template's quest template (Core/UI/QuestPages); the other files in
-- this folder add its pages, tabs and updates.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local setmetatable = setmetatable
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip
local Blocks = ns.UI.Blocks

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local InstanceBook = {}
InstanceBook.__index = InstanceBook

--- A book for instances drawn from `template` (a registered template, e.g. "dungeon"). Call Init to build it.
function InstanceBook:New(template)
    return setmetatable({ template = template, activeRightTab = "overview", wingPage = false }, InstanceBook)
end

--- The template's text for `key` (Templates:Text).
function InstanceBook:T(key, ...)
    return ns.Templates:Text(self.template, key, ...)
end

--- The level tag's words (LevelTag:ForEncounter), from the template.
function InstanceBook:LevelWords()
    return { zone = self:T("levelZone"), event = self:T("levelEvent"), rare = self:T("levelRare"),
        level = self:T("level") }
end

--- The loot rows' type line words (ItemRow), from the template.
function InstanceBook:ItemWords()
    return { offHand = self:T("lootOffHand"), recipe = self:T("lootRecipe"), quest = self:T("lootQuest"),
        collectible = self:T("lootCollectible"), other = self:T("lootOther"), unnamed = self:T("unnamedItem") }
end

--- One of the page's settings, by its saved key in the template's settings namespace (`template.settings`).
function InstanceBook:Setting(key)
    return ns.Settings:Get(self.template.settings, key)
end

--- The icon an encounter shows when it has no portrait (the template's encounter.icon slot).
function InstanceBook:EncounterIcon(boss)
    return ns.Templates.Resolver:Slot(self.template, "encounter.icon", boss, "EncounterStore", boss.key)
end

--- Whether the boss list leaves out encounters known only by name.
function InstanceBook:HidesIncomplete()
    return self:Setting("showIncompleteBosses") ~= true
end

--- Initializes the Open-Book Split View inside `parent`.
--- @param parent Frame
--- @param callbacks table `{ onSelectBoss, onSelectInstanceOverview, onTabChanged }`
function InstanceBook:Init(parent, callbacks)
    if self.frame then
        return
    end
    self.onSelectBoss = callbacks and callbacks.onSelectBoss
    self.onSelectInstanceOverview = callbacks and callbacks.onSelectInstanceOverview
    self.onTabChanged = callbacks and callbacks.onTabChanged

    local bookCfg = self.template.layout.book

    local book = Blocks.BookLayout:Create(parent, bookCfg.LEFT_WIDTH, bookCfg.BOSS_BTN_WIDTH + 36)
    self.book = book
    local frame = book.frame
    self.frame = frame
    self.leftPage, self.rightPage = book.leftPage, book.rightPage
    local rightPage = book.rightPage

    -- The left page's header: clicking the instance's medallion or name returns to its overview
    self.header = Blocks.PageHeader:Create(book.leftPage, function()
        if self.onSelectInstanceOverview then
            self.onSelectInstanceOverview()
        end
    end, function(owner)
        if not self.currentInstance then
            return
        end
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        Styles:TooltipLine(GameTooltip, self.currentInstance.name, "GOLD")
        if self.selectedBoss then
            if self.activeRightTab == "loot" then
                Styles:TooltipLine(GameTooltip, self:T("headerToAllLoot"), "TOOLTIP_HINT")
            else
                Styles:TooltipLine(GameTooltip, self:T("headerToOverview"), "TOOLTIP_HINT")
            end
        else
            Styles:TooltipLine(GameTooltip, self:T("headerSelected"), "TOOLTIP_OFF")
        end
        GameTooltip:Show()
    end)
    self.instanceMedallion = self.header.medallion
    self.leftDivider = self.header.divider

    local bossScroll, bossScrollChild = book.listScroll, book.listChild
    self.bossScroll, self.bossScrollChild = bossScroll, bossScrollChild
    self.noEncountersText = book.emptyText

    self.encounterList = Blocks.EncounterList:Create(bossScroll, bossScrollChild, {
        width = bookCfg.BOSS_BTN_WIDTH, height = bookCfg.BOSS_BTN_HEIGHT, gap = bookCfg.BOSS_BTN_GAP,
        iconSize = bookCfg.BOSS_ICON_SIZE, ringSize = bookCfg.BOSS_RING_SIZE,
    }, function(boss)
        if self.onSelectBoss then
            self.onSelectBoss(boss)
        end
    end)

    -- Wing cards: the instance card tooltip, and favorites when the template has them
    local template = self.template
    local Favorites = ns.UI.InstanceFavorites
    local hasFavorites = Favorites:IsOn(template)
    self.wingList = Blocks.WingList:Create(bossScroll, bossScrollChild, bookCfg.BOSS_BTN_WIDTH,
        bookCfg.WING_BTN_HEIGHT, bookCfg.WING_BTN_GAP, function(wing)
            if self.onSelectWing then
                self.onSelectWing(wing)
            end
        end, {
            onTooltip = function(wing)
                ns.UI.InstanceTooltip:Fill(template, wing)
            end,
            onRightClick = hasFavorites and function(wing)
                Favorites:Toggle(template, wing)
            end or nil,
            isMarked = hasFavorites and function(wing)
                return Favorites:IsFavorite(template, wing)
            end or nil,
        })
    self.instanceQuestList = Blocks.QuestButtonList:Create(bossScroll, bossScrollChild, bookCfg.BOSS_BTN_WIDTH + 8,
        bookCfg.BOSS_BTN_HEIGHT, function(quest)
            self:SelectQuest(quest)
        end)

    self.encounterDetail = Blocks.EncounterDetail:Create(rightPage, bookCfg.RIGHT_CONTENT_WIDTH)

    -- Sub-Container 1: Instance Overview (Framed Instance Art + Lore)
    self.overview = Blocks.OverviewPane:Create(rightPage, bookCfg.ART_FRAME_WIDTH, bookCfg.ART_FRAME_HEIGHT)
    self.overviewPane = self.overview.frame

    -- Sub-Container 2: Scrollable item drop list under the divider
    self.lootList = Blocks.LootList:Create(rightPage, bookCfg.RIGHT_CONTENT_WIDTH)
    self.detailScroll = self.lootList.scroll

    -- Sub-Container 3: Selected Quest Detail View on the Right Page
    local questDetailContainer = CreateFrame("Frame", nil, rightPage)
    questDetailContainer:SetAllPoints(rightPage)
    questDetailContainer:Hide()
    self.questDetailContainer = questDetailContainer

    self.questDetail = Blocks.QuestDetail:Create(questDetailContainer, bookCfg.RIGHT_CONTENT_WIDTH)
    -- The Quests side tab's composer, from the template's quest template
    self.quests = ns.UI.QuestPages:New(ns.Templates:Get(self.template.quests), self)

    -- Overview, Loot and Quests side tabs on the window's right edge
    self:BuildRightSideTabs(frame)

    self:RegisterUpdates(frame)
end

--- Shows an instance's wing selection page: its wings on the left, its overview on the right.
--- @param instance table an instance view with wings (InstanceAccess)
--- @param onSelectWing function `function(wing)`
--- @param searchQuery string|nil the live search; filters the wing list
function InstanceBook:SetWingContext(instance, onSelectWing, searchQuery)
    self.wingPage = true
    self.searchQuery = searchQuery or ""
    self.onSelectWing = onSelectWing
    self.currentInstance = instance
    self.selectedBoss = nil
    self.selectedQuest = nil
    self.activeRightTab = "overview"
    self.detailScroll:SetVerticalScroll(0)
    self.bossScroll:SetVerticalScroll(0)
    self:RefreshLeftPage()
    self:UpdateSideTabs()
    self:RefreshRightPage()
end

--- Sets the active instance and optional selected boss, then refreshes both pages.
--- @param instance table
--- @param boss table|nil
--- @param searchQuery string|nil
--- @param preserveRightTab boolean|nil
function InstanceBook:SetContext(instance, boss, searchQuery, preserveRightTab)
    self.wingPage = false
    self.currentInstance = instance
    self.selectedBoss = boss
    self.selectedQuest = nil
    self.suppressSearchAutoBoss = (preserveRightTab == true and boss == nil)
    if not preserveRightTab then
        self.activeRightTab = boss and "loot" or "overview"
    elseif boss then
        self.activeRightTab = "loot"
    end
    if searchQuery ~= nil then
        self.searchQuery = searchQuery
    end
    self.detailScroll:SetVerticalScroll(0)
    self.bossScroll:SetVerticalScroll(0)
    self:RefreshLeftPage()
    if self.selectedBoss then
        self.activeRightTab = "loot"
    end
    self:UpdateSideTabs()
    self:RefreshRightPage()
end

--- Updates the search query filter for the left page.
--- @param queryText string
function InstanceBook:SetSearchQuery(queryText)
    self.searchQuery = queryText or ""
    self.suppressSearchAutoBoss = false
    if self.frame and self.frame:IsShown() then
        self.bossScroll:SetVerticalScroll(0)
        self:RefreshLeftPage()
        if self.selectedBoss then
            self.activeRightTab = "loot"
        end
        self:UpdateSideTabs()
        self:RefreshRightPage()
    end
end

--- Updates only the selected boss (or `nil` for the overview or the whole instance's loot) and refreshes.
--- @param boss table|nil
function InstanceBook:SetSelectedBoss(boss)
    self.selectedBoss = boss
    if boss then
        self.activeRightTab = "loot"
        self.suppressSearchAutoBoss = false
    else
        self.suppressSearchAutoBoss = true
    end
    self.detailScroll:SetVerticalScroll(0)
    self:RefreshLeftPage()
    self:UpdateSideTabs()
    self:RefreshRightPage()
end

--- Selects a quest on the Quests side tab and shows it on the right page.
function InstanceBook:SelectQuest(quest)
    self.selectedQuest = quest
    self:RefreshLeftPage()
    self:RefreshRightPage()
end

--- The encounter sections the left page last drew: `{ { encounters, label } }`.
function InstanceBook:ShownEncounterSections()
    return self.shownEncounterSections or {}
end

--- The open instance's quest rows by section, as the Quests side tab lists them (QuestPages:Rows).
function InstanceBook:QuestRows()
    if not self.currentInstance then
        return {}
    end
    return self.quests:Rows(self.quests:Lists(self.currentInstance), self.selectedQuest)
end

function InstanceBook:Show()
    if self.frame then
        self.frame:Show()
    end
end

function InstanceBook:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.InstanceBook = InstanceBook
