-- ============================================================================
-- Adventure Journal - Core/UI/TabModule.lua
-- Registers a tab's module with the Journal: its tab, the handlers every tab
-- shares (open, show, Home, hide, search, all passed to its navigator) and
-- unloading (its list's and book's frames hidden, their settings and load
-- listeners removed, its namespace dropped). The instance tabs
-- (InstanceModule) and Collectibles (CollectiblesModule) add their own.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local pairs = pairs
local wipe = table.wipe

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local TabModule = {}

--- Registers the module whose namespace is `moduleNs` (held at `ns[nsKey]`, e.g. "Dungeons") with the Journal.
--- `constants`: `{ MODULE_ID, TITLE, ADDON_NAME, DESCRIPTION, TAB_ORDER, ICON }`; `navigator` is the module's
--- (moduleNs.UI.MainView, with `list`, `book` and `rootFrame`). `extra`: the module's own handlers, added to it;
--- its `OnUnload(navigator)` runs first when the module unloads. Returns the module table.
function TabModule:Register(moduleNs, nsKey, constants, navigator, extra)
    local module = {
        id = constants.MODULE_ID,
        title = constants.TITLE,
        addonName = constants.ADDON_NAME,
        description = constants.DESCRIPTION,
        order = constants.TAB_ORDER,
        icon = constants.ICON,
    }
    local onUnload = extra and extra.OnUnload

    --- Called once by the Journal when the tab is first opened.
    function module:OnInitialize(canvas, headerBar)
        navigator:Init(canvas, headerBar)
    end

    --- Called whenever the tab is selected: shows the page left open, or the list.
    function module:OnActivate(_canvas, headerBar)
        navigator:Show(headerBar)
    end

    --- Called when the Home breadcrumb is clicked: shows the list.
    function module:OnHome(_canvas, headerBar)
        navigator:ShowRoot(headerBar)
    end

    --- Called when the user switches away to another module tab.
    function module:OnDeactivate()
        navigator:Hide()
    end

    --- Called when the user types in the Journal header search box while this tab is active.
    function module:OnSearch(queryText)
        navigator:OnSearch(queryText)
    end

    for name, handler in pairs(extra or {}) do
        if name ~= "OnUnload" then
            module[name] = handler
        end
    end

    --- Drops the module's frames, listeners and data when it is disabled; a `/reload` restores it.
    function module:OnUnload()
        if onUnload then
            onUnload(navigator)
        end
        local list, book = navigator.list, navigator.book
        if list.frame then
            list.frame:SetScript("OnShow", nil)
            list.frame:Hide()
        end
        if book.frame then
            book.frame:Hide()
        end
        if navigator.rootFrame then
            navigator.rootFrame:Hide()
        end
        for _, view in ipairs({ list, book }) do
            if view.settingsListener then
                ns.Settings:RemoveChangeListener(view.settingsListener)
            end
            if view.loadListener then
                ns.Data.StoreAccess:RemoveLoadListener(view.loadListener)
            end
        end
        wipe(moduleNs)
        ns[nsKey] = nil
    end

    ns.Core:RegisterModule(module)
    return module
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.TabModule = TabModule
