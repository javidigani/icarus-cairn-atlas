-- IcarusVanillaPlus_CairnAtlas
-- Turns the game's own stone cairns into map markers: give a cairn a name and it appears,
-- with that name, on an atlas map that the menu (F2) opens and closes.
-- Works on its own. If the Icarus Minimap mod is installed, the cairns show there too.
-- It only reads game state. It changes nothing in the game.

local Renamed = require("renamed")
if Renamed.oldCopyIsOn(debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)[/\\][Ss]cripts[/\\]") or ".") then
    print("[IcarusVanillaPlus_CairnAtlas] " .. Renamed.MESSAGE .. "\n")
    return
end

-- What a player can change, in IcarusVanillaPlus_CairnAtlas_settings.txt in ue4ss\Mods (options.lua).
local OPTIONS = {
    { "CAIRNS_ON_MINIMAP", true, "Show the cairns on Icarus Minimap, if you have that mod: true or false. The minimap's settings window has a checkbox for it." },
}

local Cairns = require("cairns")
local Atlas = require("atlas")
local Minimap = require("minimap")
local UI = require("ui")
local Players = require("players")
local Identity = require("identity")
local Fog = require("fog")
local MapData = require("mapdata")
local Tracker = require("tracker")
local Keep = require("keep")
local Options = require("options")
local Bar = require("bar")
local Menu = require("menu")

local function log(msg) print("[IcarusVanillaPlus_CairnAtlas] " .. msg .. "\n") end
Cairns.log, UI.log, Tracker.log, Identity.log, Fog.log, Keep.log, Options.log = log, log, log, log, log, log, log

local function modDir()
    local src = debug.getinfo(1, "S").source:gsub("^@", "")
    return src:match("^(.*)[/\\][Ss]cripts[/\\]") or "."
end
Cairns.file, Cairns.oldFile = Keep.path(modDir(), "cairns.txt"), modDir() .. "/cairns.txt"
Keep.find(Cairns.file, Cairns.oldFile)      -- moves an older version's file out at once
Atlas.fogFile = modDir() .. "\\fog.png"

local cfg = Options.load(modDir(), OPTIONS)
local onMinimap = cfg.CAIRNS_ON_MINIMAP

Minimap.tell(onMinimap)

local open = false
local marks = {}
local lastError = nil

local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end

local function try(where, fn, ...)
    local ok, res = pcall(fn, ...)
    if ok then return res end
    local msg = where .. " failed: " .. tostring(res)
    if msg ~= lastError then lastError = msg; log(msg) end
end

-- The local player's controller, looked up fresh each time: the game frees actors on map
-- changes and respawns, and touching a freed one crashes the game. The engine object
-- lives as long as the game, so it is safe to keep.
local engine = nil
local function localController()
    if not valid(engine) then engine = FindFirstOf("GameEngine") end
    if not valid(engine) then return nil end
    local ok, pc = pcall(function()
        return engine.GameViewport.GameInstance.LocalPlayers[1].PlayerController
    end)
    return ok and valid(pc) and pc or nil
end

-- Where you are, or nil while there is no world. Without a character (respawning),
-- x is missing.
local function gather()
    local pc = localController()
    if not pc then return nil end
    local world, pawn = pc:GetWorld(), pc.Pawn
    if not valid(world) then return nil end
    local info = {
        pc = pc, world = world, worldId = world:GetAddress(), map = world:GetFName():ToString(),
        menuOpen = pc.bShowMouseCursor == true and not Menu.isOpen(),
    }
    if valid(pawn) then
        local loc = pawn:K2_GetActorLocation()
        info.x, info.y, info.yaw = loc.X, loc.Y, pc:GetControlRotation().Yaw
    end
    return info
end

-- Read the cairns once a second.
LoopInGameThreadWithDelay(1000, function()
    local info = try("reading the game", gather)
    if not info then marks = {}; return end
    if not info.x then return end
    marks = try("reading cairns", Cairns.get, info.world, info.map, info.x, info.y) or {}
end)

-- Build the hidden atlas bit by bit after you join, so that it opens at once.
LoopInGameThreadWithDelay(100, function()
    if open or Atlas.isShown() then return end
    local info = try("reading the game", gather)
    if not info or not info.x or info.menuOpen or Atlas.isReady(info.worldId) then return end
    try("preparing the atlas", Atlas.prepare, info)
end)

-- Keep the fog of war up to date in small steps, also while the atlas is closed.
LoopInGameThreadWithDelay(100, function()
    local info = try("reading the game", gather)
    local m = info and info.x and MapData[info.map]
    if not m then return end
    try("reading the fog", Fog.tick, info, m)
    try("drawing the fog", Atlas.drawFog, info)
end)

-- The open atlas is updated ten times a second, but opens and closes on the next frame.
local lastAtlas = 0
local function atlasTick()
    local shown = Atlas.isShown()
    if not open and not shown then return end
    local now = os.clock()
    if open == shown and not Atlas.isLoading() and now - lastAtlas < 0.1 then return end
    lastAtlas = now
    local info = try("reading the game", gather)
    -- A game menu, or losing your character, closes the atlas.
    if not info or info.menuOpen or not info.x then open = false end
    if open then
        local ok, color, others = pcall(Players.get, info)
        if ok then info.color, info.others = color, others
        else UI.warnOnce("players", "reading players failed: " .. tostring(color)) end
    end
    try("atlas", Atlas.update, info, open, marks)
end

-- The minimap's settings window has a checkbox for the cairns.
local function readChoice()
    local wanted = Minimap.wanted()
    if wanted == nil or wanted == onMinimap then return end
    onMinimap = wanted
    Minimap.tell(onMinimap)
    Options.save("CAIRNS_ON_MINIMAP", onMinimap)
    log("cairns on the minimap " .. (onMinimap and "ON" or "OFF"))
end

-- The minimap scrolls smoothly, so its cairns follow every frame, but only while it shows.
local function minimapTick()
    local view = onMinimap and #marks > 0 and try("finding the minimap", Minimap.view) or nil
    if not view and not Minimap.isBuilt() then return end
    try("minimap cairns", Minimap.update, try("reading the game", gather), view, marks)
end

local function everyFrame()
    atlasTick()
    try("reading the choice", readChoice)
    minimapTick()
end
if EngineTickAvailable then
    LoopInGameThreadAfterFrames(1, everyFrame)
else
    LoopInGameThreadWithDelay(16, everyFrame)
end

Bar.start()
Menu.start({ mod = "CairnAtlas", folder = modDir(), log = log, entries = {
    { id = "atlas", name = "Cairn atlas", icon = "cairn-atlas",
        showing = function() return open end, choose = function() open = not open end },
} })
log("loaded (" .. Menu.key .. " opens the atlas)")
