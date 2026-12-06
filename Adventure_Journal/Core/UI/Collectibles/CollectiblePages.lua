-- ============================================================================
-- Adventure Journal - Core/UI/Collectibles/CollectiblePages.lua
-- Composes a collectible's page for a source other than a quest, for the
-- quest page block (QuestDetail) to draw: a drop's lead (the boss or creature
-- with its portrait, a link to its page on its dungeon's or raid's tab; else
-- the dungeon, with its level and place), its Location row (who drops it and
-- where, with Pin to Map at the dungeon's entrance or the creature's spot)
-- and its Loot (the item, in the quest page's reward buttons), so a drop
-- reads like a quest; a vendor's page (the vendor, where they stand, the
-- other vendors, what the item takes, the item); a Blizzard Shop item's page
-- (its pack, the item); the header search's filter
-- for a collection; and whether the other faction's collectibles are listed,
-- for the list and the book. Text from the collectibles template; data from
-- CollectibleAccess and ItemAccess.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local setmetatable = setmetatable
local concat = table.concat

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectiblePages = {}
CollectiblePages.__index = CollectiblePages

--- A composer for `template` (the collectibles template).
function CollectiblePages:New(template)
    return setmetatable({ template = template }, CollectiblePages)
end

--- The template's text for `key`.
function CollectiblePages:T(key, ...)
    return ns.Templates:Text(self.template, key, ...)
end

--- Whether the other faction's collectibles are listed (the Show Other Faction's Collectibles setting).
function CollectiblePages:ShowsOtherFaction()
    return ns.Settings:Get(self.template.settings, "showOtherFactions") == true
end

--- The header search's filter for `collection`'s collectibles, `match(view)`; nil while `query` is empty. A
--- collectible answers to its collection's name and collectible title ("Mounts", "Mount") and its source's name
--- ("Vendor") too.
function CollectiblePages:Matcher(collection, query)
    if ns.Search:Parse(query).isEmpty then
        return nil
    end
    local collectionName = collection.name
    local collectibleTitle = collection.collectibleTitle and self:T(collection.collectibleTitle)
    return function(view)
        local source = self.template.sources[view.source]
        return ns.Data.CollectibleAccess:Matches(view, query, { collectionName, collectibleTitle,
            source and self:T(source.label) })
    end
end

--- The Pin to Map button's words.
function CollectiblePages:PinText()
    return { title = self:T("pinTitle"), coords = self:T("pinCoords"), hint = self:T("pinHint"),
        unavailable = self:T("pinUnavailable"), target = self:T("pinTarget") }
end

--- The Loot section: the item, as a quest's rewards show theirs (RewardGrid's view), captioned "To learn:" for a
--- collection that's `learned`, else "To collect:".
function CollectiblePages:LootSection(itemID, collection)
    local item = ns.Data.ItemAccess:GetItem(itemID)
    local caption = self:T(collection and collection.learned and "toLearn" or "toCollect")
    return { kind = "rewards", header = self:T("loot"), caption = caption,
        loading = self:T("loading"),
        items = { { itemID = itemID, name = item.name or self:T("unnamedItem", itemID), link = item.link,
            texture = item.texture,
            quality = item.quality, typeOrSlotLabel = item.typeOrSlotLabel, isLoaded = item.name ~= nil } } }
end

