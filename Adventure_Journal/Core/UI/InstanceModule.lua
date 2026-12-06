-- ============================================================================
-- Adventure Journal - Core/UI/InstanceModule.lua
-- Registers an instance journal module (Dungeons, Raids) with the Journal
-- (TabModule): its navigator (list, wing page, book) built from its template,
-- and its own handlers: the window focus when the player is inside one of its
-- instances, opening an instance or boss from a link, and its list's events
-- on unload. A module calls Register with its namespace and constants.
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
local InstanceModule = {}

--- The navigator for `template` (a registered instance template): list, book and breadcrumbs.
function InstanceModule:Navigator(template)
    return ns.UI.InstanceNavigator:New({
        list = ns.UI.InstanceList:New(template),
        book = ns.UI.InstanceBook:New(template),
        instanceType = template.instanceType,
        text = { quests = ns.Templates:Text(template, "questsTab") },
    })
end

--- Registers the module whose namespace is `moduleNs` (held at `ns[nsKey]`, e.g. "Dungeons") with the Journal.
--- `constants`: `{ MODULE_ID, TITLE, ADDON_NAME, DESCRIPTION, TAB_ORDER, ICON }`; `navigator` is the module's
--- (moduleNs.UI.MainView). Returns the module table.
function InstanceModule:Register(moduleNs, nsKey, constants, navigator)
    local instanceType = navigator.instanceType
    -- The instance type this tab shows (its template's), for Links
    local handlers = { instanceType = instanceType }

    --- Takes focus when the Journal opens while the player is inside one of this module's instances.
    function handlers:WantsWindowFocus()
        return ns.Data.InstanceAccess:GetCurrentInstance(instanceType) ~= nil
    end

    --- Opens the page of the instance the player is inside.
    function handlers:OnWindowFocus()
        navigator:OpenCurrentInstance()
    end

    --- Opens an instance's (or wing's) page; a wing opens with its instance in the breadcrumbs.
    function handlers:OpenInstance(view)
        if view.isWing then
            navigator:SelectWing(view)
        else
            navigator:SelectInstance(view)
        end
    end

    --- Selects the boss with EncounterStore key `key` on the open book (after OpenInstance).
    function handlers:SelectEncounter(key)
        for _, boss in ipairs(ns.Data.InstanceAccess:GetEncounters(navigator.current)) do
            if boss.key == key then
                navigator:SelectBoss(boss)
                return
            end
        end
    end

    --- Stops the list's events (TabModule hides its frames and removes its listeners).
    function handlers.OnUnload()
        local frame = navigator.list.frame
        if frame then
            frame:UnregisterAllEvents()
            frame:SetScript("OnEvent", nil)
        end
    end

    return ns.UI.TabModule:Register(moduleNs, nsKey, constants, navigator, handlers)
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.InstanceModule = InstanceModule
