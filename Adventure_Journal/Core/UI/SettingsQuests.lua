-- ============================================================================
-- Adventure Journal - Core/UI/SettingsQuests.lua
-- The Settings panel's "Quests" section, under Installed Modules: which
-- quests a dungeon's or raid's Quests side tab lists (each row saves to both
-- the Dungeons and Raids tabs): the other faction's, other classes', other
-- races' quests.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local ROW_GAP = 22

-- Each row saves `key` to every namespace in `namespaces`; its default is the first namespace's in
-- Constants.DB_DEFAULTS
local ROWS = {
    { namespaces = { "dungeons", "raids" }, key = "showOtherFactions",
      label = "Show the Other Faction's Dungeon & Raid Quests",
      tip = "A dungeon's or raid's Quests tab also lists the other faction's quests, under a divider. Off: only your "
          .. "faction's quests and quests for both factions." },
    { namespaces = { "dungeons", "raids" }, key = "showOtherClasses",
      label = "Show Other Classes' Dungeon & Raid Quests",
      tip = "A dungeon's or raid's Quests tab also lists quests only other classes can take. Off: only your class's "
          .. "quests and quests for any class." },
    { namespaces = { "dungeons", "raids" }, key = "showOtherRaces", label = "Show Other Races' Dungeon & Raid Quests",
      tip = "A dungeon's or raid's Quests tab also lists quests only other races can take. Off: only quests your race "
          .. "can take." },
}

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- Builds the "Quests" section under `above`: its header, then one checkbox row per setting. Returns its header
--- and its last row.
--- @param panel Frame
function SettingsPanel:CreateQuestsSection(panel, above)
    local header, divider = self:CreateSectionHeader(panel, "Quests",
        "Which quests a dungeon's or raid's Quests tab lists.", above, 20)

    local anchor, offsetX, offsetY = divider, 6, -16
    for _, row in ipairs(ROWS) do
        anchor = self:CreateCheckboxRow(panel, {
            namespaces = row.namespaces, key = row.key, label = row.label, tooltip = row.tip,
            anchor = { "TOPLEFT", anchor, "BOTTOMLEFT", offsetX, offsetY },
        }).label
        offsetX, offsetY = 0, -ROW_GAP
    end
    return header, { region = anchor, inset = 6 }
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
