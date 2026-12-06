-- ============================================================================
-- Adventure Journal - Core/Core.lua
-- Addon bootstrap, centralized event dispatcher, slash commands, and public API.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local print = print
local tostring = tostring
local strtrim = strtrim
local CreateFrame = CreateFrame
local Constants = ns.Constants

-- Required global localization strings for `Bindings.xml`
_G.BINDING_HEADER_JOURNALBASE = Constants.TITLE
_G.BINDING_NAME_JOURNALBASE_TOGGLE = "Toggle Adventure Journal"

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------

--- Normalizes a slash command argument string.
--- @param msg string|nil
--- @return string
local function normalizeCommand(msg)
    if not msg then
        return ""
    end
    return strtrim(msg):lower()
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local JournalBase = {
    VERSION = Constants.VERSION,
}

--- Prints `message` to chat after "[Adventure Journal]" in the CHAT_PREFIX color.
--- @param message string
function JournalBase:Print(message)
    print(ns.UI.Styles:Colorize("[" .. Constants.TITLE .. "]", "CHAT_PREFIX") .. " " .. tostring(message or ""))
end

--- Toggles the main Journal window open or closed.
function JournalBase:Toggle()
    ns.UI.MainFrame:Toggle()
end

--- Opens the main Journal window.
function JournalBase:Show()
    ns.UI.MainFrame:Show()
end

--- Closes the main Journal window.
function JournalBase:Hide()
    ns.UI.MainFrame:Hide()
end

--- Opens the native WoW Options -> AddOns -> Journal settings category.
function JournalBase:OpenSettings()
    ns.UI.SettingsPanel:Open()
end

--- Public contract for Journal modules to register a tab.
--- @param moduleDef table
--- @return boolean success, string|nil errorMessage
function JournalBase:RegisterModule(moduleDef)
    local ok, err = ns.ModuleRegistry:Register(moduleDef)
    if not ok and err then
        self:Print(err)
    end
    return ok, err
end

--- Retrieves a registered module by its `id`.
--- @param moduleId string
--- @return table|nil
function JournalBase:GetModule(moduleId)
    return ns.ModuleRegistry:GetModule(moduleId)
end

--- Activates the tab used last, or the first enabled tab (e.g. Dungeons).
function JournalBase:ActivateDefaultModule()
    ns.ModuleRegistry:ActivateDefaultModule()
end

-- ----------------------------------------------------------------------------
-- Breadcrumb Navigation Subsystem (Public API)
-- ----------------------------------------------------------------------------

--- Sets the active breadcrumb trail across the recessed header track.
--- @param crumbList table Array of `{ id, label, onClick }`
function JournalBase:SetBreadcrumbs(crumbList)
    local headerBar = ns.UI.MainFrame and ns.UI.MainFrame:GetHeaderBar()
    if headerBar then
        headerBar:SetBreadcrumbs(crumbList)
    end
end

--- Appends a new breadcrumb step onto the header navigation track.
--- @param label string
--- @param onClick function|nil
--- @param id string|nil
function JournalBase:PushBreadcrumb(label, onClick, id)
    local headerBar = ns.UI.MainFrame and ns.UI.MainFrame:GetHeaderBar()
    if headerBar then
        headerBar:PushStep(label, onClick, id)
    end
end

--- Pops the breadcrumb trail back to `targetIndex`.
--- @param targetIndex number
function JournalBase:PopBreadcrumb(targetIndex)
    local headerBar = ns.UI.MainFrame and ns.UI.MainFrame:GetHeaderBar()
    if headerBar then
        headerBar:PopToIndex(targetIndex)
    end
end

--- Resets the breadcrumb trail back to the root level.
--- @param onRootClick function|nil
function JournalBase:ResetBreadcrumbs(onRootClick)
    local headerBar = ns.UI.MainFrame and ns.UI.MainFrame:GetHeaderBar()
    if headerBar then
        headerBar:ResetBreadcrumbs(onRootClick)
    end
