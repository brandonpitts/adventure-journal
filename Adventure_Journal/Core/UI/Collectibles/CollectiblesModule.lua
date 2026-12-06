-- ============================================================================
-- Adventure Journal - Core/UI/Collectibles/CollectiblesModule.lua
-- Registers the Collectibles module with the Journal (TabModule): its
-- navigator (list of collections, a collection's book) built from its
-- template, and on unload its views' owned listeners removed. The module
-- calls Register with its namespace and constants.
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
local CollectiblesModule = {}

--- The navigator for `template` (the collectibles template): list, book, breadcrumbs and the window's portrait
--- (`icon`, the tab's, on the list; the open collection's in its book).
function CollectiblesModule:Navigator(template, icon)
    return ns.UI.CollectiblesNavigator:New({
        list = ns.UI.CollectiblesList:New(template),
        book = ns.UI.CollectiblesBook:New(template),
        icon = icon,
    })
end

--- Registers the module whose namespace is `moduleNs` (held at `ns[nsKey]`) with the Journal.
--- `constants`: `{ MODULE_ID, TITLE, ADDON_NAME, DESCRIPTION, TAB_ORDER, ICON }`; `navigator` is the module's
--- (moduleNs.UI.MainView). Returns the module table.
function CollectiblesModule:Register(moduleNs, nsKey, constants, navigator)
    return ns.UI.TabModule:Register(moduleNs, nsKey, constants, navigator, {
        -- Stops following the player's collections (TabModule hides the frames and removes the other listeners)
        OnUnload = function()
            for _, view in ipairs({ navigator.list, navigator.book }) do
                if view.ownedListener then
                    ns.Data.CollectibleOwned:RemoveChangeListener(view.ownedListener)
                end
            end
        end,
    })
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.CollectiblesModule = CollectiblesModule
