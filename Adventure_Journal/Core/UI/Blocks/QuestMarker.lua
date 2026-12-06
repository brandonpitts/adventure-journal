-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/QuestMarker.lua
-- A quest's status icon: a green check when done, the greyed turn-in "?"
-- while in the player's log, the yellow "!" while available; a questline uses
-- the game's questline marker the same way. Used by the quest list and the
-- questline banners, each at its own size.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
-- (None required)

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local ASSETS = Styles.ASSETS
local DONE = ASSETS.QUEST_DONE
local IN_PROGRESS = ASSETS.QUEST_ACTIVE_ATLAS
local AVAILABLE = ASSETS.QUEST_AVAILABLE_ATLAS
-- A questline: the campaign quest shield
local QUESTLINE_IN_PROGRESS = ASSETS.QUESTLINE_ACTIVE_ATLAS
local QUESTLINE_AVAILABLE = ASSETS.QUESTLINE_AVAILABLE_ATLAS

-- Marker sizes: `done` for the check; `size` for the others. `resetDoneCoords` resets the check's texture
-- coordinates (the list does; the banner keeps whatever its icon last had).
local STYLES = {
    list = { size = 24, done = 20, resetDoneCoords = true },
    banner = { size = 18, done = 18 },
}

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local QuestMarker = {}

--- The status of a quest: "done", "active" or "available".
function QuestMarker:Status(isCompleted, isActive)
    if isCompleted then
        return "done"
    end
    return isActive and "active" or "available"
end

--- Shows `status` on `texture` in `style` ("list" or "banner"); `isQuestline` uses the questline marker.
function QuestMarker:Apply(texture, status, style, isQuestline)
    local s = STYLES[style]
    if status == "done" then
        texture:SetTexture(DONE)
        texture:SetSize(s.done, s.done)
        if s.resetDoneCoords then
            texture:SetTexCoord(0, 1, 0, 1)
        end
        texture:SetDesaturated(false)
        Styles:Tint(texture, "WHITE")
    elseif status == "active" then
        texture:SetSize(s.size, s.size)
        texture:SetAtlas(isQuestline and QUESTLINE_IN_PROGRESS or IN_PROGRESS)
        texture:SetDesaturated(true)
        Styles:Tint(texture, "QUEST_MARKER_ACTIVE")
    else
        texture:SetSize(s.size, s.size)
        texture:SetDesaturated(false)
        Styles:Tint(texture, "WHITE")
        texture:SetAtlas(isQuestline and QUESTLINE_AVAILABLE or AVAILABLE)
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.Blocks = ns.UI.Blocks or {}
ns.UI.Blocks.QuestMarker = QuestMarker
