-- ============================================================================
-- Utility_MapIcons - UI/AreaLabelProvider.lua
-- Two lines under the World Map's zone name, for the zone under the cursor
-- (found by its map ID): its level range, colored by difficulty, and its
-- fishing skill. Their words come from the base template. Post-hooks the
-- game's area label (hooksecurefunc); its own scripts are left as they are.
-- ============================================================================
local addonName, parent = ...
local ns = parent.MapIcons or {} ; parent.MapIcons = ns

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local _G = _G
local math = math
local pairs = pairs
local select = select
local tostring = tostring
local hooksecurefunc = hooksecurefunc
local MODULE_ID = ns.Constants.MODULE_ID
local MAP_AREA_LABEL_TYPE = MAP_AREA_LABEL_TYPE

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
--- Empties and hides each label given (the zone's level line, its fishing line).
local function hideLabels(...)
    for i = 1, select("#", ...) do
        local text = select(i, ...)
        text:SetText("")
        text:Hide()
    end
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local AreaLabelProvider = {
    isInitialized = false,
    levelText = nil,
    fishingText = nil,
    targetLabelFrame = nil,
}

-- The level and fishing lines, made once on the game's label frame: its zone name's font and shadow
local function ensureCustomFontStrings(labelFrame)
    if AreaLabelProvider.levelText and AreaLabelProvider.fishingText then
        return AreaLabelProvider.levelText, AreaLabelProvider.fishingText
    end

    local titleFont, titleSize, titleFlags = labelFrame.Name:GetFont()
    local levelSize = math.max(16, math.floor(titleSize * 0.81))
    local fishSize = math.max(13, math.floor(titleSize * 0.55))

    -- The level line: the zone name's font and outline
    local levelText = labelFrame:CreateFontString(nil, "OVERLAY")
    levelText:SetFont(titleFont, levelSize, titleFlags)
    levelText:SetJustifyH("CENTER")
    levelText:SetPoint("TOP", labelFrame.Name, "BOTTOM", 0, -2)
    levelText:Hide()
    AreaLabelProvider.levelText = levelText

    -- The fishing line: the same, smaller
    local fishText = labelFrame:CreateFontString(nil, "OVERLAY")
    fishText:SetFont(titleFont, fishSize, titleFlags)
    fishText:SetJustifyH("CENTER")
    parent.UI.Styles:TextColor(fishText, "MAP_FISHING")
    fishText:Hide()
    AreaLabelProvider.fishingText = fishText

    -- The zone name's shadow
    local sx, sy = labelFrame.Name:GetShadowOffset()
    levelText:SetShadowOffset(sx, sy)
    fishText:SetShadowOffset(sx, sy)
    local sr, sg, sb, sa = labelFrame.Name:GetShadowColor()
    levelText:SetShadowColor(sr, sg, sb, sa)
    fishText:SetShadowColor(sr, sg, sb, sa)

    AreaLabelProvider.targetLabelFrame = labelFrame
    return levelText, fishText
end

-- The zone under the cursor (a child map of the open map, by its map ID): its MapAccess data, or nil
local function getZoneData(map)
    local currentMapID = map:GetMapID()
    if not currentMapID then
        return nil
    end
    local nx, ny = map:GetNormalizedCursorPosition()
    if nx < 0 or nx > 1 or ny < 0 or ny > 1 then
        return nil
    end
    local posInfo = parent.GameApi:GetMapInfoAtPosition(currentMapID, nx, ny)
    if posInfo and posInfo.mapID ~= currentMapID then
        return parent.Data.MapAccess:GetZone(posInfo.mapID)
    end
    return nil
end

-- After the game places the zone name: shows or hides the level and fishing lines below it
local function onEvaluateLabels(provider, labelFrame)
    local levelText = AreaLabelProvider.levelText
    local fishText = AreaLabelProvider.fishingText

    if not levelText or not fishText then
        levelText, fishText = ensureCustomFontStrings(labelFrame)
    end

    -- If labelFrame or labelFrame.Name is not shown, hide custom labels
    if not labelFrame:IsShown() or not labelFrame.Name or not labelFrame.Name:IsShown() then
        hideLabels(levelText, fishText)
        return
    end

    local zoneName = labelFrame.Name:GetText()
    if not zoneName or zoneName == "" then
        hideLabels(levelText, fishText)
        return
    end

    local showLevels = parent.Settings:Get(MODULE_ID, "showZoneLevels") == true
    local showFishing = parent.Settings:Get(MODULE_ID, "showFishingLevels") == true

    local zData = getZoneData(provider:GetMap())

    if zData then
        local hasLevels = zData.minLevel and zData.maxLevel and zData.minLevel > 0 and zData.maxLevel > 0
        if showLevels and hasLevels then
            local levelStr = tostring(zData.maxLevel)
            if zData.minLevel ~= zData.maxLevel then
                levelStr = parent.Templates:BaseText("levelRange", zData.minLevel, zData.maxLevel)
            end
            levelText:SetTextColor(parent.LevelColors:ForRange(zData.minLevel, zData.maxLevel))
            levelText:SetText(levelStr)
            levelText:ClearAllPoints()
            levelText:SetPoint("TOP", labelFrame.Name, "BOTTOM", 0, -2)
            levelText:Show()
        else
            hideLabels(levelText)
        end

        if showFishing and zData.fishing and zData.fishing ~= "" then
            fishText:SetText(parent.Templates:BaseText("zoneFishing", zData.fishing))
            fishText:ClearAllPoints()
            if levelText:IsShown() then
                fishText:SetPoint("TOP", levelText, "BOTTOM", 0, -3)
            else
                fishText:SetPoint("TOP", labelFrame.Name, "BOTTOM", 0, -2)
            end
            fishText:Show()
        else
            hideLabels(fishText)
        end
    else
        hideLabels(levelText, fishText)
    end
end

--- Hooks the World Map's area label provider (once).
function AreaLabelProvider:Init()
    if self.isInitialized then return end

    -- The area label provider is the one with a label frame
    for provider in pairs(_G.WorldMapFrame.dataProviders) do
        if provider.Label and provider.Label.EvaluateLabels then
            ensureCustomFontStrings(provider.Label)

            hooksecurefunc(provider.Label, "EvaluateLabels", function(labelFrame)
                onEvaluateLabels(provider, labelFrame)
            end)
            hooksecurefunc(provider.Label, "ClearLabel", function(labelFrame, labelType)
                if labelType == MAP_AREA_LABEL_TYPE.AREA_NAME then
                    hideLabels(AreaLabelProvider.levelText, AreaLabelProvider.fishingText)
                end
            end)

            self.isInitialized = true
            break
        end
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.AreaLabelProvider = AreaLabelProvider
