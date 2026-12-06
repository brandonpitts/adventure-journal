-- ============================================================================
-- Adventure Journal - Core/UI/QuestPages/QuestPages.lua
-- Composes a quest template ("quest" or one extending it) into models for
-- the blocks to draw: the left page's sections and rows, the selection, and
-- the chosen quest's header. QuestPage.lua adds the details. Text, sections
-- and placeholders come from the template; data from the quest feed. The
-- host is the book showing the quests: it gives the settings
-- (`host:Setting(name)`).
--   owner: what the quests belong to: an instance or wing view (name, location, instanceID, wingKey); a
--          collection's is empty (no name: a quest with no known start names no place)
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local tostring = tostring
local setmetatable = setmetatable
local concat = table.concat

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Feed = ns.Data.QuestAccess

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local QuestPages = {}
QuestPages.__index = QuestPages

--- A composer for `template` (a registered quest template) shown inside `host`.
function QuestPages:New(template, host)
    return setmetatable({ template = template, host = host }, QuestPages)
end

--- The template's text for `key`.
function QuestPages:T(key, ...)
    return ns.Templates:Text(self.template, key, ...)
end

--- A slot's value for `quest` (display overrides from QuestStore), and whether it is hidden.
function QuestPages:Slot(name, quest)
    return ns.Templates.Resolver:Slot(self.template, name, quest, "QuestStore", quest.id)
end

--- A giver's parts (QuestAccess's `pickup` or `turnin`: `{ name, where, droppedBy }`) worded from the template:
--- "Name, where", "Name, dropped by X", the name or the place alone; nil without parts.
function QuestPages:GiverWords(parts)
    if not parts then
        return nil
    end
    local place = parts.where or (parts.droppedBy and self:T("droppedBy", parts.droppedBy))
    if parts.name and place then
        return self:T("giverAt", parts.name, place)
    end
    return parts.name or place
end

--- A slot the page words from a giver's parts, with the quest's display overrides and the slot's placeholder.
function QuestPages:WordedSlot(name, quest, parts)
    return ns.Templates.Resolver:SlotValue(self.template, name, self:GiverWords(parts), "QuestStore", quest.id)
end

--- The level shown for `quest`, and its tag text ("Lv 24").
function QuestPages:Level(quest)
    local level = Feed:GetShownLevel(quest)
    return level, self:T("level", tostring(level))
end

--- The template's quest sections the host's settings leave on, in order.
function QuestPages:ShownSections()
    local shown = {}
    for _, section in ipairs(self.template.questSections) do
        if not section.setting or self.host:Setting(section.setting) == true then
            shown[#shown + 1] = section
        end
    end
    return shown
end

--- The quest filters the host's settings ask for (QuestAccess:Passes): faction ("All" when an other-faction
--- section is shown), class ("All" with Show Other Classes) and race ("All" with Show Other Races, else nil).
function QuestPages:Filters()
    local factionFilter = ns.GameApi:GetPlayerFaction() or "Both"
    for _, section in ipairs(self:ShownSections()) do
        if section.faction == "other" then
            factionFilter = "All"
        end
    end
    local classFilter = self.host:Setting("showOtherClasses") == true and "All" or ns.GameApi:GetPlayerClass()
    local raceFilter = self.host:Setting("showOtherRaces") == true and "All" or nil
    return factionFilter, classFilter, raceFilter
end