--- A boss's lead link: opens its page on the Dungeons or Raids tab (Links), only while that tab is on. `{ onClick,
--- tooltip, hint }`, or nil.
function CollectiblePages:BossLink(where)
    local Links = ns.Links
    if not (where.encounterKey and where.instanceKey and Links:CanOpenInstance(where.instanceKey)) then
        return nil
    end
    return {
        onClick = function()
            Links:OpenEncounter(where.instanceKey, where.encounterKey)
        end,
        tooltip = where.who, hint = self:T("openBoss"),
    }
end

--- A dungeon or raid quest's lead link: opens its dungeon or raid (or wing) on its tab (Links), only while that
--- tab is on. `{ onClick, tooltip, hint }`, or nil (no instance, or its tab off).
function CollectiblePages:InstanceLink(instanceKey)
    local Links = ns.Links
    if not (instanceKey and Links:CanOpenInstance(instanceKey)) then
        return nil
    end
    local instance = ns.Data.InstanceAccess:GetInstance(instanceKey)
    return {
        onClick = function()
            Links:OpenInstance(instanceKey)
        end,
        tooltip = instance.fullName or instance.name, hint = self:T("openInstance"),
    }
end

--- A reputation line: "Exalted with the League of Arathor", red when the player's standing doesn't meet it (a
--- standing the game doesn't report leaves it plain).
function CollectiblePages:ReputationLine(reputation)
    local GameApi = ns.GameApi
    local factionName = GameApi:GetFactionName(reputation.factionID)
        or self:T("factionFallback", tostring(reputation.factionID))
    local index = GameApi:GetStandingAt(reputation.min)
    local text = self:T("requiresStanding", GameApi:GetStandingName(index) or "", factionName)
    local standing = GameApi:GetStanding(reputation.factionID)
    if standing and standing < index then
        text = ns.UI.Styles:Colorize(text, "UNUSABLE")
    end
    return text
end

--- What a vendor's item takes, as lines: "Exalted with the League of Arathor", "PvP Rank: Private". A racial mount
--- vendor's reputation shows only to a player of another race. The game reports no PvP rank, so a rank line stays
--- plain.
function CollectiblePages:NeedLines(needs, faction)
    local GameApi, lines = ns.GameApi, {}
    if needs and needs.reputation then
        lines[#lines + 1] = self:ReputationLine(needs.reputation)
    end
    local vendorRace = needs and needs.vendorRace
    if vendorRace and GameApi:GetPlayerRace() ~= vendorRace.raceID then
        lines[#lines + 1] = self:ReputationLine(vendorRace.reputation)
    end
    if needs and needs.rank then
        local player = GameApi:GetPlayerFaction()
        local rankName = GameApi:GetPvPRankName(needs.rank, faction ~= "Both" and faction or player)
        lines[#lines + 1] = self:T("requiresRank", rankName or tostring(needs.rank))
    end
    return lines
end

--- The page for a vendor's collectible: its first vendor as the lead (portrait, name, their title and zone), a Sold
--- By row (Pin to Map at them), Also Sold By (the rest), Requirements (what the item takes) and the item under
--- Purchase ("To learn:" for a collection that's `learned`, else "To collect:").
function CollectiblePages:VendorPage(collectible, collection)
    local Feed = ns.Data.CollectibleAccess
    local first = Feed:DescribeVendor(collectible.vendors[1])
    local place = first.place or self:T("unknownPlace")
    local meta = {}
    meta[#meta + 1] = first.title
    meta[#meta + 1] = place
    local sections = { {
        kind = "giver", role = "source", header = self:T("vendorSoldBy"), body = self:T("soldIn", first.who, place),
        point = first.point, label = first.who, reason = self:T("noCoords"),
    } }
    local others = {}
    for i = 2, #collectible.vendors do
        local vendor = Feed:DescribeVendor(collectible.vendors[i])
        others[#others + 1] = self:T("vendorLine", vendor.who, vendor.place or self:T("unknownPlace"))
    end
    if #others > 0 then
        sections[#sections + 1] = { kind = "list", header = self:T("alsoSoldBy"), body = concat(others, "\n") }
    end
    local needs = self:NeedLines(collectible.needs, collectible.faction)
    if #needs > 0 then
        sections[#sections + 1] = { kind = "requirements", header = self:T("requirements"), body = concat(needs, "\n") }
    end
    local item = self:LootSection(collectible.itemID, collection)
    item.header = self:T("purchase")
    sections[#sections + 1] = item
    return { lead = { title = first.who, meta = concat(meta, self:T("metaSeparator")), portrait = first.portrait },
        sections = sections, pinText = self:PinText() }
end

--- The page for a Blizzard Shop collectible: the smallest pack that includes it as the lead ("Blizzard Shop"
--- under it), Included In (that pack and every larger one), and the item under Purchase.
function CollectiblePages:ShopPage(collectible, collection)
    local item = self:LootSection(collectible.itemID, collection)
    item.header = self:T("purchase")
    return {
        lead = { title = collectible.shopPack, meta = self:T("shopName") },
        sections = { { kind = "list", header = self:T("shopIncludedIn"),
            body = self:T("shopPackLine", collectible.shopPack) }, item },
    }
end

--- The page for a dropped collectible (`collectible.drop`; `collection`: its collection, for the Loot caption):
--- `{ lead, sections, pinText }` (QuestDetail:Render).
function CollectiblePages:DropPage(collectible, collection)
    local where = ns.Data.CollectibleAccess:DescribeDrop(collectible.drop)
    local place = where.place or self:T("unknownPlace")
    local meta = { place }
    if where.level then
        local r, g, b = ns.LevelColors:ForText(where.minLevel or 0)
        meta = { ns.UI.Styles:ColorizeRGB(self:T("level", where.level), r, g, b), place }
    end
    local body = where.who and self:T("droppedBy", where.who, place) or self:T("dropsAnywhere", place)
    return {
        lead = { title = where.who or place, meta = concat(meta, self:T("metaSeparator")), portrait = where.portrait,
            link = self:BossLink(where) },
        sections = { {
            kind = "giver", role = "source", header = self:T("location"), body = body, point = where.point,
            label = where.who or place, reason = where.inside and self:T("dropInside") or self:T("noCoords"),
        }, self:LootSection(collectible.itemID, collection) },
        pinText = self:PinText(),
    }
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.CollectiblePages = CollectiblePages
