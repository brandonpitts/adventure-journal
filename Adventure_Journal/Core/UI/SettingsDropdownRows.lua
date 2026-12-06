-- ============================================================================
-- Adventure Journal - Core/UI/SettingsDropdownRows.lua
-- The Settings panel's dropdown rows (SettingsRows.lua holds the rest of
-- its shared pieces): a dropdown row, and a card list's layout row built on
-- one. A row reads and saves its setting through Settings:Get / Set (or its
-- own `selected` and `onSelect`), and RefreshDropdownRows brings every one
-- back in step with what's saved.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local type = type
local ipairs = ipairs
local CreateFrame = CreateFrame
local GameTooltip = GameTooltip
local UIDropDownMenu_SetWidth = UIDropDownMenu_SetWidth
local UIDropDownMenu_Initialize = UIDropDownMenu_Initialize
local UIDropDownMenu_CreateInfo = UIDropDownMenu_CreateInfo
local UIDropDownMenu_AddButton = UIDropDownMenu_AddButton
local UIDropDownMenu_SetSelectedValue = UIDropDownMenu_SetSelectedValue
local UIDropDownMenu_SetText = UIDropDownMenu_SetText

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
-- The card lists' layouts (the Dungeons, Raids and Collectibles lists' layout rows)
local LAYOUT_OPTIONS = {
    { text = "4 per Row (Default)", value = "four" },
    { text = "3 per Row", value = "three" },
    { text = "2 per Row (Large)", value = "two_large" },
    { text = "2 per Row (Compact)", value = "two_compact" },
}

--- A dropdown row's choices: `row.options`, or what it returns when it's a function.
local function optionsOf(row)
    return type(row.options) == "function" and row.options() or row.options
end

--- A dropdown row's saved value as one of its choices, and that choice's text; the first choice when the saved
--- value isn't one.
local function currentChoice(row)
    local saved
    if row.selected then
        saved = row.selected()
    else
        saved = ns.Settings:Get(row.namespace, row.key)
    end
    local options = optionsOf(row)
    for _, opt in ipairs(options) do
        if opt.value == saved then
            return opt.value, opt.text
        end
    end
    return options[1].value, options[1].text
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- A dropdown row. `row`:
--- - `namespace` and `key`: the setting it saves; or `selected()` and `onSelect(value)` read and save it instead
--- - `options`: a list of `{ text, value }`, or a function returning one
--- - `label`: its text; `tooltip`: its tooltip text, under the label
--- - `anchor`: `{ point, relativeTo, relativePoint, x, y }` for the label, or `place(label)` to place it
--- - `frameName`: the dropdown's global name (its template needs one)
--- - `onChange(value)` (optional): runs after a choice is saved
--- Returns the row (`{ label, dropdown, ... }`).
function SettingsPanel:CreateDropdownRow(panel, row)
    local label = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    self:PlaceRowLabel(row, label)
    label:SetText(row.label)
    -- Taken now: row.label becomes the label's font string below
    local title = row.label

    local dropdown = CreateFrame("Frame", row.frameName, panel, "UIDropDownMenuTemplate")
    dropdown:SetPoint("RIGHT", panel, "RIGHT", -16, 0)
    dropdown:SetPoint("CENTER", label, "CENTER", 0, -2)
    UIDropDownMenu_SetWidth(dropdown, 140)
    UIDropDownMenu_Initialize(dropdown, function(_, level)
        local selectedValue = currentChoice(row)
        for _, opt in ipairs(optionsOf(row)) do
            local info = UIDropDownMenu_CreateInfo()
            info.text = opt.text
            info.value = opt.value
            info.checked = (opt.value == selectedValue)
            info.func = function(btn)
                UIDropDownMenu_SetSelectedValue(dropdown, btn.value)
                UIDropDownMenu_SetText(dropdown, btn:GetText())
                if row.onSelect then
                    row.onSelect(btn.value)
                else
                    ns.Settings:Set(row.namespace, row.key, btn.value)
                end
                if row.onChange then
                    row.onChange(btn.value)
                end
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end)
    dropdown:SetScript("OnEnter", function(dd)
        self:ShowRowTooltip(dd, title, row.tooltip)
    end)
    dropdown:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)

    row.label, row.dropdown = label, dropdown
    self.dropdownRows = self.dropdownRows or {}
    self.dropdownRows[#self.dropdownRows + 1] = row
    return row
end

--- A card list's layout row (the four layouts): a dropdown row (`row`: `namespace`, `label`, `frameName`, `anchor`)
--- whose tooltip says what each layout's cards show: `cards` (what the tab calls them) on the `tab` tab, with
--- `wide` on the wide and the 3 per row cards and `small` on the small ones.
function SettingsPanel:CreateLayoutRow(panel, row)
    row.key, row.options = "listLayout", LAYOUT_OPTIONS
    row.tooltip = "How many " .. row.cards .. " sit in each row of the " .. row.tab .. " tab list:\n\n"
        .. "• 2 per Row (Compact) and (Large): wide cards with " .. row.wide .. ".\n• 3 per Row: " .. row.wide
        .. ".\n• 4 per Row: small cards with " .. row.small .. " (Default)."
    return self:CreateDropdownRow(panel, row)
end

--- Brings every dropdown row in step with its saved setting.
function SettingsPanel:RefreshDropdownRows()
    for _, row in ipairs(self.dropdownRows or {}) do
        local selectedValue, text = currentChoice(row)
        UIDropDownMenu_SetSelectedValue(row.dropdown, selectedValue)
        UIDropDownMenu_SetText(row.dropdown, text)
    end
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
