-- ============================================================================
-- Adventure Journal - Core/Templates/Resolver.lua
-- Fills a template's slots: the field the slot names, from a view (or a value
-- the screen worded); a display override (hide or replace) when the record has
-- one for that slot; else the slot's placeholder. `false` placeholders show
-- nothing.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local Resolver = {}

--- The value of `slotName` for `view` in `template`, and whether a `hide` override hides it. `storeName` and
--- `key` name the record whose display overrides apply (e.g. "InstanceStore", 389).
--- @return any value, boolean hidden
function Resolver:Slot(template, slotName, view, storeName, key)
    local slot = template.slots[slotName]
    return self:SlotValue(template, slotName, slot.field and view and view[slot.field], storeName, key)
end

--- `slotName`'s value when the screen worded it itself (`value`, nil when there is none): a display override
--- first, then `value`, then the slot's placeholder; and whether a `hide` override hides it.
--- @return any value, boolean hidden
function Resolver:SlotValue(template, slotName, value, storeName, key)
    local slot = template.slots[slotName]
    if storeName and key ~= nil then
        for _, entry in ipairs(ns.Data.StoreAccess:GetDisplayOverrides(storeName, key)) do
            if entry.target == slotName then
                if entry.kind == "hide" then
                    return nil, true
                elseif entry.kind == "replace" then
                    return entry.value, false
                end
            end
        end
    end
    if value == nil or value == "" then
        value = slot.placeholder
    end
    if value == false then
        value = nil
    end
    return value, false
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Templates.Resolver = Resolver
