-- ============================================================================
-- Adventure Journal - Core/UI/Collectibles/CollectiblesSections.lua
-- The sections of a collection's page (CollectiblesBook), in the template's
-- `sections` order: the collectibles for both factions, with no header; the
-- player's faction's under its name; the other faction's under theirs while
-- the Show Other Faction's Collectibles setting is on; owned ones under
-- Collected, their icons checked. A collection with its own `sections`
-- (Transmog) puts the ones the player can get under the section of their
-- equip slot instead.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local pairs = pairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectiblesBook = ns.UI.CollectiblesBook

--- The name of the faction that isn't `faction` (one of the template's `factionNames`), as a text key.
function CollectiblesBook:OtherFactionName(faction)
    for name, key in pairs(self.template.factionNames) do
        if name ~= faction then
            return key
        end
    end
end

--- The page's sections, in the template's `sections` order: `{ header, items }`. The collectibles for both
--- factions ("both", no header); the player's faction's ("player", under its name); the other faction's ("other",
--- under theirs) while they're listed; owned ones ("collected", under its title). A collection with its own
--- `sections` (Transmog, by slot) shows those, filled with both factions' and the player's faction's, in place of
--- "both" and "player".
function CollectiblesBook:Sections()
    local faction = ns.GameApi:GetPlayerFaction()
    local showOther = self.pages:ShowsOtherFaction()
    local slotSections = self:SlotSections()
    local byKey = {
        both = { items = {} },
        player = { header = self:T(self.template.factionNames[faction]), items = {} },
        other = { header = self:T(self:OtherFactionName(faction)), items = {} },
        collected = { items = {} },
    }
    for _, def in ipairs(self.template.sections) do
        if def.title then
            byKey[def.key].header = self:T(def.title)
        end
    end
    for _, collectible in ipairs(self.collectibles) do
        local section
        if collectible.isOtherFaction then
            section = showOther and (collectible.isOwned and byKey.collected or byKey.other) or nil
        elseif collectible.isOwned then
            section = byKey.collected
        elseif slotSections then
            section = self:SlotSectionOf(slotSections, collectible)
        else
            section = collectible.faction == "Both" and byKey.both or byKey.player
        end
        if section then
            section.items[#section.items + 1] = collectible
        end
    end
    local sections, slotsAdded = {}, false
    for _, def in ipairs(self.template.sections) do
        if slotSections and (def.key == "both" or def.key == "player") then
            if not slotsAdded then
                for _, slotSection in ipairs(slotSections) do
                    sections[#sections + 1] = slotSection.section
                end
                slotsAdded = true
            end
        else
            sections[#sections + 1] = byKey[def.key]
        end
    end
    return sections
end

--- The open collection's slot sections, each with an empty section (`{ header, items }`) to fill; nil for a
--- collection without.
function CollectiblesBook:SlotSections()
    if not self.collection.sections then
        return nil
    end
    local sections = {}
    for i, section in ipairs(self.collection.sections) do
        sections[i] = { slots = section.slots, section = { header = self:T(section.title), items = {} } }
    end
    return sections
end

--- The slot section `collectible` goes in: the first whose slots hold its equip slot, else the last (the rest).
function CollectiblesBook:SlotSectionOf(slotSections, collectible)
    for _, slotSection in ipairs(slotSections) do
        for _, slot in ipairs(slotSection.slots or {}) do
            if slot == collectible.equipLoc then
                return slotSection.section
            end
        end
    end
    return slotSections[#slotSections].section
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.CollectiblesBook)
