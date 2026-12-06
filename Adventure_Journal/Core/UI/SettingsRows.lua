-- ============================================================================
-- Adventure Journal - Core/UI/SettingsRows.lua
-- The Settings panel's shared pieces: a section header with its note and
-- divider, a bordered box and a checkbox row (the dropdown and layout rows:
-- SettingsDropdownRows.lua). A row reads and saves its setting through
-- Settings:Get / Set by namespace and key, and the panel's Refresh brings
-- every row back in step with what's saved. A row can hang under a parent row
-- (indented by its caller), greyed out while the parent's box is unchecked.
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
local NOTE_COLOR = Styles.COLORS.SETTINGS_NOTE
local DIVIDER_COLOR = Styles.COLORS.SETTINGS_ROW_DIVIDER
local TITLE_COLOR = Styles.COLORS.GOLD
local DISABLED_COLOR = Styles.COLORS.SETTINGS_DISABLED

--- One edge of a box: a texture from `frame`'s `first` point to its `second`, `firstY` and `secondY` down from them,
--- in the color named `color`.
local function boxEdge(frame, color, first, second, firstY, secondY)
    local edge = frame:CreateTexture(nil, "BORDER")
    edge:SetPoint(first, frame, first, 0, firstY)
    edge:SetPoint(second, frame, second, 0, secondY)
    edge:SetTexture(Styles.ASSETS.WHITE_8X8)
    Styles:Tint(edge, color)
    return edge
end

--- A row's namespaces: `row.namespaces` (saved to each, read from the first), else `{ row.namespace }`.
local function namespacesOf(row)
    return row.namespaces or { row.namespace }
end

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = ns.UI.SettingsPanel

--- Places a row's label: by `row.place(label)`, else at `row.anchor` (`{ point, relativeTo, relativePoint, x, y }`).
function SettingsPanel:PlaceRowLabel(row, label)
    if row.place then
        row.place(label)
    else
        local a = row.anchor
        label:SetPoint(a[1], a[2], a[3], a[4], a[5])
    end
end

--- Shows a row's tooltip on `owner`: `title` in gold, `text` wrapped under it.
function SettingsPanel:ShowRowTooltip(owner, title, text)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:AddLine(title, TITLE_COLOR[1], TITLE_COLOR[2], TITLE_COLOR[3])
    Styles:TooltipLine(GameTooltip, text, "WHITE", true)
    GameTooltip:Show()
end

--- A section header `gap` below the section above (`above`, `{ region, inset }`: its last region, and how far that
--- region sits right of the section's left edge), with `note` beside it (optional) and a divider under it to the
--- panel's right edge. Returns the header and the divider.
--- @return FontString header, Texture divider
function SettingsPanel:CreateSectionHeader(panel, title, note, above, gap)
    local header = panel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    header:SetPoint("TOPLEFT", above.region, "BOTTOMLEFT", -above.inset, -gap)
    header:SetText(title)

    if note then
        local subNote = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        subNote:SetPoint("LEFT", header, "RIGHT", 12, 0)
        subNote:SetText(note)
        subNote:SetTextColor(NOTE_COLOR[1], NOTE_COLOR[2], NOTE_COLOR[3])
    end

    local divider = panel:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -6)
    divider:SetPoint("RIGHT", panel, "RIGHT", -18, 0)
    divider:SetTexture(Styles.ASSETS.WHITE_8X8)
    divider:SetVertexColor(DIVIDER_COLOR[1], DIVIDER_COLOR[2], DIVIDER_COLOR[3], DIVIDER_COLOR[4])
    return header, divider
end

