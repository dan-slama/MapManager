local addonName, ns = ...

---@enum MapManagerSource
local Source = {
    QUESTIE = "Questie",
    HANDY_NOTES = "HandyNotes",
    GATHER_MATE = "GatherMate2",
    ROUTES = "Routes",
}
ns.Source = Source

---@enum MapManagerWorldMapPinTemplate
local WorldMapPinTemplate = {
    QUESTIE = "HereBeDragonsPins-Questie-WorldMapPin",
    HANDY_NOTES = "HandyNotesWorldMapPinTemplate",
    GATHER_MATE = "GatherMate2WorldMapPinTemplate",
    ROUTES = "RoutesPinTemplate",
    ROUTES_TABOO = "RoutesTabooPinTemplate",
    SHARED_HBD = "HereBeDragonsPinsTemplate",
}
local GATHER_MATE_MINIMAP_PIN_NAME_PATTERN = "^GatherMatePin%d+$"

local function findSharedHbdPins()
    return LibStub and LibStub("HereBeDragons-Pins-2.0", true)
end
local function findQuestieHbdPins()
    return QuestieLoader and QuestieLoader:ImportModule("HBDPins")
end

local function resolveRefName(ref)
    if type(ref) == "string" then
        return ref
    end
    if type(ref) == "table" and type(ref.name) == "string" then
        return ref.name
    end
    return nil
end
local function findRegistryRefName(registry, icon)
    for ref, icons in pairs(registry) do
        if icons[icon] then
            return resolveRefName(ref)
        end
    end
    return nil
end

local function resolveQuestieCategory(icon)
    local data = icon.data
    if data == nil or type(data.Type) ~= "string" or data.Type == "" then
        return nil
    end
    return data.Type:lower()
end
local function findTexturePath(texture)
    return texture and texture:GetTexture()
end

function ns.ClassifyWorldMapPin(pin)
    local template = pin.pinTemplate
    if template == WorldMapPinTemplate.QUESTIE then
        return Source.QUESTIE, pin.icon and resolveQuestieCategory(pin.icon), pin.icon and findTexturePath(pin.icon.texture)
    end
    if template == WorldMapPinTemplate.HANDY_NOTES then
        return Source.HANDY_NOTES, pin.pluginName
    end
    if template == WorldMapPinTemplate.GATHER_MATE then
        return Source.GATHER_MATE, pin.nodeType, findTexturePath(pin.texture)
    end
    if template == WorldMapPinTemplate.ROUTES or template == WorldMapPinTemplate.ROUTES_TABOO then
        return Source.ROUTES, nil
    end
    if template == WorldMapPinTemplate.SHARED_HBD and pin.icon then
        local sharedHbdPins = findSharedHbdPins()
        return sharedHbdPins and findRegistryRefName(sharedHbdPins.worldmapPinRegistry, pin.icon), nil
    end
    return nil, nil
end

function ns.ClassifyMinimapIcon(icon)
    local questieHbdPins = findQuestieHbdPins()
    if questieHbdPins and questieHbdPins.minimapPins[icon] then
        return Source.QUESTIE, resolveQuestieCategory(icon), findTexturePath(icon.texture)
    end
    local sharedHbdPins = findSharedHbdPins()
    if sharedHbdPins and sharedHbdPins.minimapPins[icon] then
        if icon.pluginName then
            return Source.HANDY_NOTES, icon.pluginName
        end
        return findRegistryRefName(sharedHbdPins.minimapPinRegistry, icon), nil
    end
    local frameName = icon:GetName()
    if frameName and frameName:find(GATHER_MATE_MINIMAP_PIN_NAME_PATTERN) then
        return Source.GATHER_MATE, icon.nodeType, findTexturePath(icon.texture)
    end
    return nil, nil
end

---@enum MapManagerSurface
local Surface = {
    WORLD_MAP = "worldMap",
    MINIMAP = "minimap",
}
ns.Surface = Surface

function ns.RememberSource(source, category, categoryTexture)
    local categoriesBySource = ns.db.categoriesBySource
    if categoriesBySource[source] == nil then
        categoriesBySource[source] = {}
        table.insert(ns.db.worldMapLayerOrder, source)
    end
    if category ~= nil then
        categoriesBySource[source][category] = categoryTexture or categoriesBySource[source][category] or true
    end
end

function ns.IsSourceVisible(surface, source)
    return not ns.db.hiddenSources[surface][source]
end
function ns.IsCategoryVisible(surface, source, category)
    local hiddenCategories = ns.db.hiddenCategories[surface][source]
    return not (hiddenCategories and hiddenCategories[category])
end
function ns.IsPinVisible(surface, source, category)
    return ns.IsSourceVisible(surface, source) and (category == nil or ns.IsCategoryVisible(surface, source, category))
end

local function refreshSurface(surface)
    if surface == Surface.WORLD_MAP then
        ns.RefreshWorldMap()
    elseif surface == Surface.MINIMAP then
        ns.RefreshMinimap()
    else
        error("Unknown surface: " .. tostring(surface))
    end
end
function ns.ChangeSourceVisibility(surface, source, isVisible)
    ns.db.hiddenSources[surface][source] = not isVisible or nil
    refreshSurface(surface)
end
function ns.ChangeCategoryVisibility(surface, source, category, isVisible)
    local hiddenCategoriesBySource = ns.db.hiddenCategories[surface]
    hiddenCategoriesBySource[source] = hiddenCategoriesBySource[source] or {}
    hiddenCategoriesBySource[source][category] = not isVisible or nil
    refreshSurface(surface)
end

function ns.MoveLayer(layerIndex, indexOffset)
    local layerOrder = ns.db.worldMapLayerOrder
    local targetIndex = layerIndex + indexOffset
    if layerOrder[layerIndex] == nil or layerOrder[targetIndex] == nil then
        return
    end
    layerOrder[layerIndex], layerOrder[targetIndex] = layerOrder[targetIndex], layerOrder[layerIndex]
    ns.RefreshWorldMap()
end

local DEFAULT_WORLD_MAP_LAYER_ORDER = { Source.QUESTIE, "TomTom", Source.HANDY_NOTES, Source.GATHER_MATE, Source.ROUTES }

local function initializeDb()
    MapManagerDB = MapManagerDB or {}
    local db = MapManagerDB
    db.worldMapLayerOrder = db.worldMapLayerOrder or CopyTable(DEFAULT_WORLD_MAP_LAYER_ORDER)
    db.categoriesBySource = db.categoriesBySource or {}
    db.hiddenSources = db.hiddenSources or { [Surface.WORLD_MAP] = {}, [Surface.MINIMAP] = {} }
    db.hiddenCategories = db.hiddenCategories or { [Surface.WORLD_MAP] = {}, [Surface.MINIMAP] = {} }
    db.minimapButton = db.minimapButton or {}
    for _, source in ipairs(db.worldMapLayerOrder) do
        db.categoriesBySource[source] = db.categoriesBySource[source] or {}
    end
    ns.db = db
end

local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, loadedAddonName)
    if loadedAddonName ~= addonName then
        return
    end
    self:UnregisterEvent("ADDON_LOADED")
    initializeDb()
    ns.EnableWorldMap()
    ns.EnableMinimap()
    ns.EnableOptions()
end)

SLASH_MAPMANAGER1 = "/mapmanager"
SLASH_MAPMANAGER2 = "/mmgr"
SlashCmdList.MAPMANAGER = function()
    ns.ToggleOptions()
end
