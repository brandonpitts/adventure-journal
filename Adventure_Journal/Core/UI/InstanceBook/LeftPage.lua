-- ============================================================================
-- Adventure Journal - Core/UI/InstanceBook/LeftPage.lua
-- An instance book's left page: the header, then the boss list (sections from
-- the template), the wing list or the quest list, with the search's automatic
-- selection.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local strfind = strfind
local Blocks = ns.UI.Blocks
local InstanceAccess = ns.Data.InstanceAccess
local Search = ns.Search

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local InstanceBook = ns.UI.InstanceBook

--- The encounters of `groups` (InstanceAccess:SectionEncounters), in the template's section order.
function InstanceBook:SectionedEncounters(groups)
    local list = {}
    for _, section in ipairs(self.template.encounterSections) do
        for _, boss in ipairs(groups[section.kind] or {}) do
            list[#list + 1] = boss
        end
    end
    return list
end

--- Draws the left page: the header, then the wing list, the quest list or the boss list.
function InstanceBook:RefreshLeftPage()
    local d = self.currentInstance
    if not d or not self.frame then
        return
    end

    local showBossLevel = self:Setting("showBossLevel") == true
    local showDifficultyColor = self:Setting("showBossDifficultyColor") == true
    local showMinor = self:Setting("showMinorMonsters") == true
    local showChallenges = self:Setting("showChallenges") == true

    local Resolver = ns.Templates.Resolver
    local metaParts = {}
    for _, part in ipairs(self.template.headerMeta) do
        if part == "level" then
            local text = self:T("level", d.level or "?")
            if showDifficultyColor then
                local r, g, b = Blocks.LevelTag:InstanceColor(d)
                text = ns.UI.Styles:ColorizeRGB(text, r, g, b)
            end
            metaParts[#metaParts + 1] = text
        elseif part == "location" then
            metaParts[#metaParts + 1] = d.location or ""
        elseif part == "size" then
            local size = Resolver:Slot(self.template, "header.size", d, "InstanceStore", d.instanceID)
            metaParts[#metaParts + 1] = size and self:T("size", size) or nil
        end
    end
    local metaText = table.concat(metaParts, self:T("metaSeparator"))
    local title = Resolver:Slot(self.template, "header.title", d, "InstanceStore", d.key)
    local crest = Resolver:Slot(self.template, "header.crest", d, "InstanceStore", d.instanceID)
    self.header:Set(d, title, metaText, crest)

    self.encounterList:Hide()

    if self.wingPage then
        self:RenderWingList(d)
        return
    end
    self.wingList:Hide()

    if self.activeRightTab == "quests" then
        self.leftDivider:Show()
        self.bossScroll:Show()
        if self.noEncountersText then self.noEncountersText:Hide() end

        self:RenderInstanceQuests(d)
        return
    else
        self.leftDivider:Show()
        self.bossScroll:Show()
        self.instanceQuestList:Hide()
    end

    local q = InstanceAccess:BookQuery(d, self.searchQuery)

    local isSearching = (q ~= "")
    local groups = InstanceAccess:SectionEncounters(d, {
        match = isSearching and function(boss) return InstanceAccess:EncounterMatches(boss, q) end or nil,
        isSearching = isSearching, showMinor = showMinor, showChallenges = showChallenges,
        hideIncomplete = self:HidesIncomplete(),
    })
    -- The first shown encounter in list order, and whether the selected one is shown
    local shown = {}
    local listed = self:SectionedEncounters(groups)
    for _, boss in ipairs(listed) do
        shown[boss] = true
    end
    local firstMatchingBoss
    for _, boss in ipairs(InstanceAccess:GetEncounters(d)) do
        firstMatchingBoss = firstMatchingBoss or (shown[boss] and boss) or nil
    end
    local selectedBossMatches = self.selectedBoss ~= nil and shown[self.selectedBoss] == true

    -- Evaluate Zone Drops and search match counts before choosing a selection
    local zoneDrops = d.zoneItemIDs or {}
    local hasZoneDrops = (#zoneDrops > 0)
    if hasZoneDrops and q ~= "" then
        hasZoneDrops = strfind(self:T("zoneDropsSearch"), q, 1, true) ~= nil
            or InstanceAccess:EncounterMatches({ name = self:T("zoneDrops"), itemIDs = zoneDrops }, q)
    end

    if not self.zoneBossEntry or self.zoneBossEntry.instanceId ~= d.id then
        self.zoneBossEntry = {
            instanceId = d.id,
            itemIDs = zoneDrops,
            name = self:T("zoneDrops"),
            isZone = true,
            icon = ns.UI.Styles.ASSETS.ZONE_DROPS_ICON,
            description = self:T("zoneDropsDescription", d.name or self:T("thisInstance")),
        }
    end

    if hasZoneDrops and self.selectedBoss and self.selectedBoss.isZone then
        self.selectedBoss = self.zoneBossEntry
        selectedBossMatches = true
    end

    -- While searching: several matching encounters or items open the instance's whole loot list; a single
    -- match selects that encounter
    if q ~= "" and not self.suppressSearchAutoBoss and not self.skipSearchAutoSelect then
        local matchingEncounterCount = (hasZoneDrops and 1 or 0)
        local matchingItemCount = 0
        local parsedQuery = Search:Parse(q)
        local seenItems = {}
        local function countBossItems(itemIDs)
            for _, itemID in ipairs(itemIDs or {}) do
                if not seenItems[itemID] then
                    seenItems[itemID] = true
                    if Search:ItemMatches(itemID, parsedQuery) then
                        matchingItemCount = matchingItemCount + 1
                    end
                end
            end
        end
        matchingEncounterCount = matchingEncounterCount + #listed
        for _, b in ipairs(listed) do countBossItems(b.itemIDs) end
        if hasZoneDrops then countBossItems(zoneDrops) end

        if not selectedBossMatches then
            if matchingItemCount > 1 or matchingEncounterCount > 1 then
                self.selectedBoss = nil
            elseif firstMatchingBoss then
                self.selectedBoss = firstMatchingBoss
            elseif hasZoneDrops then
                self.selectedBoss = self.zoneBossEntry
            else
                self.selectedBoss = nil
            end
            self.activeRightTab = "loot"
        end
    end

    -- A selected encounter whose section is now hidden is deselected
    local selected = self.selectedBoss
    if selected then
        if #groups.minor == 0 and selected.isMinor and not showMinor then
            self.selectedBoss = nil
        elseif #groups.challenge == 0 and selected.isChallenge and not showChallenges then
            self.selectedBoss = nil
        elseif selected.isIncomplete and not isSearching and self:HidesIncomplete() then
            self.selectedBoss = nil
        elseif not hasZoneDrops and selected.isZone then
            self.selectedBoss = nil
        end
    end

    -- The template's sections, in order; the zone section holds the Zone Drops entry
    local sections = {}
    for i, section in ipairs(self.template.encounterSections) do
        local encounters = groups[section.kind]
        if section.kind == "zone" then
            encounters = hasZoneDrops and { self.zoneBossEntry } or {}
        end
        sections[i] = { encounters = encounters or {}, label = section.label and self:T(section.label),
            color = section.color,
            dividerAfter = section.dividerAfter, dividerBefore = section.dividerBefore }
    end
    self.shownEncounterSections = sections
    local drawn = self.encounterList:Render(sections, { selected = self.selectedBoss, showLevel = showBossLevel,
        useDifficultyColor = showDifficultyColor, levelWords = self:LevelWords(), instance = d,
        iconFor = function(boss) return self:EncounterIcon(boss) end })

    if self.noEncountersText then
        if drawn == 0 and q ~= "" then
            Blocks.BookLayout:ShowEmpty(self.book,
                self:T("noMatches", ns.UI.Styles:Colorize(self.searchQuery or "", "GOLD")))
        else
            self.noEncountersText:Hide()
        end
    end
end

--- Renders the wing list on the left page of the wing selection page.
--- @param d table the instance view (with wings)
function InstanceBook:RenderWingList(d)
    self.instanceQuestList:Hide()
    self.encounterList:Hide()
    self.wingList:Hide()
    if self.noEncountersText then
        self.noEncountersText:Hide()
    end
    self.leftDivider:Show()
    self.bossScroll:Show()

    local showLevel = self:Setting("showBossLevel") == true
    local showColor = self:Setting("showBossDifficultyColor") == true

    -- While searching, list only the wings holding a match; fall back to every wing when the
    -- query matched the parent alone (e.g. a parent-only alias)
    local wings = InstanceAccess:GetWings(d)
    local query = self.searchQuery
    if query and query:match("%S") then
        local matching = {}
        for _, wing in ipairs(wings) do
            if InstanceAccess:InstanceMatches(wing, query) then
                matching[#matching + 1] = wing
            end
        end
        if #matching > 0 then
            wings = matching
        end
    end

    self.wingList:Render(wings, { showLevel = showLevel, useDifficultyColor = showColor, levelText = self:T("level") })
end

--- Draws the instance's quests on the left page in the quest template's sections (the player's faction, then
--- the other faction's behind a divider). Keeps the selected quest when it's still listed.
--- @param d table
function InstanceBook:RenderInstanceQuests(d)
    self.instanceQuestList:Hide()
    if not d then return end

    local sections, total = self.quests:Lists(d)
    if total == 0 then
        self.selectedQuest = nil
        Blocks.BookLayout:ShowEmpty(self.book, self:T("noQuests"))
        return
    end
    self.noEncountersText:Hide()
    self.selectedQuest = self.quests:Select(sections, self.selectedQuest and self.selectedQuest.id)
    self.instanceQuestList:Render(self.quests:Rows(sections, self.selectedQuest))
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.InstanceBook)