--- Fills `frame` with the color named `box.fill` and draws its edges: `box.top` and `box.bottom` (1 high) and
--- `box.sides` (`box.sideWidth` wide, 1 when nil) name their colors; an edge without one isn't drawn. `box.inset`
--- (0 when nil): how far inside the edges the fill, and the sides' ends, sit.
function SettingsPanel:DrawBox(frame, box)
    local inset = box.inset or 0
    local fill = frame:CreateTexture(nil, "BACKGROUND")
    fill:SetPoint("TOPLEFT", frame, "TOPLEFT", inset, -inset)
    fill:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -inset, inset)
    fill:SetTexture(Styles.ASSETS.WHITE_8X8)
    Styles:Tint(fill, box.fill)
    if box.top then
        boxEdge(frame, box.top, "TOPLEFT", "TOPRIGHT", 0, 0):SetHeight(1)
    end
    if box.bottom then
        boxEdge(frame, box.bottom, "BOTTOMLEFT", "BOTTOMRIGHT", 0, 0):SetHeight(1)
    end
    if box.sides then
        local width = box.sideWidth or 1
        boxEdge(frame, box.sides, "TOPLEFT", "BOTTOMLEFT", -inset, inset):SetWidth(width)
        boxEdge(frame, box.sides, "TOPRIGHT", "BOTTOMRIGHT", -inset, inset):SetWidth(width)
    end
end

--- A checkbox row. `row`:
--- - `namespace` and `key` (or `namespaces`, saved to each and read from the first): the setting it saves
--- - `label`: its text; `tooltip`: its tooltip text, under `tooltipTitle` (the label when nil)
--- - `anchor`: `{ point, relativeTo, relativePoint, x, y }` for the label, or `place(label)` to place it
--- - `frame` (the panel when nil) and `right` (-24 when nil): where the box sits
--- - `onTooltip(checkbox)` (optional): fills the tooltip instead
--- - `onChange(isChecked)` (optional): runs after the setting is saved
--- - `parent` (optional): the row this one hangs under, greyed out while it's unchecked
--- Returns the row (`{ label, checkbox, ... }`).
function SettingsPanel:CreateCheckboxRow(panel, row)
    local frame = row.frame or panel
    local label = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    self:PlaceRowLabel(row, label)
    label:SetText(row.label)
    -- Taken now: row.label becomes the label's font string below
    local title = row.tooltipTitle or row.label

    local checkbox = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
    checkbox:SetSize(28, 28)
    checkbox:SetPoint("RIGHT", frame, "RIGHT", row.right or -24, 0)
    checkbox:SetPoint("CENTER", label, "CENTER", 0, 0)
    checkbox:SetScript("OnEnter", function(cb)
        if row.onTooltip then
            row.onTooltip(cb)
        else
            self:ShowRowTooltip(cb, title, row.tooltip)
        end
    end)
    checkbox:SetScript("OnLeave", function()
        GameTooltip:Hide()
    end)
    checkbox:SetScript("OnClick", function(cb)
        local isChecked = cb:GetChecked() and true or false
        ns.GameApi:PlaySound(isChecked and "CHECKBOX_ON" or "CHECKBOX_OFF")
        for _, namespace in ipairs(namespacesOf(row)) do
            ns.Settings:Set(namespace, row.key, isChecked)
        end
        if row.onChange then
            row.onChange(isChecked)
        end
        self:UpdateRowDependencies()
    end)

    row.label, row.checkbox = label, checkbox
    self.checkboxRows = self.checkboxRows or {}
    self.checkboxRows[#self.checkboxRows + 1] = row
    return row
end

--- Greys out every row whose parent row is unchecked, and brings the others back.
function SettingsPanel:UpdateRowDependencies()
    for _, row in ipairs(self.checkboxRows or {}) do
        if row.parent then
            if row.parent.checkbox:GetChecked() then
                row.checkbox:Enable()
                row.label:SetFontObject("GameFontNormal")
                row.label:SetTextColor(TITLE_COLOR[1], TITLE_COLOR[2], TITLE_COLOR[3])
            else
                row.checkbox:Disable()
                row.label:SetFontObject("GameFontDisable")
                row.label:SetTextColor(DISABLED_COLOR[1], DISABLED_COLOR[2], DISABLED_COLOR[3])
            end
        end
    end
end

--- Brings every checkbox and dropdown row in step with its saved setting.
function SettingsPanel:RefreshRows()
    for _, row in ipairs(self.checkboxRows or {}) do
        row.checkbox:SetChecked(ns.Settings:Get(namespacesOf(row)[1], row.key) == true)
    end
    self:UpdateRowDependencies()
    self:RefreshDropdownRows()
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
-- (Adds methods to ns.UI.SettingsPanel)
