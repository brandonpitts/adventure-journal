-- ============================================================================
-- Adventure Journal - Core/UI/SettingsGeneral.lua
-- The Settings panel's "General" section (the keybind, the launcher buttons
-- and the journal window) and its "Advanced Searching" section.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
-- Distance between the tops of consecutive General rows
local GENERAL_ROW_SPACING = 28

-- The General section's checkbox rows, in order after the keybind row (the window theme sits before the last)
local GENERAL_ROWS = {
    { namespace = "minimap", key = "show", label = "Show Minimap Icon",
      tooltip = "When enabled, the circular Journal launcher icon is displayed on the Minimap perimeter.",
      onChange = function() ns.UI.MinimapButton:RefreshVisibility() end },
    { namespace = "general", key = "showInAddonCompartment", label = "Show in Blizzard Addon Compartment",
      tooltipTitle = "Blizzard Addon Compartment",
      tooltip = "When enabled on modern WoW clients, Adventure Journal is listed in the Blizzard Addon Compartment "
          .. "dropdown next to the Minimap. Takes effect after a /reload." },
    { namespace = "window", key = "lockWindow",
      label = "Lock Adventure Journal Window (Shift + Click and Drag to Move)",
      tooltipTitle = "Lock Adventure Journal Window",
      tooltip = "When enabled, the Adventure Journal window cannot be moved by normal dragging.\n\nHold Shift while "
          .. "clicking and dragging the window header to move the window while locked." },
}
local FILIGREE_ROW = {
    namespace = "window", key = "showFiligree", label = "Show Corner Filigree",
    tooltip = "The bronze filigree in the window's four corners. It comes with the dark shading along the window's "
        .. "edges (they are one texture), so turning it off removes both.",
    onChange = function() ns.UI.WindowBackground:Apply() end,
}

-- The help's example searches, in gold
local function example(query)
    return Styles:Colorize("\"" .. query .. "\"", "GOLD")
end
local ADVANCED_SEARCH_HELP = "What is Advanced Searching? Standard search matches dungeon, boss, and item names "
    .. "only. Advanced Searching indexes the full item catalog so you can filter by multiple tags, equipment slots, "
    .. "weapon/armor types, stats, and required levels (e.g. " .. example("one-hand, sword") .. ", "
    .. example("cloth, intellect") .. ", or " .. example("lvl 30-40") .. ")."
local ADVANCED_SEARCH_TIP = "Unlocks multi-tag and level requirement queries across the item catalog:\n\n"
    .. "• Equipment Slots & Types: \"one-hand, sword\", \"cloth, head\", \"2h, axe\"\n"
    .. "• Combat & Caster Stats: \"intellect\", \"spell power\", \"healing\", \"crit\"\n"
    .. "• Categories & Professions: \"recipe, blacksmithing\", \"quest, key\"\n"
    .. "• Required Character Level: \"lvl 30-40\", \">=45\", \"<=35\""

--- After Advanced Searching is turned on or off: the tag index is rebuilt on next use and the open search reruns.
local function onAdvancedSearchChanged()
    ns.Data.ItemAccess:ClearTagIndex()
    local headerBar = ns.UI.MainFrame:GetHeaderBar()
    local searchBox = headerBar and headerBar.SearchBox
    local text = searchBox and searchBox:GetText() or ""
    if text ~= "" then
        ns.ModuleRegistry:DispatchSearch(text)
    end
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- Places a General row's label: the first just below the General divider, each next one a row below the last.
--- @param label FontString
function SettingsPanel:PlaceGeneralRow(label)
    if self.lastGeneralRow then
        label:SetPoint("TOPLEFT", self.lastGeneralRow, "TOPLEFT", 0, -GENERAL_ROW_SPACING)
    else
        label:SetPoint("TOPLEFT", self.GeneralDivider, "BOTTOMLEFT", 6, -16)
    end
    self.lastGeneralRow = label
end

