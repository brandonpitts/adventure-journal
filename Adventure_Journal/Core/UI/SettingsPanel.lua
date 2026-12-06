-- ============================================================================
-- Adventure Journal - Core/UI/SettingsPanel.lua
-- The journal's page in the game's Settings window: its title bar, the
-- catalog banner, and a scrolling body of sections, in the order one list
-- gives, each built in its own file (SettingsGeneral, SettingsModules,
-- SettingsQuests, SettingsDungeons, SettingsRaids, SettingsCollectibles,
-- SettingsMapIcons) from the shared rows in SettingsRows.
-- Registers the page and its section list (SettingsSections) and opens it.
-- ============================================================================
local addonName, ns = ...

-- ----------------------------------------------------------------------------
-- 1. Upvalued Globals & Engine APIs
-- ----------------------------------------------------------------------------
local ipairs = ipairs
local CreateFrame = CreateFrame
local InCombatLockdown = InCombatLockdown
local ReloadUI = ReloadUI
local Settings = Settings

-- ----------------------------------------------------------------------------
-- 2. Private File Helpers & Constants
-- ----------------------------------------------------------------------------
local Styles = ns.UI.Styles
local Constants = ns.Constants
-- The scrolling body's height: every section, top to bottom
local BODY_HEIGHT = 1600

-- The page's sections, top to bottom: each one's builder (`build(panel, above)` places it under the section above
-- and returns its header and `{ region, inset }` for the next) and its entry's name in the game's Settings list.
-- General has no entry of its own: SettingsSections lists the top of the page as "General".
local SECTIONS = {
    { build = "CreateGeneralSection" },
    { build = "CreateAdvancedSearchSection", name = "Advanced Searching" },
    { build = "CreateInstalledModulesSection", name = "Installed Modules" },
    { build = "CreateQuestsSection", name = "Quests" },
    { build = "CreateDungeonsSection", name = "Dungeons" },
    { build = "CreateRaidsSection", name = "Raids" },
    { build = "CreateCollectiblesSection", name = "Collectibles" },
    { build = "CreateMapIconsSection", name = "Map Icons" },
}

-- ----------------------------------------------------------------------------
-- 3. Module / Mixin / UI Definitions
-- ----------------------------------------------------------------------------
local SettingsPanel = {
    panel = nil,
    category = nil,
}

--- Creates and registers the Journal Settings panel in WoW's AddOn Options.
function SettingsPanel:Init()
    if self.panel then
        return
    end

    local panel = CreateFrame("Frame", nil)
    panel.name = Constants.SETTINGS.CATEGORY_NAME
    self.panel = panel

    self:CreateHeader(panel)

    -- Scrollable body container for settings content
    local scrollFrame = ns.UI.ScrollFrame:Create(panel)
    scrollFrame:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -66)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -26, 4)
    self.scrollFrame = scrollFrame
    -- Opens at the top each time (a section link still scrolls to its section once the page shows)
    panel:HookScript("OnHide", function()
        ns.UI.ScrollFrame:ResetAll(panel)
    end)

    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(580, BODY_HEIGHT)
    scrollFrame:SetScrollChild(scrollChild)
    self.scrollChild = scrollChild

    -- Each section sits under the one before it; the banner leads
    local above = { region = self:CreateCatalogDisclaimerBanner(scrollChild), inset = 0 }
    local listed = {}
    for _, section in ipairs(SECTIONS) do
        local header
        header, above = self[section.build](self, scrollChild, above)
        if section.name then
            listed[#listed + 1] = { name = section.name, header = header }
        end
    end

    -- Filled now and on every show, so the first view is never blank
    self:Refresh()
    panel:SetScript("OnShow", function()
        self:Refresh()
    end)

    self:RegisterWithBlizzardSettings(panel, listed)
end

--- Builds the title, version badge, top-right "Reload UI" button, and horizontal divider.
--- @param panel Frame
function SettingsPanel:CreateHeader(panel)
    local icon = panel:CreateTexture(nil, "ARTWORK")
    icon:SetSize(36, 36)
    icon:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -16)
    icon:SetTexture(Styles.ASSETS.JOURNAL_ICON)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", icon, "TOPRIGHT", 12, -2)
    title:SetText(Constants.TITLE)

    local subtitle = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    subtitle:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    subtitle:SetText("Version " .. Constants.VERSION .. " • Author: " .. Styles:Colorize(Constants.AUTHOR, "GOLD"))
    Styles:TextColor(subtitle, "SETTINGS_SUBTITLE")

    local reloadBtn = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reloadBtn:SetSize(110, 24)
    reloadBtn:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -18, -22)
    reloadBtn:SetText("Reload UI")
    reloadBtn:SetScript("OnClick", function()
        ns.GameApi:PlaySound("CLICK")
        ReloadUI()
    end)
    self.ReloadButton = reloadBtn

    local divider = panel:CreateTexture(nil, "ARTWORK")
    divider:SetHeight(1)
    divider:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -64)
    divider:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -18, -64)
    divider:SetTexture(Styles.ASSETS.WHITE_8X8)
    Styles:Tint(divider, "SETTINGS_DIVIDER")
    self.HeaderDivider = divider
