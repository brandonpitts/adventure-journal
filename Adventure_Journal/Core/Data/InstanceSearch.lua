-- ============================================================================
-- Adventure Journal - Core/Data/InstanceSearch.lua
-- How instances and their encounters answer the search box (including the
-- search a book page filters by), and how an instance's encounters sort into
-- the boss list's sections (for the instance data feed, InstanceAccess).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local strfind = string.find
local strlower = string.lower
local wipe = wipe

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- ContentMatches answers for one search: view key -> true | false. Forgotten when the search changes or the
-- client loads items (a name or required level it didn't have may now match).
local contentCache, contentQuery, listening = {}, nil, false

local function forgetOnItemLoads()
    if not listening then
        listening = true
        ns.Data.StoreAccess:AddLoadListener(function(batch)
            if batch and batch.item then
                wipe(contentCache)
            end
        end)
    end
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local InstanceAccess = ns.Data.InstanceAccess

--- An instance's encounters sorted into the boss list's sections, each in list order: `event`, `boss`, `rare`,
--- `minor` and `challenge`. `options`: `match(encounter)` keeps only matches; `isSearching` keeps kinds the
--- settings hide; `showMinor`, `showChallenges`; `hideIncomplete` leaves out encounters known only by name
--- (`isIncomplete`). Event bosses are always listed (their own section, marked Event).
function InstanceAccess:SectionEncounters(view, options)
    local sections = { event = {}, boss = {}, rare = {}, minor = {}, challenge = {} }
    for _, boss in ipairs(self:GetEncounters(view)) do
        local hidden = boss.isIncomplete and options.hideIncomplete and not options.isSearching
        if not hidden and (not options.match or options.match(boss)) then
            local kind = (boss.isEvent and "event") or (boss.isChallenge and "challenge") or (boss.rare and "rare")
                or (boss.isMinor and "minor") or "boss"
            local shown = kind == "boss" or kind == "rare" or kind == "event" or options.isSearching
                or (kind == "minor" and options.showMinor) or (kind == "challenge" and options.showChallenges)
            if shown then
                local section = sections[kind]
                section[#section + 1] = boss
            end
        end
    end
    return sections
end

--- Whether an encounter matches the search: its name (for a simple query) or any of its loot.
function InstanceAccess:EncounterMatches(boss, query)
    local Search = ns.Search
    local parsed = Search:Parse(query)
    if parsed.isEmpty then
        return true
    end
    if not Search:IsMultiConstraint(parsed) and strfind(strlower(boss.name or ""), parsed.raw, 1, true) then
        return true
    end
    for _, itemID in ipairs(boss.itemIDs or {}) do
        if Search:ItemMatches(itemID, parsed) then
            return true
        end
    end
    return false
end

--- The search as typed, trimmed and lowercased ("" for none).
local function normalize(query)
    return strlower(query or ""):match("^%s*(.-)%s*$")
end

--- Whether the search matches an instance's (or wing's) own details: name, location, levels or aliases. A
--- wing's full name holds its instance's name; its instance's aliases count too (e.g. "SM" for a wing).
function InstanceAccess:OwnDetailsMatch(view, query)
    local q = normalize(query)
    if q == "" then
        return true
    end
    for _, text in ipairs({ view.fullName, view.location, view.level }) do
        if text and strfind(strlower(text), q, 1, true) then
            return true
        end
    end
    local parent = view.isWing and self:GetInstance(view.instanceID)
    for _, source in ipairs({ view, parent or view }) do
        for _, alias in ipairs(source.aliases or {}) do
            if strfind(strlower(alias), q, 1, true) then
                return true
            end
        end
    end
    return false
end

--- Whether anything inside an instance (or wing) matches the search: an encounter or its zone drops.
function InstanceAccess:ContentMatches(view, query)
    local q = normalize(query)
    if q ~= contentQuery then
        wipe(contentCache)
        contentQuery = q
    end
    forgetOnItemLoads()
    local known = contentCache[view.key]
    if known ~= nil then
        return known
    end
    local matches = self:EncounterMatches({ itemIDs = view.zoneItemIDs }, q)
    for _, boss in ipairs(matches and {} or self:GetEncounters(view)) do
        if self:EncounterMatches(boss, q) then
            matches = true
            break
        end
    end
    contentCache[view.key] = matches
    return matches
end

--- Whether a list entry matches the search: name, location, levels, aliases, a wing, an encounter or any loot.
function InstanceAccess:InstanceMatches(view, query)
    if normalize(query) == "" or self:OwnDetailsMatch(view, query) then
        return true
    end
    for _, wing in ipairs(view.wingCount > 0 and self:GetWings(view) or {}) do
        if self:InstanceMatches(wing, query) then
            return true
        end
    end
    return view.wingCount == 0 and self:ContentMatches(view, query)
end

--- The search an instance's (or wing's) book page filters its encounters and loot by, trimmed and lowercased.
--- When the search matched the instance itself and nothing inside it (e.g. "zul" for Zul'Farrak), the page
--- shows in full instead of empty; anything inside that matches, such as a boss named after the instance, is
--- still filtered to.
function InstanceAccess:BookQuery(view, query)
    local q = normalize(query)
    if q ~= "" and view and not self:ContentMatches(view, q) and self:OwnDetailsMatch(view, q) then
        return ""
    end
    return q
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.Data.InstanceAccess)
