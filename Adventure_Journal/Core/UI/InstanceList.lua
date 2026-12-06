-- ============================================================================
-- Adventure Journal - Core/UI/InstanceList.lua
-- An instance list drawn from a template: one card per instance of the
-- template's type (a CardList), in the order InstanceListOrder gives
-- (filtered, sorted and grouped by the player's settings). Redraws on level
-- up, on setting changes, and when loaded item names change what a search
-- matches. Lists with favorites (InstanceFavorites): right-click a card to
-- add or remove it; favorites get a star, and favorite instances and wings
-- are copied into a Favorites group above the rest while the template's
-- `showFavoritesGroup` setting is on.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local concat = table.concat
local C_Timer = C_Timer
local setmetatable = setmetatable

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Blocks = ns.UI.Blocks

-- The template's settings the list reads, and so redraws on: true for those only the list reads (the open book
-- leaves them out), false for those the book reads too. The template's list group setting is list-only too.
local LIST_SETTINGS = {
    listSort = true, listLayout = true, showFavoritesGroup = true,
    showBossLevel = false, showBossDifficultyColor = false, favorites = false,
}

--- The zone part of an instance's location ("Moonbrook, Westfall" -> "Westfall").
local function zoneOf(location)
    if not location then
        return nil
    end
    return location:match(",%s*([^,]+)$") or location
end


-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local InstanceList = {}
InstanceList.__index = InstanceList

--- A list for instances drawn from `template` (a registered template). Call Init to build it.
function InstanceList:New(template)
    return setmetatable({ template = template, searchQuery = "" }, InstanceList)
end

--- One of the list's settings, by its saved key in the template's settings namespace (`template.settings`).
function InstanceList:Setting(key)
    return ns.Settings:Get(self.template.settings, key)
end