end

--- Builds the prominent Catalog Disclaimer banner at the very top of Settings, and returns it.
--- Informs players that WoW Forever custom content and loot drops are continuously being cataloged.
--- @param panel Frame
--- @return Frame
function SettingsPanel:CreateCatalogDisclaimerBanner(panel)
    local banner = CreateFrame("Frame", nil, panel)
    banner:SetPoint("TOPLEFT", panel, "TOPLEFT", 18, -8)
    banner:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -18, -8)
    banner:SetHeight(38)
    -- Warm dark amber-bronze, edged in gold
    self:DrawBox(banner, { fill = "SETTINGS_BANNER_FILL", top = "SETTINGS_BANNER_EDGE",
        bottom = "SETTINGS_BANNER_EDGE", sides = "SETTINGS_BANNER_SIDE", sideWidth = 2 })

    -- Left Alert / Notice Icon
    local icon = banner:CreateTexture(nil, "ARTWORK")
    icon:SetSize(20, 20)
    icon:SetPoint("LEFT", banner, "LEFT", 10, 0)
    icon:SetTexture(Styles.ASSETS.ALERT_ICON)

    -- Informative notice text
    local text = banner:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    text:SetPoint("LEFT", icon, "RIGHT", 10, 0)
    text:SetPoint("RIGHT", banner, "RIGHT", -12, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(true)
    Styles:TextColor(text, "SETTINGS_BANNER_TEXT")
    text:SetText(Styles:Colorize("World of Warcraft Forever", "GOLD") .. " introduced a lot of new items. These items "
        .. "will be added to the catalog regularly. Please report any discrepancies you notice to the "
        .. Styles:Colorize("Author", "GOLD") .. ".")
    banner.text = text
    return banner
end

--- Brings every control on the page in step with the saved settings and the modules' state.
function SettingsPanel:Refresh()
    if not self.panel then
        return
    end
    self.KeybindButton:Refresh()
    self:RefreshRows()
    self:RefreshAdvancedSearch()
    self:RefreshModuleRows()
    local width = self.scrollFrame:GetWidth()
    self.scrollChild:SetSize(width > 50 and width or 580, BODY_HEIGHT)
    self.scrollFrame:UpdateScrollChildRect()
end

--- Registers `panel` with WoW's native `Settings` API, with an entry under it for each of `sections` (in page
--- order, `{ name, header }`).
--- @param panel Frame
--- @param sections table
function SettingsPanel:RegisterWithBlizzardSettings(panel, sections)
    local category = Settings.RegisterCanvasLayoutCategory(panel, Constants.SETTINGS.CATEGORY_NAME)
    Settings.RegisterAddOnCategory(category)
    self.category = category
    ns.UI.SettingsSections:Register(category, panel, self.scrollFrame, self.scrollChild, sections)
end

--- Opens the native WoW Settings window directly to the Journal category.
function SettingsPanel:Open()
    if InCombatLockdown() then
        ns.GameApi:ShowCombatError()
        return
    end

    if not self.panel then
        self:Init()
    end
    self:Refresh()

    -- Opened from the journal: selected with its section list open (opening to the category rebuilds the list
    -- when the category is expanded, even if it was already the selected page)
    self.category:SetExpanded(true)
    -- The Settings window closes the Escape-list windows as it opens; the Journal stays open behind it
    ns.UI.MainFrame:KeepOpenWhile(function()
        Settings.OpenToCategory(self.category:GetID())
    end)
end

-- ----------------------------------------------------------------------------
-- 4. Namespace Attachment / Registration
-- ----------------------------------------------------------------------------
ns.UI.SettingsPanel = SettingsPanel
