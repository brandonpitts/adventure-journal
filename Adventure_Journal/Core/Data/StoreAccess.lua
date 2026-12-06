-- ============================================================================
-- Adventure Journal - Core/Data/StoreAccess.lua
-- The feeds' one way into the DataStore: its stores and parts while it is on,
-- telling listeners when the client loads more data (names, titles), and the
-- display overrides a record carries for the templates' slots.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local StoreAccess = {}

--- Whether the DataStore is on.
function StoreAccess:IsAvailable()
    return ns.DataStore:IsEnabled()
end

--- The DataStore's part `name` (a store such as "QuestStore", or "Indexes", "TagRegistry", "RaceStore"), or nil
--- while the DataStore is off.
function StoreAccess:Get(name)
    return self:IsAvailable() and ns.DataStore[name] or nil
end

--- Calls `callback(batch)` when the client loads more data; `batch` lists what arrived by kind
--- (`batch.item[itemID]`, `batch.quest[questID]`, ...).
function StoreAccess:AddLoadListener(callback)
    ns.DataStore.Live:AddListener(callback)
end

--- Stops calling a callback added with AddLoadListener.
function StoreAccess:RemoveLoadListener(callback)
    ns.DataStore.Live:RemoveListener(callback)
end

--- The display overrides `storeName`'s record `key` carries (`{ { target, kind, value } }`), empty when there are
--- none or the DataStore is off.
function StoreAccess:GetDisplayOverrides(storeName, key)
    local records = self:Get(storeName)
    return records and records:GetDisplayOverrides(key) or {}
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Data = ns.Data or {}
ns.Data.StoreAccess = StoreAccess
