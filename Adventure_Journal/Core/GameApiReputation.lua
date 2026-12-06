-- ============================================================================
-- Adventure Journal - Core/GameApiReputation.lua
-- GameApi's reputation and rank calls (GameApi.lua holds the rest): a
-- reputation faction's name, a standing's name ("Friendly") and a PvP rank's
-- name ("Private"), as the game gives them, and the standing a reputation
-- value falls in. The stores keep reputation as the game counts it: points
-- from Neutral (0 Neutral, 3000 Friendly .. 42000 Exalted).
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local _G = _G
local ipairs = ipairs
local C_Reputation = C_Reputation

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- Where each standing starts, in points from Neutral: index 1 (Hated) .. 8 (Exalted)
local STANDING_STARTS = { -42000, -6000, -3000, 0, 3000, 9000, 21000, 42000 }

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local GameApi = ns.GameApi

--- A reputation faction's name ("Bloodsail Buccaneers"), or nil when the game doesn't know the faction.
function GameApi:GetFactionName(factionID)
    local data = C_Reputation.GetFactionDataByID(factionID)
    return data and data.name
end

--- The player's standing with a reputation faction, 1 (Hated) to 8 (Exalted), or nil when the game doesn't say.
function GameApi:GetStanding(factionID)
    local data = C_Reputation.GetFactionDataByID(factionID)
    return data and data.reaction
end

--- A PvP rank's name for `faction` ("Alliance": "Private", "Knight"; "Horde": "Scout", "Stone Guard"), or nil.
function GameApi:GetPvPRankName(rank, faction)
    return _G["PVP_RANK_" .. rank .. "_" .. (faction == "Horde" and 0 or 1)]
end

--- The standing a reputation value (points from Neutral) falls in: its index, 1 (Hated) to 8 (Exalted).
function GameApi:GetStandingAt(points)
    local index = 1
    for i, start in ipairs(STANDING_STARTS) do
        if points >= start then
            index = i
        end
    end
    return index
end

--- A standing's name ("Friendly") by its index, 1 (Hated) to 8 (Exalted), or nil.
function GameApi:GetStandingName(index)
    return _G["FACTION_STANDING_LABEL" .. index]
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.GameApi)
