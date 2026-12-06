-- ============================================================================
-- Adventure Journal - Core/LevelColors.lua
-- Difficulty colors for levels and level ranges, from the game's own
-- GetRelativeDifficultyColor (Blizzard_FrameXMLUtil DifficultyUtil): red,
-- orange, yellow, green, grey by the player's level, with the game's own
-- thresholds. The one rule of ours: a range is compared at its level nearest
-- the player, so anything whose range the player is in reads yellow.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local tonumber = tonumber
local tostring = tostring

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- Skull ("??") levels; the data stores them as -1
local SKULL_LEVEL = -1

local function playerLevel()
    return ns.GameApi:GetPlayerLevel()
end

-- A level the data doesn't know (no level given): Styles' LEVEL_UNKNOWN
local function unknown()
    return ns.UI.Styles:RGB("LEVEL_UNKNOWN")
end

local function unpackColor(color)
    if color then
        return color.r, color.g, color.b
    end
    return unknown()
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local LevelColors = {}

--- The color of `minLevel`-`maxLevel` for the player (`maxLevel` defaults to `minLevel`). A skull level is the
--- game's "impossible" red; a missing level is a neutral tan.
--- @param minLevel number|nil
--- @param maxLevel number|nil
--- @return number r, number g, number b
function LevelColors:ForRange(minLevel, maxLevel)
    if minLevel == SKULL_LEVEL or maxLevel == SKULL_LEVEL then
        return unpackColor(QuestDifficultyColors.impossible)
    end
    if not minLevel then
        return unknown()
    end
    maxLevel = maxLevel or minLevel
    local player = playerLevel()
    local nearest = (player < minLevel and minLevel) or (player > maxLevel and maxLevel) or player
    return unpackColor(GetRelativeDifficultyColor(player, nearest))
end

--- The color of one level for the player.
--- @param level number|nil
--- @return number r, number g, number b
function LevelColors:ForLevel(level)
    return self:ForRange(level, level)
end

--- The color of a level written as text: "30", "30-38" (spaces allowed) or "??".
--- @param text string|number|nil
--- @return number r, number g, number b
function LevelColors:ForText(text)
    text = text and tostring(text)
    if not text or text == "" then
        return unknown()
    end
    if text:find("%?%?") then
        return self:ForRange(SKULL_LEVEL)
    end
    local low, high = text:match("^%s*(%d+)%s*%-%s*(%d+)%s*$")
    if low then
        return self:ForRange(tonumber(low), tonumber(high))
    end
    return self:ForLevel(tonumber(text:match("%d+")))
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.LevelColors = LevelColors
