-- ============================================================================
-- Adventure Journal - Core/UI/Collectibles/CollectiblesOverview.lua
-- A collection's page (CollectiblesBook), its collection-wide parts: the left
-- page's header (the collection's medallion and name, "owned / total" under
-- it; a click returns to the overview) and the overview on the right with no
-- row selected (the collection's description, then how many come from each
-- source and how many are collected).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Blocks = ns.UI.Blocks
local Styles = ns.UI.Styles

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectiblesBook = ns.UI.CollectiblesBook

--- Builds the left page's header on `leftPage`: clicking the collection's medallion or name returns to its overview.
function CollectiblesBook:CreateHeader(leftPage)
    self.header = Blocks.PageHeader:Create(leftPage, function()
        self:Select(nil)
    end, function(owner)
        GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
        Styles:TooltipLine(GameTooltip, self.collection.name, "GOLD")
        if self.selectedKey then
            Styles:TooltipLine(GameTooltip, self:T("headerToOverview"), "TOOLTIP_HINT")
        else
            Styles:TooltipLine(GameTooltip, self:T("headerSelected"), "TOOLTIP_OFF")
        end
        GameTooltip:Show()
    end)
end

--- Draws the left page's header: the open collection's medallion (the elite dragon when it has one), name and
--- "owned / total" (the other faction's counted only while they're listed).
function CollectiblesBook:RenderHeader()
    local collection = self.collection
    local owned, total = ns.Data.CollectibleAccess:GetCounts(collection.key, self.pages:ShowsOtherFaction())
    self.header:Set(collection, collection.name, self:T("ownedCount", owned, collection.total or total), nil)
    Blocks.Medallion:SetDragon(self.header.medallion, collection.elite and "elite" or nil)
end

--- The right page with nothing selected: the collection's name, "Collection Overview", its description, then how many
--- come from each source and how many are collected (the other faction's only while they're shown; none of these
--- while it lists nothing).
function CollectiblesBook:ShowOverview()
    local collection, Feed, withOther = self.collection, ns.Data.CollectibleAccess, self.pages:ShowsOtherFaction()
    local lines = {}
    local bySource = Feed:GetSourceCounts(collection.key, withOther)
    for _, key in ipairs(self.template.sourceOrder) do
        local source = self.template.sources[key]
        if bySource[key] then
            lines[#lines + 1] = { text = self:T(source.count, bySource[key]), marker = source.marker }
        end
    end
    lines[#lines + 1] = { text = self:T("tallyCollected", Feed:GetCounts(collection.key, withOther)), done = true }
    self.detail:SetHeader({ title = collection.name, meta = self:T("overviewMeta") })
    local sections = { { kind = "description", body = collection.about or "" } }
    if #lines > 1 then
        sections[2] = { kind = "tally", header = self:T("overviewTally"), lines = lines }
    end
    self.detail:Render({ sections = sections })
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.CollectiblesBook)