--- Whether a list for `template` reads `key` (in the template's settings), and whether only the list reads it
--- (the book's Updates asks, to leave those out).
--- @return boolean reads, boolean listOnly
function InstanceList:ReadsSetting(template, key)
    local grouping = template.listGroups
    if grouping and key == grouping.setting then
        return true, true
    end
    local listOnly = LIST_SETTINGS[key]
    return listOnly ~= nil, listOnly == true
end

--- Builds the list inside `parent`.
--- @param parent Frame
--- @param onSelectInstance function `function(instance)`
function InstanceList:Init(parent, onSelectInstance)
    if self.frame then
        return
    end
    self.onSelectInstance = onSelectInstance
    local template = self.template
    local Favorites = ns.UI.InstanceFavorites
    local hasFavorites = Favorites:IsOn(template)
    self.cards = Blocks.CardList:Create(parent, {
        geometry = template.layout.list,
        layouts = template.layout.list.LAYOUTS,
        onSelect = function(instance)
            if self.onSelectInstance then
                self.onSelectInstance(instance)
            end
        end,
        onTooltip = function(view)
            ns.UI.InstanceTooltip:Fill(template, view)
        end,
        onRightClick = hasFavorites and function(view)
            Favorites:Toggle(template, view)
        end or nil,
        isMarked = hasFavorites and function(view)
            return Favorites:IsFavorite(template, view)
        end or nil,
        -- A favorite wing in the Favorites section shows its instance's name too ("Stratholme: Main Gate")
        nameFor = function(view)
            return view.isWing and view.fullName or view.name
        end,
    })
    local frame = self.cards.frame
    self.frame = frame
    frame:SetScript("OnShow", function()
        self:Refresh()
    end)

    self.settingsListener = ns.Settings:AddChangeListener(function(moduleKey, key)
        if moduleKey == template.settings and self:ReadsSetting(template, key) and self.frame
                and self.frame:IsShown() then
            self:Refresh()
        end
    end)

    frame:RegisterEvent("PLAYER_LEVEL_UP")
    frame:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LEVEL_UP" and self.frame:IsShown() then
            self:Refresh()
        end
    end)

    -- Loaded item names can change which instances a search matches; loads close together refresh once
    local refreshTimer
    self.loadListener = function()
        if refreshTimer or not (self.frame and self.frame:IsShown() and self.searchQuery ~= "") then
            return
        end
        refreshTimer = C_Timer.NewTimer(0.08, function()
            refreshTimer = nil
            if self.frame and self.frame:IsShown() then
                self:Refresh()
            end
        end)
    end
    ns.Data.StoreAccess:AddLoadListener(self.loadListener)
end

--- Updates the active search filter and re-renders the list.
--- @param queryText string
function InstanceList:SetSearchQuery(queryText)
    self.searchQuery = queryText or ""
    if self.frame and self.frame:IsShown() then
        self:Refresh()
    end
end

--- Rebuilds the list in the player's sort order and layout.
function InstanceList:Refresh()
    if not self.frame then
        return
    end
    local listCfg = self.template.layout.list
    local showLevel = self:Setting("showBossLevel") == true
    local showColor = self:Setting("showBossDifficultyColor") == true
    local layoutKey = self:Setting("listLayout")
    if not listCfg.LAYOUTS[layoutKey] then
        layoutKey = listCfg.DEFAULT_LAYOUT
    end
    local Order = ns.UI.InstanceListOrder
    local instances = Order:Filtered(self.template.instanceType, self.searchQuery, self:Setting("listSort"))
    local grouping = self.template.listGroups
    local listGroups = Order:Grouped(self.template, instances, grouping and self:Setting(grouping.setting) == true)
    listGroups = self:WithFavoritesGroup(listGroups, instances)

    self.cards:Render(listGroups, layoutKey, function(instance, layout)
        local info = {}
        if self.template.listInfo == "size" then
            info[#info + 1] = instance.maxPlayers and ns.Templates:Text(self.template, "size", instance.maxPlayers)
                or nil
        elseif showLevel then
            local level = ns.Templates:Text(self.template, "level", instance.level or "")
            if showColor then
                level = ns.UI.Styles:ColorizeRGB(level, Blocks.LevelTag:InstanceColor(instance))
            end
            info[#info + 1] = level
        end
        -- The small centered cards show only the first part; the others add the zone
        if not layout.centered then
            info[#info + 1] = zoneOf(instance.location)
        end
        return concat(info, ns.Templates:Text(self.template, "cardSeparator"))
    end, listCfg.MISSING_ART_ICON, function(instance)
        local crop = ns.Templates.Resolver:Slot(self.template, "card.crop", instance, "InstanceStore", instance.key)
        return crop and crop.centerV
    end)
end

--- `listGroups` with the favorites among `instances` and their wings (in list order, each favorite wing after its
--- instance's place) copied into a Favorites list group on top, and the rest under one titled list group, when the list
--- has favorites, its Favorites list group setting is on, and any favorite is listed (the search can hide them all).
--- Otherwise `listGroups` unchanged.
function InstanceList:WithFavoritesGroup(listGroups, instances)
    local template = self.template
    local Favorites = ns.UI.InstanceFavorites
    if not (Favorites:IsOn(template) and self:Setting("showFavoritesGroup") == true) then
        return listGroups
    end
    local favorites = {}
    for _, instance in ipairs(instances) do
        if Favorites:IsFavorite(template, instance) then
            favorites[#favorites + 1] = instance
        end
        if instance.wingCount and instance.wingCount > 0 then
            for _, wing in ipairs(ns.Data.InstanceAccess:GetWings(instance)) do
                if Favorites:IsFavorite(template, wing) then
                    favorites[#favorites + 1] = wing
                end
            end
        end
    end
    if #favorites == 0 then
        return listGroups
    end
    local T = ns.Templates
    local result = { { title = T:Text(self.template, "favoritesHeader"), entries = favorites } }
    -- A list without its own groups gets one titled list group for everything; grouped lists keep their headers
    if #listGroups == 1 and not listGroups[1].title then
        result[2] = { title = T:Text(self.template, "allHeader"), entries = listGroups[1].entries }
    else
        for _, listGroup in ipairs(listGroups) do
            result[#result + 1] = listGroup
        end
    end
    return result
end

--- Every instance of the list, ignoring the search box, in the player's sort order and the list's list groups
--- (InstanceListOrder:Grouped): `{ { title, entries } }`.
function InstanceList:AllGrouped()
    local Order = ns.UI.InstanceListOrder
    local instances = Order:Filtered(self.template.instanceType, "", self:Setting("listSort"))
    local grouping = self.template.listGroups
    return Order:Grouped(self.template, instances, grouping and self:Setting(grouping.setting) == true)
end

function InstanceList:Show()
    if self.frame then
        self.frame:Show()
        self:Refresh()
    end
end

function InstanceList:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.InstanceList = InstanceList
