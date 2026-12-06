-- ============================================================================
-- Adventure Journal - Core/Templates/Quest.lua
-- The quest template: the quests of one owner (a dungeon or a raid) as rows
-- on a book's left page, with the chosen quest's details
-- on the right. It holds the left page's sections, the details' parts in
-- order, the slots with their placeholders, and all the quest text; the
-- host's own words (its empty list) stay in the host's template.
-- Its check (Templates:AddCheck) covers the sections and the details' parts.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local pairs = pairs
local tostring = tostring

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
-- Template Definition
ns.Templates:Extend("base", "quest", {
    -- The left page's sections, in order. "attunement": the quests the owner's attunement lists (a raid's way in);
    -- "faction": the owner's other quests, `faction` "player" (the player's faction and both-faction quests) or
    -- "other". `label`: a header's text key; `setting`: the host's setting (its saved key in the host's
    -- settings namespace) that shows the section.
    questSections = {
        { kind = "attunement", label = "attunement" },
        { kind = "faction", faction = "player" },
        { kind = "faction", faction = "other", setting = "showOtherFactions", dividerBefore = true },
    },

    -- A quest's page, top to bottom (a questline's step too); each is a `quest.<name>` slot
    detailSections = { "unlocks", "objectives", "source", "turnin", "requirements", "rewards" },

    -- Fields the page shows and what shows when one is missing (false: nothing). Display overrides target these.
    slots = {
        ["quest.title"] = { field = "name", placeholder = "Unknown Quest" },
        ["quest.unlocks"] = { placeholder = false },
        ["quest.objectives"] = { field = "objective", placeholder = "No objective description available." },
        ["quest.source"] = { placeholder = "Unknown" },
        ["quest.turnin"] = { placeholder = false },
        ["quest.requirements"] = { placeholder = false },
        ["quest.rewards"] = { field = "rewardItemIDs", placeholder = false },
    },

    text = {
        attunement = "Attunement",
        itemDrop = "Item Drop",
        questline = "Questline",
        step = "Step %d: %s",
        unlocks = "Unlocks",
        unlocksItem = "Rewards the %s, which opens %s.",
        unlocksPlace = "Opens %s.",
        objectives = "Objectives",
        questLogTitle = "Show on Map",
        questLogHint = "<Left-click to open the map and quest log to this quest>",
        source = "Quest Source",
        giverAt = "%s, %s",
        droppedBy = "dropped by %s",
        classTrainer = "Class Trainer",
        classTrainerHint = "Any trainer of the quest's class.",
        turnin = "Turn-In",
        -- "%s": the instance's name; the Unknown forms when no instance is on record
        sourceInside = "Source item is located inside %s.",
        sourceInsideUnknown = "Source item is located inside an instance.",
        turninInside = "Turn-in is located inside %s.",
        turninInsideUnknown = "Turn-in is located inside an instance.",
        noCoords = "Location coordinates unavailable.",
        pinTarget = "Quest Location",
        requirements = "Requirements",
        requiresLevel = "Requires Level %s",
        requiresReputation = "%s with %s",
        requiresReputationAtMost = "%s or lower with %s",
        factionFallback = "Faction #%s",
        rewards = "Rewards",
        experience = "• Experience: %s XP",
        rewardChoice = "You will be able to choose one of these rewards:",
        rewardReceive = "You will receive:",
        rewardSpells = "You will learn:",
        spellFallback = "Spell #%s",
    },
})

-- Template Check: every left-page section has a kind, every part of the details a slot
ns.Templates:AddCheck("quest", function(template, problem)
    for i, section in pairs(template.questSections or {}) do
        if not section.kind then
            problem("quest section " .. i .. " has no kind")
        end
    end
    for _, section in pairs(template.detailSections or {}) do
        if not (template.slots and template.slots["quest." .. section]) then
            problem("detail section " .. tostring(section) .. " has no slot")
        end
    end
end)

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Registered with ns.Templates)
