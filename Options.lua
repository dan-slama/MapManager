local _, ns = ...

local Surface = ns.Surface
local ADDON_TITLE = "MapManager"
local ADDON_ICON = "Interface\\Icons\\INV_Misc_Map_01"
local FALLBACK_SOURCE_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"
local FRAME_NAME = "MapManagerOptionsFrame"
local FRAME_WIDTH = 360
local FRAME_HEIGHT = 480
local ROW_HEIGHT = 26
local ROW_WIDTH = FRAME_WIDTH - 46
local EXPAND_BUTTON_SIZE = 16
local SOURCE_ICON_SIZE = 20
local CATEGORY_ICON_SIZE = 16
local CATEGORY_INDENT = 24
local ARROW_BUTTON_SIZE = 20
local MINIMAP_COLUMN_RIGHT_OFFSET = -(2 * ARROW_BUTTON_SIZE + 8)
local WORLD_MAP_COLUMN_RIGHT_OFFSET = MINIMAP_COLUMN_RIGHT_OFFSET - 44

local SurfaceLabel = {
    [Surface.WORLD_MAP] = "world map",
    [Surface.MINIMAP] = "minimap",
}

local function attachTooltip(frame, title, text)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        if text ~= nil then
            GameTooltip:AddLine(text, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", GameTooltip_Hide)
end

local getAddOnMetadata = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata
local function resolveSourceIcon(source)
    -- A source is whatever name an addon registered its pins under, which is not always an installed addon name,
    -- and the metadata lookup throws for unknown names on some clients.
    local isKnownAddon, iconTexture = pcall(getAddOnMetadata, source, "IconTexture")
    return isKnownAddon and iconTexture or FALLBACK_SOURCE_ICON
end
local function formatCategoryLabel(category)
    return (category:gsub("^%l", string.upper))
end

local function createCheckButton(row, rightOffset)
    local checkButton = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    checkButton:SetSize(ROW_HEIGHT, ROW_HEIGHT)
    checkButton:SetPoint("RIGHT", row, "RIGHT", rightOffset, 0)
    return checkButton
end
local function createArrowButton(row, direction, rightOffset)
    local button = CreateFrame("Button", nil, row)
    button:SetSize(ARROW_BUTTON_SIZE, ARROW_BUTTON_SIZE)
    button:SetPoint("RIGHT", row, "RIGHT", rightOffset, 0)
    button:SetNormalTexture("Interface\\Buttons\\UI-ScrollBar-Scroll" .. direction .. "Button-Up")
    button:SetPushedTexture("Interface\\Buttons\\UI-ScrollBar-Scroll" .. direction .. "Button-Down")
    button:SetDisabledTexture("Interface\\Buttons\\UI-ScrollBar-Scroll" .. direction .. "Button-Disabled")
    button:SetHighlightTexture("Interface\\Buttons\\UI-ScrollBar-Scroll" .. direction .. "Button-Highlight", "ADD")
    return button
end
local function createRow(content)
    local row = CreateFrame("Frame", nil, content)
    row:SetSize(ROW_WIDTH, ROW_HEIGHT)
    row.background = row:CreateTexture(nil, "BACKGROUND")
    row.background:SetAllPoints(row)
    row.background:SetColorTexture(1, 1, 1, 0.06)
    row.expandButton = CreateFrame("Button", nil, row)
    row.expandButton:SetSize(EXPAND_BUTTON_SIZE, EXPAND_BUTTON_SIZE)
    row.expandButton:SetPoint("LEFT", row, "LEFT", 2, 0)
    row.expandButton:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.label = row:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    row.label:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.label:SetPoint("RIGHT", row, "RIGHT", WORLD_MAP_COLUMN_RIGHT_OFFSET - ROW_HEIGHT, 0)
    row.label:SetJustifyH("LEFT")
    row.label:SetWordWrap(false)
    row.worldMapCheckButton = createCheckButton(row, WORLD_MAP_COLUMN_RIGHT_OFFSET)
    row.minimapCheckButton = createCheckButton(row, MINIMAP_COLUMN_RIGHT_OFFSET)
    row.moveDownButton = createArrowButton(row, "Down", 0)
    row.moveUpButton = createArrowButton(row, "Up", -ARROW_BUTTON_SIZE)
    attachTooltip(row.moveUpButton, "Move up", "Draw this addon's pins above the one listed before it.")
    attachTooltip(row.moveDownButton, "Move down", "Draw this addon's pins below the one listed after it.")
    return row
end

local expandedSources = {}
local function buildEntries()
    local entries = {}
    local layerOrder = ns.db.worldMapLayerOrder
    for layerIndex, source in ipairs(layerOrder) do
        local categories = {}
        for category in pairs(ns.db.categoriesBySource[source]) do
            table.insert(categories, category)
        end
        table.sort(categories)
        table.insert(entries, { source = source, layerIndex = layerIndex, layerCount = #layerOrder, categoryCount = #categories })
        if expandedSources[source] then
            for _, category in ipairs(categories) do
                table.insert(entries, { source = source, category = category })
            end
        end
    end
    return entries
end

local refreshOptions
local function fillSourceCheckButton(checkButton, surface, source)
    checkButton:SetChecked(ns.IsSourceVisible(surface, source))
    checkButton:Enable()
    checkButton:SetScript("OnClick", function(self)
        ns.ChangeSourceVisibility(surface, source, self:GetChecked())
        refreshOptions()
    end)
    attachTooltip(checkButton, source, "Show this addon's pins on the " .. SurfaceLabel[surface] .. ".")
end
local function fillCategoryCheckButton(checkButton, surface, source, category)
    checkButton:SetChecked(ns.IsCategoryVisible(surface, source, category))
    checkButton:SetEnabled(ns.IsSourceVisible(surface, source))
    checkButton:SetScript("OnClick", function(self)
        ns.ChangeCategoryVisibility(surface, source, category, self:GetChecked())
    end)
    attachTooltip(checkButton, formatCategoryLabel(category), "Show these " .. source .. " pins on the " .. SurfaceLabel[surface] .. ".")
end
local function fillSourceRow(row, entry)
    local source = entry.source
    local isExpanded = expandedSources[source] == true
    local hasCategories = entry.categoryCount > 0
    row.background:Show()
    row.expandButton:SetShown(hasCategories)
    row.expandButton:SetNormalTexture(isExpanded and "Interface\\Buttons\\UI-MinusButton-Up" or "Interface\\Buttons\\UI-PlusButton-Up")
    row.expandButton:SetScript("OnClick", function()
        expandedSources[source] = not isExpanded or nil
        refreshOptions()
    end)
    attachTooltip(row.expandButton, isExpanded and "Hide categories" or "Show categories", "Pick which kinds of pins from this addon are shown.")
    row.icon:SetSize(SOURCE_ICON_SIZE, SOURCE_ICON_SIZE)
    row.icon:ClearAllPoints()
    row.icon:SetPoint("LEFT", row, "LEFT", EXPAND_BUTTON_SIZE + 6, 0)
    row.icon:SetTexture(resolveSourceIcon(source))
    row.icon:Show()
    row.label:SetFontObject("GameFontNormal")
    row.label:SetText(hasCategories and not isExpanded and (source .. " |cff808080(" .. entry.categoryCount .. ")|r") or source)
    fillSourceCheckButton(row.worldMapCheckButton, Surface.WORLD_MAP, source)
    fillSourceCheckButton(row.minimapCheckButton, Surface.MINIMAP, source)
    row.moveUpButton:Show()
    row.moveUpButton:SetEnabled(entry.layerIndex > 1)
    row.moveUpButton:SetScript("OnClick", function()
        ns.MoveLayer(entry.layerIndex, -1)
        refreshOptions()
    end)
    row.moveDownButton:Show()
    row.moveDownButton:SetEnabled(entry.layerIndex < entry.layerCount)
    row.moveDownButton:SetScript("OnClick", function()
        ns.MoveLayer(entry.layerIndex, 1)
        refreshOptions()
    end)
end
local function fillCategoryRow(row, entry)
    local categoryTexture = ns.db.categoriesBySource[entry.source][entry.category]
    local hasCategoryTexture = type(categoryTexture) == "string" or type(categoryTexture) == "number"
    row.background:Hide()
    row.expandButton:Hide()
    row.icon:SetSize(CATEGORY_ICON_SIZE, CATEGORY_ICON_SIZE)
    row.icon:ClearAllPoints()
    row.icon:SetPoint("LEFT", row, "LEFT", EXPAND_BUTTON_SIZE + 6 + CATEGORY_INDENT, 0)
    row.icon:SetTexture(hasCategoryTexture and categoryTexture or nil)
    row.label:SetFontObject("GameFontHighlightSmall")
    row.label:SetText(formatCategoryLabel(entry.category))
    fillCategoryCheckButton(row.worldMapCheckButton, Surface.WORLD_MAP, entry.source, entry.category)
    fillCategoryCheckButton(row.minimapCheckButton, Surface.MINIMAP, entry.source, entry.category)
    row.moveUpButton:Hide()
    row.moveDownButton:Hide()
end

local frame
local rows = {}
refreshOptions = function()
    local entries = buildEntries()
    for entryIndex, entry in ipairs(entries) do
        local row = rows[entryIndex]
        if row == nil then
            row = createRow(frame.content)
            row:SetPoint("TOPLEFT", frame.content, "TOPLEFT", 0, -(entryIndex - 1) * ROW_HEIGHT)
            rows[entryIndex] = row
        end
        if entry.category == nil then
            fillSourceRow(row, entry)
        else
            fillCategoryRow(row, entry)
        end
        row:Show()
    end
    for rowIndex = #entries + 1, #rows do
        rows[rowIndex]:Hide()
    end
    frame.content:SetHeight(math.max(#entries * ROW_HEIGHT, 1))
end

local function createColumnHeader(optionsFrame, text, rightOffset, tooltipText)
    local header = CreateFrame("Frame", nil, optionsFrame)
    header:SetSize(44, 16)
    header:SetPoint("TOPRIGHT", optionsFrame, "TOPRIGHT", rightOffset - 36 + 9, -32)
    local label = header:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    label:SetAllPoints(header)
    label:SetText(text)
    attachTooltip(header, text, tooltipText)
end
local LEGEND_HEIGHT = 40
local function createLegend(optionsFrame)
    local legend = optionsFrame:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    legend:SetPoint("BOTTOMLEFT", optionsFrame, "BOTTOMLEFT", 14, 10)
    legend:SetPoint("BOTTOMRIGHT", optionsFrame, "BOTTOMRIGHT", -14, 10)
    legend:SetHeight(LEGEND_HEIGHT)
    legend:SetJustifyH("LEFT")
    legend:SetJustifyV("TOP")
    legend:SetText("Top of the list is drawn over the rest on the world map.\nCategories appear once an addon has shown them.")
end
local function createFrame()
    local optionsFrame = CreateFrame("Frame", FRAME_NAME, UIParent, "BasicFrameTemplateWithInset")
    optionsFrame:SetSize(FRAME_WIDTH, FRAME_HEIGHT)
    optionsFrame:SetPoint("CENTER")
    optionsFrame:SetFrameStrata("DIALOG")
    optionsFrame:SetMovable(true)
    optionsFrame:SetClampedToScreen(true)
    optionsFrame:EnableMouse(true)
    optionsFrame:RegisterForDrag("LeftButton")
    optionsFrame:SetScript("OnDragStart", optionsFrame.StartMoving)
    optionsFrame:SetScript("OnDragStop", optionsFrame.StopMovingOrSizing)
    optionsFrame:SetScript("OnShow", refreshOptions)
    optionsFrame:Hide()
    table.insert(UISpecialFrames, FRAME_NAME)
    local title = optionsFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOP", optionsFrame, "TOP", 0, -5)
    title:SetText(ADDON_TITLE)
    local addonHeader = optionsFrame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    addonHeader:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 38, -32)
    addonHeader:SetText("Addon")
    createColumnHeader(optionsFrame, "Map", WORLD_MAP_COLUMN_RIGHT_OFFSET, "Pins shown on the world map.")
    createColumnHeader(optionsFrame, "Minimap", MINIMAP_COLUMN_RIGHT_OFFSET, "Icons shown around the minimap.")
    createColumnHeader(optionsFrame, "Layer", 0, "World map draw order. The addon at the top of the list is drawn over the others.")
    local scrollFrame = CreateFrame("ScrollFrame", nil, optionsFrame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 10, -52)
    scrollFrame:SetPoint("BOTTOMRIGHT", optionsFrame, "BOTTOMRIGHT", -32, 10 + LEGEND_HEIGHT + 6)
    local content = CreateFrame("Frame", nil, scrollFrame)
    content:SetSize(ROW_WIDTH, 1)
    scrollFrame:SetScrollChild(content)
    optionsFrame.content = content
    createLegend(optionsFrame)
    return optionsFrame
end

local function toggleOptions()
    if frame == nil then
        frame = createFrame()
    end
    frame:SetShown(not frame:IsShown())
end
function ns.ToggleOptions()
    toggleOptions()
end

local function showLauncherTooltip(tooltip)
    tooltip:SetText(ADDON_TITLE)
    tooltip:AddLine("Click to show, hide and reorder map pins.", 1, 1, 1)
end

MapManagerWorldMapButtonMixin = {}
function MapManagerWorldMapButtonMixin:OnClick()
    toggleOptions()
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", self, "TOPRIGHT", 4, 0)
end
function MapManagerWorldMapButtonMixin:OnEnter()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    showLauncherTooltip(GameTooltip)
    GameTooltip:Show()
end
-- Krowi_WorldMapButtons calls Refresh on every button when the map changes.
function MapManagerWorldMapButtonMixin:Refresh()
end

local WORLD_MAP_BUTTON_TEMPLATE = "MapManagerWorldMapButtonTemplate"
local function createWorldMapButton()
    local worldMapButtons = LibStub and LibStub("Krowi_WorldMapButtons-1.4", true)
    if worldMapButtons then
        worldMapButtons:Add(WORLD_MAP_BUTTON_TEMPLATE, "BUTTON")
        return
    end
    local button = CreateFrame("Button", "MapManagerWorldMapButton", WorldMapFrame, WORLD_MAP_BUTTON_TEMPLATE)
    button:SetPoint("TOPLEFT", WorldMapFrame:GetCanvasContainer(), "TOPLEFT", 3, 0)
end
local function createMinimapButton()
    local dataBroker = LibStub and LibStub("LibDataBroker-1.1", true)
    local minimapButtons = LibStub and LibStub("LibDBIcon-1.0", true)
    if not dataBroker or not minimapButtons then
        return
    end
    local launcher = dataBroker:NewDataObject(ADDON_TITLE, {
        type = "launcher",
        icon = ADDON_ICON,
        OnClick = toggleOptions,
        OnTooltipShow = showLauncherTooltip,
    })
    minimapButtons:Register(ADDON_TITLE, launcher, ns.db.minimapButton)
end
function ns.EnableOptions()
    createWorldMapButton()
    createMinimapButton()
end
