-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/LevelTag.lua
-- Level text and its color: an encounter's tag ("Lv 30", "Rare 30",
-- "Event ??", "Zone"), and an instance's level color. Difficulty colors come
-- from LevelColors; with them turned off, each kind of tag keeps its own
-- fixed color.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local format = string.format

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
-- Tag colors when difficulty colors are off
local PLAIN = {
    event = Styles.COLORS.LEVEL_EVENT,
    rare = Styles.COLORS.LEVEL_RARE,
    level = Styles.COLORS.QUIET_TEXT,
}
local ZONE_COLOR = Styles.COLORS.QUIET_TEXT

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local LevelTag = {}

--- An encounter's tag text and color. `words`: the template's level words, `{ zone, event, rare, level }` (rare
--- and level are formats taking the level, such as "Rare %s" and "Lv %s").
--- @param boss table an encounter view (or the Zone Drops entry)
--- @param useDifficultyColor boolean
--- @param words table
--- @return string text, number r, number g, number b
function LevelTag:ForEncounter(boss, useDifficultyColor, words)
    if boss.isZone then
        return words.zone, ZONE_COLOR[1], ZONE_COLOR[2], ZONE_COLOR[3]
    end
    local level = boss.level or "??"
    local text, kind
    if boss.isEvent then
        text, kind = words.event, "event"
    elseif boss.rare and not boss.isChallenge then
        text, kind = format(words.rare, level), "rare"
    else
        text, kind = format(words.level, level), "level"
    end
    if useDifficultyColor then
        local r, g, b = ns.LevelColors:ForText(level)
        return text, r, g, b
    end
    local c = PLAIN[kind]
    return text, c[1], c[2], c[3]
end

--- Sets a font string to an encounter's tag (`words`: ForEncounter's).
function LevelTag:ApplyEncounter(fontString, boss, useDifficultyColor, words)
    local text, r, g, b = self:ForEncounter(boss, useDifficultyColor, words)
    fontString:SetText(text)
    fontString:SetTextColor(r, g, b)
end

--- An instance's (or wing's) level range colored for the player.
--- @param view table|nil an instance or wing view
--- @return number r, number g, number b
function LevelTag:InstanceColor(view)
    if view and view.minLevel then
        return ns.LevelColors:ForRange(view.minLevel, view.maxLevel)
    end
    return ns.LevelColors:ForText(view and view.level)
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks = ns.UI.Blocks or {}
ns.UI.Blocks.LevelTag = LevelTag
