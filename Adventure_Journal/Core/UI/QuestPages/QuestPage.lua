-- ============================================================================
-- Adventure Journal - Core/UI/QuestPages/QuestPage.lua
-- The quest page's model for QuestDetail: a single quest's sections, or a
-- questline's steps with theirs, in the template's order (`detailSections`).
-- Map pins come from the givers' data: a giver inside an instance has none.
--   page:    { questID, pinText, sections } or { questID, pinText, steps }
--   step:    { id, title, level, levelText, isCompleted, isActive, sections }
--   section: { kind = "objectives", header, body }
--            { kind = "giver", role = "source" | "turnin", header, body, point, label, reason }
--            { kind = "requirements", header, body }
--            { kind = "unlocks", header, body }
--            { kind = "rewards", header, xpText, items, caption, spells, spellCaption, loading }
--   rewards: items `{ itemID, name, link, texture, quality, typeOrSlotLabel, isLoaded }`,
--            spells `{ spellID, name, icon, isLoaded }` (RewardGrid)
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local tostring = tostring
local concat = table.concat

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Feed = ns.Data.QuestAccess
local QuestPages = ns.UI.QuestPages

--- The class a quest is for, as the game names it, or nil.
local function className(quest)
    local class = quest.classes and quest.classes[1]
    if not class then
        return nil
    end
    return ns.GameApi:GetClassName(class)
end

--- An item reward's view for RewardGrid (`page`, the composer, words a name the client hasn't loaded).
local function itemReward(page, itemID)
    local item = ns.Data.ItemAccess:GetItem(itemID)
    return { itemID = itemID, name = item.name or page:T("unnamedItem", itemID), link = item.link,
        texture = item.texture, quality = item.quality, typeOrSlotLabel = item.typeOrSlotLabel,
        isLoaded = item.name ~= nil }
end

--- A giver row's pin: the giver's map point unless it's inside an instance, and why there's none.
local function pin(giver, insideReason, noneReason)
    if giver and giver.inside then
        return nil, insideReason
    end
    return giver and giver.point, noneReason
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------

--- The Quest Source row's text: where it starts. On a single quest's page, an item with no place of its own
--- names the owner's place.
function QuestPages:SourceText(quest, owner, isStep)
    local parts = quest.pickup
    local place = not isStep and quest.giver and quest.giver.kind == "item" and self:StartPlace(quest, owner)
    if parts and parts.name and not (parts.where or parts.droppedBy) and place and place ~= "" then
        parts = { name = parts.name, where = place }
    end
    return self:WordedSlot("quest.source", quest, parts)
end

--- The Turn-In row's text and giver. With no turn-in recorded, the quest is turned in where it started (an
--- item giver has no place to turn in).
function QuestPages:TurnIn(quest)
    local text = self:WordedSlot("quest.turnin", quest, quest.turnin)
    if text then
        return text, quest.turninGiver
    end
    local giver = quest.giver
    return self:GiverWords(quest.pickup) or self:WordedSlot("quest.source", quest, nil),
        giver and giver.kind ~= "item" and giver or nil
end