end

-- ----------------------------------------------------------------------------
-- Module Settings Subsystem (Public API)
-- ----------------------------------------------------------------------------

--- A saved setting by namespace and key, else its default (Settings:Get).
--- @param namespace string
--- @param key string
--- @return any
function JournalBase:GetSetting(namespace, key)
    return ns.Settings:Get(namespace, key)
end

--- Saves a setting (Settings:Set).
--- @param namespace string
--- @param key string
--- @param value any
function JournalBase:SetSetting(namespace, key, value)
    ns.Settings:Set(namespace, key, value)
end

-- ----------------------------------------------------------------------------
-- Blizzard Addon Compartment Support
-- ----------------------------------------------------------------------------
-- The compartment calls func(data, menuInputData, menu); the clicked mouse button is menuInputData.buttonName
local function onCompartmentClick(_, menuInputData)
    if menuInputData and menuInputData.buttonName == "RightButton" then
        JournalBase:OpenSettings()
    else
        JournalBase:Toggle()
    end
end

local function onCompartmentEnter(button)
    GameTooltip:SetOwner(button or UIParent, "ANCHOR_LEFT")
    ns.UI.Styles:TooltipLine(GameTooltip, Constants.TITLE, "GOLD")
    ns.UI.Styles:TooltipLine(GameTooltip, ns.Templates:BaseText("compartmentToggle"), "TOOLTIP_HINT", true)
    ns.UI.Styles:TooltipLine(GameTooltip, ns.Templates:BaseText("compartmentSettings"), "TOOLTIP_HINT", true)
    GameTooltip:Show()
end

local function onCompartmentLeave()
    GameTooltip:Hide()
end

--- Adds the Journal to the game's addon compartment when the setting is on.
local function RegisterAddonCompartment()
    if ns.Settings:Get("general", "showInAddonCompartment") ~= true then
        return
    end
    _G.AddonCompartmentFrame:RegisterAddOn({
        text = Constants.TITLE,
        icon = ns.UI.Styles.ASSETS.JOURNAL_ICON,
        notCheckable = true,
        func = onCompartmentClick,
        funcOnEnter = onCompartmentEnter,
        funcOnLeave = onCompartmentLeave,
    })
end

-- Centralized Table-Driven Event Dispatcher
local EventDispatcher = CreateFrame("Frame")

function EventDispatcher:ADDON_LOADED(loadedAddonName)
    if loadedAddonName ~= addonName then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")

    ns.Settings:Init()
    ns.ModuleRegistry:PurgeDisabledModules()
    ns.UI.MainFrame:Init()
    ns.UI.MinimapButton:Init()
    ns.UI.SettingsPanel:Init()
    RegisterAddonCompartment()
end

function EventDispatcher:PLAYER_ENTERING_WORLD()
    ns.UI.MinimapButton:RefreshVisibility()
    ns.UI.SettingsPanel:Refresh()
    ns.UI.MainFrame:OnModulesChanged()
end

EventDispatcher:SetScript("OnEvent", function(self, event, ...)
    if self[event] then
        self[event](self, ...)
    end
end)

EventDispatcher:RegisterEvent("ADDON_LOADED")
EventDispatcher:RegisterEvent("PLAYER_ENTERING_WORLD")

-- Slash Commands (/journal, /jb, /aj)
_G.SLASH_JOURNALBASE1 = "/journal"
_G.SLASH_JOURNALBASE2 = "/jb"
_G.SLASH_JOURNALBASE3 = "/aj"

_G.SlashCmdList.JOURNALBASE = function(msg)
    local cmd = normalizeCommand(msg)
    if cmd == "settings" or cmd == "options" or cmd == "config" then
        JournalBase:OpenSettings()
        return
    end
    JournalBase:Toggle()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.Core = JournalBase
_G.JournalBase = JournalBase

