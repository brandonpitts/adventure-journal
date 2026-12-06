-- ============================================================================
-- Journal_Collectibles - TemplateCheck.lua
-- The collectibles template's own check (Templates:AddCheck): its
-- collections, sources, source and tag orders, list groups and sections.
-- ============================================================================
local addonName, parent = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local pairs = pairs
local type = type
local tostring = tostring

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- The sections a collection's page knows (the template's `sections`)
local SECTION_KEYS = { both = true, player = true, other = true, collected = true }

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
-- Template Check: every collection has its key, its texts, a list group of the template's and art with an atlas;
-- every source its marker and texts; the source order, the tag order and the sections name what exists
parent.Templates:AddCheck("collectibles", function(template, problem)
    local text = template.text or {}
    for i, collection in pairs(template.collections or {}) do
        if not (collection.key and text[collection.title]) then
            problem("collection " .. i .. " has no key or no title text")
        end
        local inGroup = collection.listGroup == nil
        for _, group in pairs(template.listGroups or {}) do
            inGroup = inGroup or (group.key == collection.listGroup and text[group.title] ~= nil)
        end
        if not inGroup then
            problem("collection " .. i .. "'s list group isn't one of the template's (with title text)")
        end
        for j, section in pairs(collection.sections or {}) do
            if not text[section.title] then
                problem("collection " .. i .. " section " .. j .. " has no title text")
            end
        end
        if collection.collectibleTitle and not text[collection.collectibleTitle] then
            problem("collection " .. i .. " has no collectibleTitle text")
        end
        if collection.art and type(collection.art.atlas) ~= "string" and type(collection.art.asset) ~= "string" then
            problem("collection " .. i .. "'s art has no atlas or asset")
        end
    end
    for key, source in pairs(template.sources or {}) do
        if type(source.marker) ~= "string" or not text[source.label] or not text[source.hint] then
            problem("source " .. tostring(key) .. " has no marker, label or hint text")
        end
    end
    for _, key in pairs(template.sourceOrder or {}) do
        if not (template.sources or {})[key] then
            problem("sourceOrder names " .. tostring(key) .. ", not one of the sources")
        end
    end
    -- The tag order names each collection with tags once, and nothing else
    local tagged, ordered = {}, {}
    for _, collection in pairs(template.collections or {}) do
        tagged[collection.key or ""] = collection.tags ~= nil or nil
    end
    for _, key in pairs(template.tagOrder or {}) do
        if not tagged[key] or ordered[key] then
            problem("tagOrder names " .. tostring(key) .. " twice or isn't a collection with tags")
        end
        ordered[key] = true
    end
    for key in pairs(tagged) do
        if not ordered[key] then
            problem("collection " .. key .. " has tags but isn't in tagOrder")
        end
    end
    for i, section in pairs(template.sections or {}) do
        if not SECTION_KEYS[section.key] or (section.title and not text[section.title]) then
            problem("section " .. i .. " isn't both, player, other or collected, or has no title text")
        end
    end
end)

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Registered with parent.Templates)
