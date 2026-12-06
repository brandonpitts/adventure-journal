-- ============================================================================
-- Adventure Journal - Core/UI/Blocks/Questline.lua
-- A questline on a QuestDetail page: one banner per step (status, title,
-- level); a step's banner opens to its sections, indented under it. The
-- first unfinished step starts open and finished steps closed (a finished
-- questline starts with every step closed), each time the questline is opened
-- and each time the Journal window is opened again; steps opened or closed by
-- hand stay that way until then. At those same times the body scrolls to the
-- open step, so it isn't left below the closed steps, or to the top.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Blocks = ns.UI.Blocks

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local QuestDetail = Blocks.QuestDetail

--- A questline (`page.steps`): one banner per step from `startY`; open steps show their sections.
function QuestDetail:RenderQuestline(page, startY)
    local steps = page.steps
    local closeCount = ns.UI.MainFrame.closeCount
    local isFreshOpen = self.openQuestID ~= page.questID or self.openCloseCount ~= closeCount
    if isFreshOpen then
        self.openQuestID, self.openCloseCount, self.openSteps = page.questID, closeCount, {}
        for _, step in ipairs(steps) do
            if not step.isCompleted then
                self.openSteps[step.id] = true
                break
            end
        end
        self.pendingScroll = 0
    end

    -- An open step's sections, indented under its banner
    local bodyX, bodyWidth = 14, self.contentWidth - 24
    local pinX = bodyX + 6
    local textX = pinX + 36 + 8
    local stepLayout = {
        x = bodyX, width = bodyWidth, pinX = pinX, textX = textX, fieldWidth = bodyWidth - (textX - bodyX),
        giverGap = 14, rewardsInset = bodyX, gridWidth = bodyWidth,
    }
    local y = startY or -4
    for _, step in ipairs(steps) do
        local banner = self:Banner()
        banner:SetPoint("TOPLEFT", self.child, "TOPLEFT", 4, y)
        banner:SetPoint("TOPRIGHT", self.child, "TOPRIGHT", -4, y)
        local isOpen = self.openSteps[step.id] == true
        if isFreshOpen and isOpen then
            -- Render scrolls here once the body's height is known (a small gap above the banner)
            self.pendingScroll = -y - 4
        end
        Blocks.QuestlineBanner:Set(banner, step, Blocks.QuestMarker:Status(step.isCompleted, step.isActive), isOpen)
        banner:SetScript("OnClick", function()
            self.openSteps[step.id] = not self.openSteps[step.id]
            self:Render(self.page)
        end)
        y = y - 32
        if isOpen then
            y = self:RenderSections(step.sections, page.pinText, stepLayout, y - 4) - 6
        end
        y = y - 4
    end
    return y
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.Blocks.QuestDetail)
