-- ============================================================================
-- Adventure Journal - Core/UI/Collectibles/CollectiblesList.lua
-- The Collectibles tab's list: one card per collection (a CardList),
-- in the template's order and the player's list layout, each with how many
-- of its collectibles the player owns (CollectibleAccess). A collection under
-- construction shows disabled. Redraws on show and when the layout changes.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local select = select
local setmetatable = setmetatable
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Blocks = ns.UI.Blocks
local Styles = ns.UI.Styles

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectiblesList = {}
CollectiblesList.__index = CollectiblesList

--- A list of the collections in `template` (a registered collectibles template). Call Init to build it.
function CollectiblesList:New(template)
    return setmetatable({ template = template, query = "", pages = ns.UI.CollectiblePages:New(template) },
        CollectiblesList)
end

--- The template's text for `key`.
function CollectiblesList:T(key, ...)
    return ns.Templates:Text(self.template, key, ...)
end

--- The collections in their list groups: those without a list group first, with no header; then each of the
--- template's list groups under its title (an empty one left out). `withOther`: the other faction's collectibles
--- are listed.
function CollectiblesList:ListGroups(withOther)
    local first, byGroup = { entries = {} }, {}
    local groups = { first }
    for _, def in ipairs(self.template.listGroups or {}) do
        byGroup[def.key] = { title = self:T(def.title), entries = {} }
        groups[#groups + 1] = byGroup[def.key]
    end
    for _, collection in ipairs(self:Collections()) do
        -- While searching, a collection with no matches (or under construction) is left out
        collection.match = self.pages:Matcher(collection, self.query)
        local shown = not collection.match or (not collection.underConstruction
            and select(2, ns.Data.CollectibleAccess:GetCounts(collection.key, withOther, collection.match)) > 0)
        if shown then
            local group = (collection.listGroup and byGroup[collection.listGroup]) or first
            group.entries[#group.entries + 1] = collection
        end
    end
    return groups
end

--- The collections, in list order: `{ key, name, collectibleTitle, about, listGroup, learned, sections, picture,
--- icon, elite, total, underConstruction }` (`collectibleTitle`: its text key; `about`: its description;
--- `sections`: its own, by equip slot; `elite`: the elite dragon around its icon; `total`: how many there will be,
--- known ahead).
--- `picture` is the collection's card art (`{ atlas, mode }`); a collection without one shows the missing-art
--- question mark.
function CollectiblesList:Collections()
    local collections = {}
    for _, def in ipairs(self.template.collections) do
        collections[#collections + 1] = { key = def.key, name = self:T(def.title),
            collectibleTitle = def.collectibleTitle,
            about = def.about and self:T(def.about), listGroup = def.listGroup,
            learned = def.learned, sections = def.sections, picture = def.art, icon = def.icon, elite = def.elite,
            total = def.total,
            underConstruction = def.underConstruction }
    end
    return collections
end

--- Builds the list inside `parent`; `onSelect(collection)` runs when a collection's card is clicked.
--- @param parent Frame
--- @param onSelect function
function CollectiblesList:Init(parent, onSelect)
    if self.frame then
        return
    end
    local listCfg = self.template.layout.list
    self.cards = Blocks.CardList:Create(parent, {
        geometry = listCfg,
        layouts = listCfg.LAYOUTS,
        onSelect = onSelect,
        onTooltip = function(collection)
            Styles:TooltipLine(GameTooltip, collection.name, "GOLD")
            if collection.about then
                Styles:TooltipLine(GameTooltip, collection.about, "WHITE", true)
            end
            if collection.underConstruction then
                Styles:TooltipLine(GameTooltip, self:T("underConstructionHint"), "TOOLTIP_OFF")
            else
                GameTooltip:AddLine(" ")
                Styles:TooltipLine(GameTooltip, self:T("listOpen"), "TOOLTIP_HINT")
            end
        end,
        isDisabled = function(collection)
            return collection.underConstruction == true
        end,
        pictureFor = function(collection)
            return collection.picture
        end,
        iconFor = function(collection)
            return collection.icon
        end,
        eliteFor = function(collection)
            return collection.elite == true
        end,
    })
    self.frame = self.cards.frame
    self.frame:SetScript("OnShow", function()
        self:Refresh()
    end)
    self.settingsListener = ns.Settings:AddChangeListener(function(moduleKey, key)
        if moduleKey == self.template.settings and (key == "listLayout" or key == "showOtherFactions")
            and self.frame:IsVisible() then
            self:Refresh()
        end
    end)
    -- The counts follow the player's collections (out of sight, the OnShow above catches up)
    self.ownedListener = function()
        if self.frame:IsVisible() then
            self:Refresh()
        end
    end
    ns.Data.CollectibleOwned:AddChangeListener(self.ownedListener)
end

--- Draws the collections in the player's layout. A card's second line: Under Construction, else "owned / total".
function CollectiblesList:Refresh()
    if not self.frame then
        return
    end
    local listCfg = self.template.layout.list
    local layoutKey = ns.Settings:Get(self.template.settings, "listLayout")
    if not listCfg.LAYOUTS[layoutKey] then
        layoutKey = listCfg.DEFAULT_LAYOUT
    end
    local Feed, withOther = ns.Data.CollectibleAccess, self.pages:ShowsOtherFaction()
    self.cards:Render(self:ListGroups(withOther), layoutKey, function(collection)
        if collection.underConstruction then
            return self:T("underConstruction")
        end
        local owned, total = Feed:GetCounts(collection.key, withOther, collection.match)
        return self:T("ownedCount", owned, collection.total or total)
    end, listCfg.MISSING_ART_ICON)
end

--- Narrows the cards to the collections with collectibles matching `query` (the header search), their counts to the
--- matches.
function CollectiblesList:SetSearchQuery(query)
    self.query = query or ""
    if self.frame and self.frame:IsShown() then
        self:Refresh()
    end
end

function CollectiblesList:Show()
    if self.frame then
        self.frame:Show()
        self:Refresh()
    end
end

function CollectiblesList:Hide()
    if self.frame then
        self.frame:Hide()
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.CollectiblesList = CollectiblesList