--- The owner's quests by the template's quest sections: `{ { section, quests } }` in order, sections turned off
--- by their setting left out. Returns the sections and the number of quests in them.
function QuestPages:Lists(owner)
    local playerFaction = ns.GameApi:GetPlayerFaction() or "Both"
    local factionFilter, playerClass, raceFilter = self:Filters()
    local sections = {}
    for _, section in ipairs(self:ShownSections()) do
        sections[#sections + 1] = { section = section, quests = {} }
    end
    local total, attuning = 0, {}
    for _, entry in ipairs(sections) do
        if entry.section.kind == "attunement" then
            for _, quest in ipairs(Feed:GetAttunementQuests(owner, factionFilter, playerClass, raceFilter)) do
                attuning[quest.id] = true
                entry.quests[#entry.quests + 1] = quest
                total = total + 1
            end
        end
    end
    for _, quest in ipairs(Feed:GetInstanceQuests(owner, factionFilter, playerClass, raceFilter)) do
        local mine = quest.faction == "Both" or quest.faction == playerFaction
        for _, entry in ipairs(sections) do
            if not attuning[quest.id] and entry.section.kind == "faction"
                and (entry.section.faction == "player") == mine then
                entry.quests[#entry.quests + 1] = quest
                total = total + 1
                break
            end
        end
    end
    return sections, total
end

--- The quest to show: the one with `selectedID` when it's still listed (its fresh view), else the first listed.
function QuestPages:Select(sections, selectedID)
    local first
    for _, entry in ipairs(sections) do
        for _, quest in ipairs(entry.quests) do
            if quest.id == selectedID then
                return quest
            end
            first = first or quest
        end
    end
    return first
end

--- The questline `quest` shows in `owner`, or nil: the whole one in an instance, else the one ending in the quest.
function QuestPages:Questline(quest, owner)
    if owner.instanceID then
        return Feed:GetInstanceQuestline(quest.id)
    end
    return Feed:GetQuestline(quest.id)
end

--- An instance's list rows by section, for QuestButtonList: `{ { header, dividerBefore, rows = { row } } }`
--- (`header` the section's title, or nil).
--- row: `{ quest, name, level, levelText, isQuestline, isCompleted, isActive, isSelected }`.
function QuestPages:Rows(sections, selected)
    local out = {}
    for _, entry in ipairs(sections) do
        local rows = {}
        for _, quest in ipairs(entry.quests) do
            local questline = Feed:GetInstanceQuestline(quest.id)
            local isActive = Feed:IsQuestActive(quest.id)
            for _, step in ipairs((not isActive and questline) or {}) do
                isActive = isActive or Feed:IsQuestActive(step.id)
            end
            local level, levelText = self:Level(quest)
            rows[#rows + 1] = {
                quest = quest, name = self:Slot("quest.title", quest), level = level, levelText = levelText,
                isQuestline = ((questline and #questline > 1) or quest.isQuestline) == true,
                isCompleted = Feed:IsQuestCompleted(quest.id), isActive = isActive,
                isSelected = selected ~= nil and selected.id == quest.id,
            }
        end
        out[#out + 1] = { header = entry.section.label and self:T(entry.section.label),
            dividerBefore = entry.section.dividerBefore, rows = rows }
    end
    return out
end

--- Where the quest starts, for the header: the giver's place, or the owner's for an item.
function QuestPages:StartPlace(quest, owner)
    local giver = quest.giver
    if giver and giver.kind == "item" then
        return (owner.location and owner.location ~= "") and self:T("giverAt", owner.name, owner.location)
            or owner.name
    end
    return giver and giver.where or ""
end

--- The quest page's header: `{ title, level, meta, faction }`. The meta line is "Lv N • where it starts" (the
--- owner's name when the start isn't known, nothing when neither is), then "Item Drop" for a quest started by an
--- item or object, or "Questline" for a step of a questline.
function QuestPages:Header(quest, owner)
    local level, levelText = self:Level(quest)
    local r, g, b = ns.LevelColors:ForText(level)
    local place = quest.classTrainer and self:T("classTrainer") or self:StartPlace(quest, owner)
    if place == "" then
        place = owner.name
    end
    local parts = { ns.UI.Styles:ColorizeRGB(levelText, r, g, b) }
    if place and place ~= "" then
        parts[#parts + 1] = place
    end
    if quest.giver and quest.giver.kind ~= "npc" then
        parts[#parts + 1] = self:T("itemDrop")
    elseif quest.isQuestline or self:Questline(quest, owner) then
        parts[#parts + 1] = self:T("questline")
    end
    return { title = self:Slot("quest.title", quest), meta = concat(parts, self:T("metaSeparator")),
        faction = quest.faction,
        classOnly = quest.classes and quest.classes[1] }
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.QuestPages = QuestPages
