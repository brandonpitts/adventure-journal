-- ============================================================================
-- Adventure Journal - Core/UI/MainFrameLayout.lua
-- The window's layout and lifecycle: dragging by its title bar (Shift while
-- locked), the open and close scripts, and the header bar and content canvas
-- over the stone background.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local CreateFrame = CreateFrame
local IsShiftKeyDown = IsShiftKeyDown
local Constants = ns.Constants

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
--- Applies CollectionsBackgroundTemplate stone background to insetFrame.
local function applyAppearancesStoneBackground(insetFrame)
    insetFrame.Bg:Hide()

    local bgFrame = ns.GameApi:CreateCollectionsBackground(insetFrame)
    bgFrame:SetAllPoints(insetFrame)
    bgFrame:SetFrameLevel(insetFrame:GetFrameLevel())
    bgFrame:EnableMouse(false)
    insetFrame.CollectionsBg = bgFrame
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local MainFrame = ns.UI.MainFrame

--- Configures drag-to-move persistence and open/close audio scripts.
--- Window is only movable via the top header bar (portrait to close button).
--- Honors the "Lock Adventure Journal Window" setting (Shift + drag to move when locked).
--- @param frame Frame
function MainFrame:SetupDragAndLifecycle(frame)
    local isMoving = false

    local function canMove()
        local isLocked = ns.Settings:Get("window", "lockWindow") == true
        if isLocked then
            return IsShiftKeyDown()
        end
        return true
    end

    local function onDragStart()
        if canMove() then
            isMoving = true
            frame:StartMoving()
        end
    end

    local function onDragStop()
        if isMoving then
            isMoving = false
            frame:StopMovingOrSizing()
            local point, _, relativePoint, x, y = frame:GetPoint(1)
            if point and relativePoint then
                ns.Settings:Set("window", "point", {
                    point = point,
                    relativePoint = relativePoint,
                    x = x,
                    y = y,
                })
            end
        else
            frame:StopMovingOrSizing()
        end
    end

    -- Create dedicated drag header covering the top window header bar.
    -- Spans from the top-left (including portrait) to the top-right (comfortably before CloseButton).
    local dragHeader = CreateFrame("Frame", nil, frame)
    dragHeader:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
    dragHeader:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", -40, Constants.WINDOW.HEADER_TOP_Y)
    dragHeader:SetFrameLevel(frame:GetFrameLevel() + 2)
    self.dragHeader = dragHeader

    for _, df in ipairs({ dragHeader, frame.TitleContainer }) do
        df:EnableMouse(true)
        df:RegisterForDrag("LeftButton")
        df:SetScript("OnDragStart", onDragStart)
        df:SetScript("OnDragStop", onDragStop)
    end

    -- The main frame body does not drag
    frame:RegisterForDrag()
    frame:SetScript("OnDragStart", nil)
    frame:SetScript("OnDragStop", nil)

    frame:SetScript("OnShow", function()
        ns.GameApi:PlaySound("OPEN")

        -- A module may take focus (the player is inside its content); otherwise the first open of the
        -- session lands on the tab used last (saved across sessions) and later opens keep the tab and page
        -- left open.
        local isFirstOpen = not self.hasOpenedOnce
        self.hasOpenedOnce = true
        if ns.ModuleRegistry:FocusModuleForWindowShow() then
            return
        end
        if isFirstOpen or not ns.ModuleRegistry:GetActiveModule() then
            ns.ModuleRegistry:ActivateDefaultModule()
        end
    end)

    frame:SetScript("OnHide", function()
        self.closeCount = self.closeCount + 1
        if isMoving then
            isMoving = false
            frame:StopMovingOrSizing()
        end
        -- The tab and page stay as left, but every list opens again at the top
        ns.UI.ScrollFrame:ResetAll(frame)
        ns.GameApi:PlaySound("CLOSE")
    end)
end

--- Positions the header bar (`NavBar` + `SearchBox`) and inner `ContentCanvas`.
--- @param frame Frame
function MainFrame:SetupHeaderAndCanvas(frame)
    frame.HeaderBar = ns.UI.HeaderBar:Create(frame)

    local inset = frame.Inset
    inset:ClearAllPoints()
    inset:SetPoint("TOPLEFT", frame, "TOPLEFT", Constants.WINDOW.INSET_LEFT_OFFSET, Constants.WINDOW.INSET_TOP_OFFSET)
    inset:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", Constants.WINDOW.INSET_RIGHT_OFFSET,
        Constants.WINDOW.INSET_BOTTOM_OFFSET)
    applyAppearancesStoneBackground(inset)
    ns.UI.WindowBackground:Init(inset)

    local canvas = CreateFrame("Frame", nil, inset)
    canvas:SetPoint("TOPLEFT", inset, "TOPLEFT", 4, -4)
    canvas:SetPoint("BOTTOMRIGHT", inset, "BOTTOMRIGHT", -4, 4)
    canvas:SetFrameLevel(inset:GetFrameLevel() + 10)

    frame.ContentCanvas = canvas
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.MainFrame)
