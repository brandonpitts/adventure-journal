-- ============================================================================
-- Adventure Journal - Core/Templates/Registry.lua
-- Template definitions: a page's text, sections, tabs and slots, kept apart
-- from the blocks that draw them. A template can extend another and replace
-- only what differs; an inherited text key it redefines is named in its
-- `overridesText`. Text is looked up by key, written out in full, with the
-- caller's values filled in by position (`%s`, `%d`).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local pairs = pairs
local ipairs = ipairs
local type = type
local select = select
local tostring = tostring
local format = string.format
local strfind = string.find
local sort = table.sort

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local defs = {}
-- Template name -> the checks added for it (AddCheck)
local checks = {}

--- A copy of `base` with `over` laid on top: tables with keys merge, lists (and everything else) replace.
local function merge(base, over)
    local out = {}
    for k, v in pairs(base) do
        out[k] = v
    end
    for k, v in pairs(over) do
        local isList = type(v) == "table" and v[1] ~= nil
        if type(v) == "table" and not isList and type(out[k]) == "table" then
            out[k] = merge(out[k], v)
        else
            out[k] = v
        end
    end
    return out
end

--- The keys of `over` that `base` also has, sorted.
local function sharedKeys(base, over)
    local keys = {}
    for k in pairs(over) do
        if base[k] ~= nil then
            keys[#keys + 1] = k
        end
    end
    sort(keys)
    return keys
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local Templates = {}

--- Registers template `name`. Returns the definition.
function Templates:Register(name, def)
    def.name = name
    defs[name] = def
    return def
end

--- Registers `name` as `baseName` with `def` laid on top (see `merge`). Keeps the inherited text keys `def`
--- redefines (`redefinedText`) and its own `overridesText`, for `Check`; `extendedOnly` isn't inherited.
function Templates:Extend(baseName, name, def)
    local base = defs[baseName]
    local merged = merge(base, def)
    merged.base = baseName
    merged.redefinedText = sharedKeys(base.text or {}, def.text or {})
    merged.overridesText = def.overridesText
    merged.extendedOnly = def.extendedOnly
    return self:Register(name, merged)
end

--- The template named `name`, or nil.
function Templates:Get(name)
    return defs[name]
end

--- Every registered template: name -> definition.
function Templates:All()
    return defs
end

--- The template's text for `key`, with `...` formatted into it. A missing key shows as "[key]" so the gap is
--- visible (the offline test fails on it).
function Templates:Text(template, key, ...)
    local text = template.text[key]
    if not text then
        return "[" .. key .. "]"
    end
    if select("#", ...) > 0 then
        return format(text, ...)
    end
    return text
end

--- The base template's text for `key` (the window's own words, shared by every tab), formatted as Text.
function Templates:BaseText(key, ...)
    return self:Text(defs.base, key, ...)
end

--- Adds a check for template `name` and every template that extends it: `check(template, problem)` calls
--- `problem(text)` for each thing wrong with the template's own parts (`Check` adds the template's name).
function Templates:AddCheck(name, check)
    checks[name] = checks[name] or {}
    checks[name][#checks[name] + 1] = check
end

--- Problems with template `name`: inherited text keys redefined without being named in `overridesText` and names
--- there it doesn't redefine, text with a `{` fill-in (text is written out in full), slots without a placeholder,
--- tabs without text (unless `extendedOnly`: its extensions hold its tabs' words), a quest template that doesn't
--- exist, then what the checks added for it and the templates it extends find. Returns a list of strings (empty
--- when it's sound).
function Templates:Check(name)
    local template, problems = defs[name], {}
    local function problem(text)
        problems[#problems + 1] = name .. ": " .. text
    end
    local meant, redefined = {}, {}
    for _, key in pairs(template.overridesText or {}) do
        meant[key] = true
    end
    for _, key in pairs(template.redefinedText or {}) do
        redefined[key] = true
        if not meant[key] then
            problem("text key " .. key .. " redefines " .. tostring(template.base)
                .. "'s (name it in overridesText if meant)")
        end
    end
    for key in pairs(meant) do
        if not redefined[key] then
            problem("overridesText names " .. key .. ", an inherited key it doesn't redefine")
        end
    end
    for key, text in pairs(template.text or {}) do
        if type(text) == "string" and strfind(text, "{", 1, true) then
            problem("text key " .. key .. " has a { fill-in (write the words out in full)")
        end
    end
    for slot, def in pairs(template.slots or {}) do
        if def.placeholder == nil then
            problem("slot " .. slot .. " has no placeholder")
        end
    end
    for _, tab in pairs(not template.extendedOnly and template.tabs or {}) do
        if not (template.text and template.text[tab.title]) then
            problem("tab " .. tostring(tab.key) .. " has no title text")
        end
    end
    if template.quests and not defs[template.quests] then
        problem("quest template " .. tostring(template.quests) .. " doesn't exist")
    end
    local own = template
    while own do
        for _, check in ipairs(checks[own.name] or {}) do
            check(template, problem)
        end
        own = own.base and defs[own.base]
    end
    return problems
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Templates = Templates
