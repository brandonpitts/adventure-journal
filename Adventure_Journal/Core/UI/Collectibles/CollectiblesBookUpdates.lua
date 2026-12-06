-- ============================================================================
-- Adventure Journal - Core/UI/Collectibles/CollectiblesBookUpdates.lua
-- What reloads a collection's book: game data the client loads later (item
-- names and icons, quest titles, title icons), the player's collections
-- changing, and the Show Other Faction's Collectibles setting. A change while
-- the book is out of sight (another tab, the window closed) reloads it once
-- it's seen again.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local C_Timer = C_Timer

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- Loads this close together reload the book once
local LOAD_BATCH_SECONDS = 0.08

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local CollectiblesBook = ns.UI.CollectiblesBook

--- Starts listening for everything that reloads the book (its frame built).
function CollectiblesBook:RegisterUpdates()
    local reloadTimer
    self.loadListener = function()
        if reloadTimer or not self:ReloadIfVisible(false) then
            return
        end
        reloadTimer = C_Timer.NewTimer(LOAD_BATCH_SECONDS, function()
            reloadTimer = nil
            self:ReloadIfVisible(true)
        end)
    end
    ns.Data.StoreAccess:AddLoadListener(self.loadListener)
    self.settingsListener = ns.Settings:AddChangeListener(function(moduleKey, key)
        if moduleKey == self.template.settings and key == "showOtherFactions" then
            self:ReloadIfVisible(true)
        end
    end)
    -- Rows move to Collected as the player's collections change, the selection kept
    self.ownedListener = function()
        self:ReloadIfVisible(true)
    end
    ns.Data.CollectibleOwned:AddChangeListener(self.ownedListener)
    self.frame:SetScript("OnShow", function()
        if self.collection and self.isStale then
            self:Reload()
        end
    end)
end

--- Whether the open collection is on screen; when it isn't, marks it to reload once it's seen again. With `reload`,
--- reloads it now when it is.
function CollectiblesBook:ReloadIfVisible(reload)
    if not self.collection then
        return false
    end
    if not self.frame:IsVisible() then
        self.isStale = true
        return false
    end
    if reload then
        self:Reload()
    end
    return true
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.CollectiblesBook)
