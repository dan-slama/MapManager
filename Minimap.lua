local _, ns = ...

local GATHER_MATE_MINIMAP_PIN_NAME_PREFIX = "GatherMatePin"

local function refreshIconVisibility(icon)
    local source, category, categoryTexture = ns.ClassifyMinimapIcon(icon)
    if source == nil then
        return
    end
    ns.RememberSource(source, category, categoryTexture)
    if not ns.IsPinVisible(ns.Surface.MINIMAP, source, category) then
        icon:Hide()
    end
end

local watchedIcons = setmetatable({}, { __mode = "k" })
local function watchIcon(icon)
    if not watchedIcons[icon] then
        watchedIcons[icon] = true
        -- The owning addon shows its icon again on every position update, so hiding has to answer each show.
        icon:HookScript("OnShow", refreshIconVisibility)
    end
    refreshIconVisibility(icon)
end

local hbdPinsLibraries = {}
local function watchHbdPins(hbdPins)
    if not hbdPins then
        return
    end
    table.insert(hbdPinsLibraries, hbdPins)
    for icon in pairs(hbdPins.minimapPins) do
        watchIcon(icon)
    end
    hooksecurefunc(hbdPins, "AddMinimapIconWorld", function(_, _, icon)
        watchIcon(icon)
    end)
end

local gatherMateDisplay
local watchedGatherMatePinCount = 0
local function watchNewGatherMatePins()
    local pin = _G[GATHER_MATE_MINIMAP_PIN_NAME_PREFIX .. (watchedGatherMatePinCount + 1)]
    while pin do
        watchedGatherMatePinCount = watchedGatherMatePinCount + 1
        watchIcon(pin)
        pin = _G[GATHER_MATE_MINIMAP_PIN_NAME_PREFIX .. (watchedGatherMatePinCount + 1)]
    end
end
local function watchGatherMate()
    local aceAddon = LibStub and LibStub("AceAddon-3.0", true)
    local gatherMate = aceAddon and aceAddon:GetAddon("GatherMate2", true)
    if not gatherMate then
        return
    end
    gatherMateDisplay = gatherMate:GetModule("Display")
    hooksecurefunc(gatherMateDisplay, "UpdateMiniMap", watchNewGatherMatePins)
end

function ns.RefreshMinimap()
    for _, hbdPins in ipairs(hbdPinsLibraries) do
        hbdPins:SetMinimapObject(hbdPins.Minimap)
    end
    if gatherMateDisplay then
        gatherMateDisplay:UpdateMiniMap(true)
    end
    for icon in pairs(watchedIcons) do
        refreshIconVisibility(icon)
    end
end

function ns.EnableMinimap()
    watchHbdPins(LibStub and LibStub("HereBeDragons-Pins-2.0", true))
    watchHbdPins(QuestieLoader and QuestieLoader:ImportModule("HBDPins"))
    watchGatherMate()
end