--- `text` in the unmet-requirement red when `unmet` (the player's standing falls short), else as it is.
local function marked(text, unmet)
    if not unmet then
        return text
    end
    return ns.UI.Styles:Colorize(text, "UNUSABLE")
end

--- The quest's reputation requirements as lines: "Friendly with Bloodsail Buccaneers", "Hostile or lower with ...";
--- a line the player's standing doesn't meet is red (a standing the game doesn't report leaves it plain).
function QuestPages:ReputationLines(quest)
    local GameApi, lines = ns.GameApi, {}
    for _, need in ipairs(quest.reputation or {}) do
        local faction = GameApi:GetFactionName(need.factionID) or self:T("factionFallback", tostring(need.factionID))
        local standing = GameApi:GetStanding(need.factionID)
        if need.min then
            local index = GameApi:GetStandingAt(need.min)
            lines[#lines + 1] = marked(self:T("requiresReputation", GameApi:GetStandingName(index) or "", faction),
                standing ~= nil and standing < index)
        end
        if need.max then
            local index = GameApi:GetStandingAt(need.max)
            lines[#lines + 1] = marked(self:T("requiresReputationAtMost", GameApi:GetStandingName(index) or "",
                faction), standing ~= nil and standing > index)
        end
    end
    return lines
end

--- One detail section by name, or nil when it has nothing to show (or its slot is hidden). On a questline's step
--- (`isStep`) a missing source or turn-in is left out, and requirements list only the level.
function QuestPages:Section(name, quest, owner, isStep)
    local value, hidden = self:Slot("quest." .. name, quest)
    if hidden then
        return nil
    end
    if name == "unlocks" then
        local lines = {}
        for _, opens in ipairs(Feed:GetUnlocks(quest.id)) do
            local place = ns.Data.InstanceAccess:GetInstance(opens.key)
            local placeName = place and (place.fullName or place.name) or tostring(opens.key)
            local itemName = opens.itemID and (ns.Data.ItemAccess:GetItem(opens.itemID).name
                or self:T("unnamedItem", opens.itemID))
            lines[#lines + 1] = itemName and self:T("unlocksItem", itemName, placeName)
                or self:T("unlocksPlace", placeName)
        end
        return #lines > 0 and { kind = "unlocks", header = self:T("unlocks"), body = concat(lines, "\n") }
            or nil
    elseif name == "objectives" then
        local inLog = quest.id and Feed:IsQuestActive(quest.id)
        return { kind = "objectives", header = self:T("objectives"), body = value,
            logQuestID = inLog and quest.id or nil,
            logText = inLog and { title = self:T("questLogTitle"), hint = self:T("questLogHint") } or nil }
    elseif (name == "source" or name == "turnin") and quest.classTrainer and not isStep then
        return { kind = "giver", role = name, header = self:T(name), body = self:T("classTrainer"),
            label = self:T("classTrainer"), reason = self:T("classTrainerHint") }
    elseif name == "source" then
        if isStep and not quest.pickup then
            return nil
        end
        local instanceName = quest.giver and quest.giver.instanceName
        local inside = instanceName and self:T("sourceInside", instanceName) or self:T("sourceInsideUnknown")
        local point, reason = pin(quest.giver, inside, self:T("noCoords"))
        return { kind = "giver", role = "source", header = self:T("source"),
            body = self:SourceText(quest, owner, isStep), point = point,
            label = quest.giver and quest.giver.name or self:T("source"), reason = reason }
    elseif name == "turnin" then
        if isStep and not (quest.turnin or quest.pickup) then
            return nil
        end
        local text, giver = self:TurnIn(quest)
        local instanceName = giver and giver.instanceName
        local inside = instanceName and self:T("turninInside", instanceName) or self:T("turninInsideUnknown")
        local point, reason = pin(giver, inside, self:T("noCoords"))
        return { kind = "giver", role = "turnin", header = self:T("turnin"), body = text, point = point,
            label = text, reason = reason }
    elseif name == "requirements" then
        local parts = {}
        if quest.requiredLevel and quest.requiredLevel > 0 then
            parts[#parts + 1] = self:T("requiresLevel", tostring(quest.requiredLevel))
        end
        if not isStep then
            local factionName = self.template.factionNames[quest.faction]
            if factionName then
                parts[#parts + 1] = self:T(factionName)
            end
            parts[#parts + 1] = className(quest)
        end
        for _, line in ipairs(self:ReputationLines(quest)) do
            parts[#parts + 1] = line
        end
        return #parts > 0 and { kind = "requirements", header = self:T("requirements"),
            body = concat(parts, self:T("metaSeparator")) } or nil
    elseif name == "rewards" then
        local xp, items, spells = quest.xp, value, quest.rewardSpellIDs
        local hasXP, hasItems, hasSpells = xp and xp > 0, items and #items > 0, spells and #spells > 0
        if not (hasXP or hasItems or hasSpells) then
            return nil
        end
        local itemRewards, spellRewards = {}, {}
        for i, itemID in ipairs(hasItems and items or {}) do
            itemRewards[i] = itemReward(self, itemID)
        end
        for i, spellID in ipairs(hasSpells and spells or {}) do
            local spellName, icon = ns.GameApi:GetSpellInfo(spellID)
            spellRewards[i] = { spellID = spellID, name = spellName or self:T("spellFallback", tostring(spellID)),
                icon = icon, isLoaded = spellName ~= nil }
        end
        return { kind = "rewards", header = self:T("rewards"),
            xpText = hasXP and self:T("experience", tostring(xp)) or nil, items = hasItems and itemRewards or nil,
            spells = hasSpells and spellRewards or nil, spellCaption = self:T("rewardSpells"),
            caption = quest.rewardChoice == true and self:T("rewardChoice") or self:T("rewardReceive"),
            loading = self:T("loading") }
    end
end

--- The quest's sections in the template's order.
function QuestPages:Sections(quest, owner, isStep)
    local sections = {}
    for _, name in ipairs(self.template.detailSections) do
        sections[#sections + 1] = self:Section(name, quest, owner, isStep)
    end
    return sections
end

--- The quest page for `quest` in `owner`: its questline's steps (QuestPages:Questline), else its own sections.
function QuestPages:Page(quest, owner)
    local page = { questID = quest.id, pinText = {
        title = self:T("pinTitle"), coords = self:T("pinCoords"), hint = self:T("pinHint"),
        unavailable = self:T("pinUnavailable"), target = self:T("pinTarget"),
    } }
    local questline = self:Questline(quest, owner)
    if not (questline and #questline > 1) then
        page.sections = self:Sections(quest, owner, false)
        return page
    end
    page.steps = {}
    -- While the host hides the other faction's quests, so does its questlines' steps (the rest number on)
    local faction = ns.GameApi:GetPlayerFaction()
    local showOther = self.host:Setting("showOtherFactions") == true
    for _, step in ipairs(questline) do
        local stepQuest = step.quest
        local isOther = stepQuest.faction ~= "Both" and stepQuest.faction ~= faction
        if showOther or not isOther then
            self:AddStep(page, step, owner)
        end
    end
    return page
end

--- Adds questline step `step` (QuestAccess:GetQuestline's) to `page.steps`, numbered by its place there.
function QuestPages:AddStep(page, step, owner)
    local stepQuest = step.quest
    local level, levelText = self:Level(stepQuest)
    local i = #page.steps + 1
    page.steps[i] = {
        id = step.id, title = self:T("step", i, self:Slot("quest.title", stepQuest)),
        level = level, levelText = levelText,
        isCompleted = step.isCompleted, isActive = step.isActive or Feed:IsQuestActive(step.id),
        sections = self:Sections(stepQuest, owner, true),
    }
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.QuestPages)
