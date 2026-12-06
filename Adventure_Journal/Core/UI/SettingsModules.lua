-- ============================================================================
-- Adventure Journal - Core/UI/SettingsModules.lua
-- The Settings panel's "Installed Modules" section: a row per journal module
-- with its icon, name, state, and a button to enable it (staged for the next
-- /reload), disable and unload it, or reload the UI when one is staged.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local tostring = tostring
local max = math.max
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip
local ReloadUI = ReloadUI

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local MODULE_ROW_HEIGHT = 38
local MODULE_ROW_GAP = 6

-- A module row's box: its fill inside a 1-pixel edge
local MODULE_ROW_BOX = {
    fill = "MODULE_ROW_FILL", top = "MODULE_ROW_TOP", bottom = "MODULE_ROW_BOTTOM", sides = "MODULE_ROW_SIDE",
    inset = 1,
}

--- Positions `row` at slot `index` within `self.ModuleListContainer`.
local function anchorRowAtSlot(container, row, index)
    local yOffset = -((index - 1) * (MODULE_ROW_HEIGHT + MODULE_ROW_GAP))
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", container, "TOPLEFT", 0, yOffset)
    row:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, yOffset)
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- Builds the "Installed Modules" section under `above`: its header, instructions, and module list container.
--- Returns its header and the container.
--- @param panel Frame
function SettingsPanel:CreateInstalledModulesSection(panel, above)
    local header, divider = self:CreateSectionHeader(panel, "Installed Modules",
        "Disable modules to unload them (/reload to re-enable).", above, 22)

    local listContainer = CreateFrame("Frame", nil, panel)
    listContainer:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -12)
    listContainer:SetPoint("RIGHT", panel, "RIGHT", -18, 0)
    listContainer:SetHeight(220)
    self.ModuleListContainer = listContainer
    self.moduleRows = {}

    local emptyText = listContainer:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    emptyText:SetPoint("TOPLEFT", listContainer, "TOPLEFT", 6, -8)
    emptyText:SetText("No Journal modules are currently installed.")
    self.NoModulesText = emptyText
    return header, { region = listContainer, inset = 0 }
end

--- Acquires or creates a pooled row widget for a module in Settings: its icon, name, status, and an
--- Enable/Disable button.
--- @param index number
--- @return Frame
function SettingsPanel:AcquireModuleRow(index)
    local row = self.moduleRows[index]
    if row then
        row:Show()
        return row
    end

    row = CreateFrame("Frame", nil, self.ModuleListContainer)
    row:SetHeight(MODULE_ROW_HEIGHT)
    row:EnableMouse(true)
    self:DrawBox(row, MODULE_ROW_BOX)

    -- Module Icon (`24x24`)
    local icon = row:CreateTexture(nil, "ARTWORK")
    icon:SetSize(24, 24)
    icon:SetPoint("LEFT", row, "LEFT", 12, 0)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    row.icon = icon

    -- Module Title, Status, and Enable/Disable Button
    local nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    nameText:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    row.nameText = nameText

    local statusText = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    statusText:SetPoint("RIGHT", row, "RIGHT", -106, 0)
    row.statusText = statusText

    local toggleBtn = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
    toggleBtn:SetSize(84, 22)
    toggleBtn:SetPoint("RIGHT", row, "RIGHT", -10, 0)
    row.toggleBtn = toggleBtn

    toggleBtn:SetScript("OnClick", function(btn)
        if not row.moduleId then
            return
        end
        ns.GameApi:PlaySound("CLICK")

        if row.pendingReload then
            ReloadUI()
            return
        end

        local currentlyDisabled = ns.Settings:IsModuleDisabled(row.moduleId)
        local shouldEnable = currentlyDisabled
        ns.ModuleRegistry:SetModuleEnabled(row.moduleId, shouldEnable)

        self:RefreshModuleRows()
    end)

    toggleBtn:SetScript("OnEnter", function(btn)
        if not row.moduleId then
            return
        end
        GameTooltip:SetOwner(btn, "ANCHOR_RIGHT")
        if row.pendingReload then
            GameTooltip:SetText("Reload UI Required", Styles:RGB("GOLD"))
            Styles:TooltipLine(GameTooltip,
                (row.moduleTitle or "This module") .. " is enabled and staged to load. Because disabled modules are "
                    .. "completely unloaded from memory, click here (or type /reload) to reload your UI and activate "
                    .. "it.",
                "TOOLTIP_NOTE", true
            )
        elseif row.isDisabled or row.isUnloaded then
            GameTooltip:SetText("Enable " .. (row.moduleTitle or "Module"), Styles:RGB("GOLD"))
            Styles:TooltipLine(GameTooltip,
                "This module is currently unloaded from memory to conserve resources. Enabling it will stage it to "
                    .. "load on your next UI /reload.",
                "TOOLTIP_NOTE", true
            )
        else
            GameTooltip:SetText("Disable & Unload " .. (row.moduleTitle or "Module"), Styles:RGB("GOLD"))
            Styles:TooltipLine(GameTooltip,
                "Disables this module and immediately purges its data tables and UI frames from memory. Re-enabling "
                    .. "it later will require a UI /reload.",
                "TOOLTIP_NOTE", true
            )
        end
        GameTooltip:Show()
    end)

    toggleBtn:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    self.moduleRows[index] = row
    return row
end

--- Refreshes the list of modules and their enabled state.
function SettingsPanel:RefreshModuleRows()
    if not self.ModuleListContainer then
        return
    end

    for _, row in ipairs(self.moduleRows) do
        row:Hide()
    end

    local catalog = ns.ModuleRegistry:GetCatalogModules()
    if #catalog == 0 then
        self.NoModulesText:Show()
        return
    end

    self.NoModulesText:Hide()

    local totalRows = #catalog
    local containerHeight = max(60, totalRows * (MODULE_ROW_HEIGHT + MODULE_ROW_GAP) - MODULE_ROW_GAP)
    self.ModuleListContainer:SetHeight(containerHeight)

    for index, entry in ipairs(catalog) do
        local row = self:AcquireModuleRow(index)
        anchorRowAtSlot(self.ModuleListContainer, row, index)

        local isDisabled = not entry.isEnabled

        row.moduleId = entry.id
        row.moduleTitle = entry.title
        row.addonName = entry.addonName
        row.isUnloaded = entry.isUnloaded
        row.pendingReload = entry.pendingReload
        row.isDisabled = isDisabled

        row.icon:SetTexture(entry.icon or Styles.ASSETS.JOURNAL_ICON)
        row.icon:SetDesaturated(not entry.isEnabled)
        row.nameText:SetText(entry.title .. " " .. Styles:Colorize("(" .. tostring(entry.addonName) .. ")",
            "MODULE_QUIET"))

        if entry.pendingReload then
            Styles:TextColor(row.statusText, "MODULE_RELOAD")
            row.statusText:SetText("Reload Required")
            row.toggleBtn:Enable()
            row.toggleBtn:SetText("Reload UI")
        elseif entry.isUnloaded or isDisabled then
            Styles:TextColor(row.statusText, "MODULE_QUIET")
            row.statusText:SetText("Unloaded")
            row.toggleBtn:Enable()
            row.toggleBtn:SetText("Enable")
        else
            Styles:TextColor(row.statusText, "MODULE_ENABLED")
            row.statusText:SetText("Enabled")
            row.toggleBtn:Enable()
            row.toggleBtn:SetText("Disable")
        end
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
