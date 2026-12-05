local _, ns = ...

-- Blizzard's exploration, fog and blob overlays end just below 2016, where Questie puts its own icons
-- (QuestieMap.utils.SetDrawOrder); the bottom band starts there so no managed pin sinks under them.
local BOTTOM_BAND_FRAME_LEVEL = 2016
local BAND_SIZE = 20

local function findLayerIndex(layerOrder, source)
    for layerIndex, layerSource in ipairs(layerOrder) do
        if layerSource == source then
            return layerIndex
        end
    end
    error("Source is missing from the layer order: " .. tostring(source))
end
local function resolveBandFrameLevel(source)
    ns.RememberSource(source)
    local layerOrder = ns.db.worldMapLayerOrder
    return BOTTOM_BAND_FRAME_LEVEL + (#layerOrder - findLayerIndex(layerOrder, source)) * BAND_SIZE
end

local function applyQuestieIconFrameLevel(icon)
    local offsetInBand = (icon:GetFrameLevel() - BOTTOM_BAND_FRAME_LEVEL) % BAND_SIZE
    icon:SetFixedFrameLevel(false)
    icon:SetFrameLevel(resolveBandFrameLevel(ns.Source.QUESTIE) + offsetInBand)
    icon:SetFixedFrameLevel(true)
end
local function applyPinFrameLevel(pin, source)
    if source ~= ns.Source.QUESTIE then
        pin:SetFrameLevel(resolveBandFrameLevel(source))
    elseif pin.icon then
        applyQuestieIconFrameLevel(pin.icon)
    end
end
local function refreshPinFrameLevel(pin)
    local source = ns.ClassifyWorldMapPin(pin)
    if source ~= nil then
        applyPinFrameLevel(pin, source)
    end
end

local pinsHiddenByMapManager = setmetatable({}, { __mode = "k" })
local function applyPinVisibility(pin, source, category)
    if not ns.IsPinVisible(ns.Surface.WORLD_MAP, source, category) then
        pinsHiddenByMapManager[pin] = true
        pin:Hide()
    elseif pinsHiddenByMapManager[pin] then
        pinsHiddenByMapManager[pin] = nil
        pin:Show()
    end
end

local hookedPins = setmetatable({}, { __mode = "k" })
local function refreshPin(pin)
    local source, category, categoryTexture = ns.ClassifyWorldMapPin(pin)
    if source == nil then
        return
    end
    ns.RememberSource(source, category, categoryTexture)
    applyPinFrameLevel(pin, source)
    applyPinVisibility(pin, source, category)
    if not hookedPins[pin] then
        hookedPins[pin] = true
        -- The map re-applies its own level to every pin when the canvas zooms.
        hooksecurefunc(pin, "ApplyFrameLevel", refreshPinFrameLevel)
        -- Pins are pooled: the map shows a reused pin and hands it new content without acquiring a new frame.
        hooksecurefunc(pin, "OnAcquired", refreshPin)
        pin:HookScript("OnShow", refreshPin)
    end
end

local function refreshAllPins()
    for template in pairs(WorldMapFrame.pinPools) do
        for pin in WorldMapFrame:EnumeratePinsByTemplate(template) do
            refreshPin(pin)
        end
    end
end
function ns.RefreshWorldMap()
    local layerOrder = ns.db.worldMapLayerOrder
    local layerCountBefore = #layerOrder
    refreshAllPins()
    -- A source seen for the first time is appended and shifts every band, so pins levelled before it are stale.
    if #layerOrder ~= layerCountBefore then
        refreshAllPins()
    end
end

local isRefreshScheduled = false
local function scheduleRefreshWorldMap()
    if isRefreshScheduled then
        return
    end
    isRefreshScheduled = true
    C_Timer.After(0, function()
        isRefreshScheduled = false
        ns.RefreshWorldMap()
    end)
end

local function hookQuestieDrawOrder()
    local questieMap = QuestieLoader and QuestieLoader:ImportModule("QuestieMap")
    if not questieMap then
        return
    end
    local questieHbdPins = QuestieLoader:ImportModule("HBDPins")
    hooksecurefunc(questieMap.utils, "SetDrawOrder", function(icon)
        if questieHbdPins.worldmapPins[icon] then
            applyQuestieIconFrameLevel(icon)
        end
    end)
end

function ns.EnableWorldMap()
    hooksecurefunc(WorldMapFrame, "AcquirePin", scheduleRefreshWorldMap)
    WorldMapFrame:HookScript("OnShow", scheduleRefreshWorldMap)
    if type(WorldMapFrame.OnCanvasScaleChanged) == "function" then
        hooksecurefunc(WorldMapFrame, "OnCanvasScaleChanged", scheduleRefreshWorldMap)
    end
    hookQuestieDrawOrder()
end
