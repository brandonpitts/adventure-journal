-- ============================================================================
-- Adventure Journal - Core/UI/ScrollFrame.lua
-- Scroll frames with the client's modern MinimalScrollBar, the bar Forever's own
-- Settings panel uses. The bar sits just right of the scroll area and hides
-- itself while the content fits.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local CreateFrame = CreateFrame
local hooksecurefunc = hooksecurefunc
local ipairs = ipairs
local ScrollUtil = ScrollUtil

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- Gap between the scroll area's right edge and the bar
local BAR_OFFSET_X = 6

-- Every scroll frame made here, so a window can send its own back to the top when it closes
local createdFrames = {}

--- True when `frame` is `root` or sits somewhere under it.
local function isInside(frame, root)
    while frame do
        if frame == root then
            return true
        end
        frame = frame:GetParent()
    end
    return false
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local ScrollFrame = {}

--- A scroll frame with a MinimalScrollBar (`scrollFrame.ScrollBar`). Anchor the scroll frame and give it a
--- scroll child as usual; leave room on its right for the bar.
--- @param parent Frame
--- @return ScrollFrame
function ScrollFrame:Create(parent)
    local scrollFrame = CreateFrame("ScrollFrame", nil, parent)
    scrollFrame:EnableMouseWheel(true)

    local scrollBar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
    scrollBar:SetPoint("TOPLEFT", scrollFrame, "TOPRIGHT", BAR_OFFSET_X, 0)
    scrollBar:SetPoint("BOTTOMLEFT", scrollFrame, "BOTTOMRIGHT", BAR_OFFSET_X, 0)
    scrollBar:SetHideIfUnscrollable(true)
    scrollFrame.ScrollBar = scrollBar

    -- The bar is the parent's child (it sits outside the scroll area), so it follows the scroll frame by hand.
    -- It follows the frame's own Show/Hide calls, not OnHide: OnHide doesn't fire for a frame hidden while its
    -- window is out of view, which would leave the bar marked shown for when the window comes back.
    local function follow()
        if scrollFrame:IsShown() then
            self:UpdateBar(scrollFrame)
        else
            scrollBar:Hide()
        end
    end
    hooksecurefunc(scrollFrame, "Show", follow)
    hooksecurefunc(scrollFrame, "Hide", follow)
    hooksecurefunc(scrollFrame, "SetShown", follow)
    scrollFrame:HookScript("OnShow", function(sf)
        self:UpdateBar(sf)
    end)
    -- The bar shows itself when its range becomes scrollable; never while its scroll frame is hidden
    local function stayWithFrame()
        if not scrollFrame:IsShown() then
            scrollBar:Hide()
        end
    end
    hooksecurefunc(scrollBar, "Show", stayWithFrame)
    hooksecurefunc(scrollBar, "SetShown", stayWithFrame)

    ScrollUtil.InitScrollFrameWithScrollBar(scrollFrame, scrollBar)
    createdFrames[#createdFrames + 1] = scrollFrame
    return scrollFrame
end

--- Scrolls every scroll frame inside `root` back to the top. Windows call this when they close, so scroll
--- positions are never carried over to the next open.
--- @param root Frame
function ScrollFrame:ResetAll(root)
    for _, scrollFrame in ipairs(createdFrames) do
        if isInside(scrollFrame, root) then
            scrollFrame:SetVerticalScroll(0)
        end
    end
end

--- Shows the bar only while `contentHeight` (default: the scroll child's height) is taller than the frame and
--- the frame is shown; hiding it scrolls back to the top.
--- @param scrollFrame ScrollFrame
--- @param contentHeight number|nil
function ScrollFrame:UpdateBar(scrollFrame, contentHeight)
    local scrollBar = scrollFrame and scrollFrame.ScrollBar
    if not scrollBar then
        return
    end
    local child = scrollFrame:GetScrollChild()
    local viewHeight = scrollFrame:GetHeight()
    local targetHeight = contentHeight or (child and child:GetHeight()) or 0
    if not scrollFrame:IsShown() then
        scrollBar:Hide()
    elseif viewHeight > 0 and targetHeight > viewHeight + 1 then
        scrollBar:Show()
    else
        scrollBar:Hide()
        scrollFrame:SetVerticalScroll(0)
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI = ns.UI or {}
ns.UI.ScrollFrame = ScrollFrame