--- Builds the "General" section under `above` (the catalog banner): the keybind, the launcher buttons and the
--- window. Returns its header and its last row.
--- @param panel Frame
function SettingsPanel:CreateGeneralSection(panel, above)
    local header
    header, self.GeneralDivider = self:CreateSectionHeader(panel, "General",
        "Keybind, launcher buttons, and the journal window.", above, 18)

    local keybindLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    self:PlaceGeneralRow(keybindLabel)
    keybindLabel:SetText("Toggle Journal Keybind")
    local button = ns.UI.KeybindButton:Create(panel)
    button:SetPoint("RIGHT", panel, "RIGHT", -24, 0)
    button:SetPoint("CENTER", keybindLabel, "CENTER", 0, 0)
    self.KeybindButton = button

    local place = function(label) self:PlaceGeneralRow(label) end
    for _, row in ipairs(GENERAL_ROWS) do
        row.place = place
        self:CreateCheckboxRow(panel, row)
    end

    local backgrounds = ns.UI.WindowBackground
    self:CreateDropdownRow(panel, {
        label = "Window Theme", frameName = "AdventureJournalWindowBackgroundDropdown", place = place,
        options = function()
            local options = {}
            for i, option in ipairs(backgrounds:GetOptions()) do
                options[i] = { text = option.label, value = option.key }
            end
            return options
        end,
        selected = function() return backgrounds:GetSelectedKey() end,
        onSelect = function(key) backgrounds:Select(key) end,
        tooltip = "The look of every page of the journal:\n\n• Stone: the Collections window's stone (Default).\n"
            .. "• Parchment: the spellbook's parchment page.\n• Forever: the Legacy window's background, with headers "
            .. "styled like the Reputation and Skills tabs.",
    })

    FILIGREE_ROW.place = place
    self:CreateCheckboxRow(panel, FILIGREE_ROW)
    return header, { region = self.lastGeneralRow, inset = 6 }
end

--- Builds the "Advanced Searching" section under `above`: a framed box with the checkbox, what it does, and its
--- memory warning. Returns its header and the box.
--- @param panel Frame
function SettingsPanel:CreateAdvancedSearchSection(panel, above)
    local header, divider = self:CreateSectionHeader(panel, "Advanced Searching",
        "Multi-tag item filtering, stat indexing, and level requirement queries.", above, 32)

    local container = CreateFrame("Frame", nil, panel)
    container:SetPoint("TOPLEFT", divider, "BOTTOMLEFT", 0, -10)
    container:SetPoint("RIGHT", panel, "RIGHT", -18, 0)
    container:SetHeight(98)
    self:DrawBox(container, { fill = "SETTINGS_BOX_FILL", top = "SETTINGS_BOX_TOP", bottom = "SETTINGS_BOX_BOTTOM" })

    local row = self:CreateCheckboxRow(panel, {
        namespace = "general", key = "enableAdvancedSearch", label = "Enable Advanced Searching",
        frame = container, right = -10, anchor = { "TOPLEFT", container, "TOPLEFT", 12, -10 },
        onChange = onAdvancedSearchChanged,
        onTooltip = function(cb)
            GameTooltip:SetOwner(cb, "ANCHOR_RIGHT")
            Styles:TooltipLine(GameTooltip, "Enable Advanced Searching", "GOLD")
            Styles:TooltipLine(GameTooltip, ADVANCED_SEARCH_TIP, "WHITE", true)
            GameTooltip:AddLine(" ")
            Styles:TooltipLine(GameTooltip, "Performance & Memory Warning: Building the inverted tag index and "
                .. "scanning item tooltips increases memory usage and may cause brief stuttering while typing in the "
                .. "search bar.", "TOOLTIP_WARNING", true)
            if not cb:IsEnabled() then
                GameTooltip:AddLine(" ")
                Styles:TooltipLine(GameTooltip, "Unavailable: needs the DataStore module. Enable it under Installed "
                    .. "Modules, then /reload.", "TOOLTIP_WARNING", true)
            end
            GameTooltip:Show()
        end,
    })
    -- Keeps the tooltip working while the checkbox is disabled (DataStore off)
    row.checkbox:SetMotionScriptsWhileDisabled(true)
    self.AdvancedSearchCheckbox = row.checkbox

    local helpText = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    helpText:SetPoint("TOPLEFT", row.label, "BOTTOMLEFT", 0, -6)
    helpText:SetPoint("RIGHT", container, "RIGHT", -46, 0)
    helpText:SetJustifyH("LEFT")
    helpText:SetWordWrap(true)
    Styles:TextColor(helpText, "SETTINGS_HELP")
    helpText:SetText(ADVANCED_SEARCH_HELP)

    local warnIcon = container:CreateTexture(nil, "ARTWORK")
    warnIcon:SetSize(14, 14)
    warnIcon:SetPoint("BOTTOMLEFT", container, "BOTTOMLEFT", 12, 8)
    warnIcon:SetTexture(Styles.ASSETS.ALERT_ICON)
    local warnText = container:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    warnText:SetPoint("LEFT", warnIcon, "RIGHT", 6, 0)
    warnText:SetPoint("RIGHT", container, "RIGHT", -12, 0)
    warnText:SetJustifyH("LEFT")
    warnText:SetText(Styles:Colorize("Warning:", "SETTINGS_WARNING")
        .. " Increases addon memory usage and can cause brief stuttering when searching.")
    return header, { region = container, inset = 0 }
end

--- Advanced Searching needs the DataStore: its box is off until the DataStore is enabled and the UI reloads.
function SettingsPanel:RefreshAdvancedSearch()
    self.AdvancedSearchCheckbox:SetEnabled(ns.Data.StoreAccess:IsAvailable())
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
