-- The atlas: the whole map in the middle of the screen with every named cairn on it.
-- It uses the game's own map tiles and icons, so no images ship with the mod. Sizes are
-- fractions of the screen.

local MapData = require("mapdata")
local UI = require("ui")
local Identity = require("identity")
local Fog = require("fog")

local Atlas = { fogFile = nil }

local SIZE_FRAC   = 0.80    -- map size, fraction of screen height
local FRAME_FRAC  = 0.006   -- frame thickness, fraction of the map size
local CAIRN_FRAC  = 0.020   -- cairn badge size
local PLAYER_FRAC = 0.036   -- player arrow size, larger than a badge so both show
local LABEL_FRAC  = 0.007   -- cairn name text size
local HINT_FRAC   = 0.012   -- text size of the hint shown when there are no cairns
local TITLE       = "CAIRN ATLAS"
local TITLE_FRAC  = 0.022   -- title text size
local TITLE_Y     = 0.045   -- title centre, from the top of the map (the dark area outside the playable map)
local TITLE_ALPHA = 0.4     -- 0 invisible, 1 solid
local MAX_LABEL   = 40      -- longer names are shortened

local FOG_COLOR   = { R = 0.008, G = 0.009, B = 0.011, A = 1 }
local FOG_SECONDS = 5       -- redraw changed fog at most this often

local PLAYER_ICON = "/Game/Assets/2DArt/UI/Icons/Icon_PlayerP.Icon_PlayerP"
local ICON_ANGLE_OFFSET = 90    -- turns the player icon to point the way you look
local EMPTY_TEXT = "No named cairns yet. Build a stone cairn and give it a name."

local ui = nil      -- the open atlas

local function addTitle(u)
    local font, face = UI.headingFont()   -- looked up before the atlas adds text of its own
    local tb, slot = UI.newLabel(u, math.max(10, math.floor(u.size * TITLE_FRAC)))
    if font then
        pcall(function()
            local f = tb.Font
            tb:SetFont({ FontObject = font, TypefaceFontName = FName(face), Size = f.Size })
        end)
    end
    tb:SetText(FText(TITLE))
    tb:SetColorAndOpacity({ SpecifiedColor = { R = 1, G = 1, B = 1, A = TITLE_ALPHA }, ColorUseRule = 0 })
    slot:SetAlignment({ X = 0.5, Y = 0.5 })
    slot:SetPosition({ X = u.size / 2, Y = u.size * TITLE_Y })
end

-- A player arrow in that player's colour, pointing where they look.
local function drawPlayer(u, mk, m, p, color)
    local k, s = u.size / (m.maxX - m.minX), u.size * PLAYER_FRAC
    UI.place(mk.slot, (p.x - m.minX) * k - s / 2, (p.y - m.minY) * k - s / 2, s, s)
    mk.img:SetRenderTransformAngle(p.yaw + ICON_ANGLE_OFFSET)
    local key = table.concat(color, ",", 1, 3)
    if mk.color ~= key then
        mk.color = key
        mk.img:SetColorAndOpacity(Identity.linear(color[1], color[2], color[3]))
    end
end

local function newPlayer(u, z)
    local mk = {}
    mk.img, mk.slot = UI.newImage(u, u.panel, "Player", PLAYER_ICON, z)
    return mk
end

-- Building the atlas in one go freezes the game for a moment, mostly from loading the map
-- tiles. So it is built once per world in small steps while you play, kept hidden, and
-- the menu only shows it.
local function start(info, m)
    local vw, vh = UI.screen(info.pc)
    if not vw then return nil end
    local size = math.floor(vh * SIZE_FRAC)
    local u = UI.newPanel(info, math.floor((vw - size) / 2), math.floor((vh - size) / 2), size,
        math.max(2, math.floor(size * FRAME_FRAC)), 7)
    UI.show(u.widget, false)
    u.screen = vw .. "x" .. vh
    u.fontSize = math.max(6, math.floor(size * LABEL_FRAC))
    u.others = {}
    u.shown, u.total, u.slowest = false, 0, 0

    -- The fog of war: a plain dark cover over everything, until its image is ready.
    local img, slot = UI.newImage(u, u.panel, "Fog", nil, UI.Z_FOG)
    img:SetColorAndOpacity(FOG_COLOR)
    UI.place(slot, 0, 0, size, size)
    u.fog = { img = img, version = 0, drawnAt = 0 }

    u.steps = {
        function() addTitle(u) end,
        function()
            u.me = newPlayer(u, UI.Z_ME)
            local slot
            u.empty, slot = UI.newLabel(u, math.max(8, math.floor(size * HINT_FRAC)))
            u.empty:SetText(FText(EMPTY_TEXT))
            slot:SetAlignment({ X = 0.5, Y = 1 })
            slot:SetPosition({ X = size / 2, Y = size * 0.98 })
        end,
    }
    -- Tile "x,y" covers column x and row (n-1-y), and its texture is stored a quarter
    -- turn anticlockwise, so it is drawn rotated 90 degrees.
    local w = size / m.n
    for key, path in pairs(m.tiles) do
        local x, y = key:match("^(%d+),(%d+)$")
        u.steps[#u.steps + 1] = function()
            local img, slot = UI.newImage(u, u.panel, "Tile", path)
            img:SetRenderTransformAngle(90)
            UI.place(slot, tonumber(x) * w, (m.n - 1 - tonumber(y)) * w, w + 1, w + 1) -- +1 hides seams
        end
    end
    u.next = 1
    return u
end

local function ready() return ui ~= nil and ui.next > #ui.steps end

-- Runs the next few build steps.
local function build(count)
    for _ = 1, count do
        local step = ui.steps[ui.next]
        if not step then return end
        ui.next = ui.next + 1      -- first, so a step that fails isn't tried forever
        local t = os.clock()
        step()
        local ms = (os.clock() - t) * 1000
        ui.total, ui.slowest = ui.total + ms, math.max(ui.slowest, ms)
        if ready() then
            UI.log(string.format("atlas ready: %d steps, %.0f ms in total, slowest %.0f ms", #ui.steps, ui.total, ui.slowest))
        end
    end
end

-- Drops the atlas if it belongs to another world. A new world has already freed the old
-- widgets, so they are forgotten without being touched: touching a freed object crashes
-- the game. Returns the map data, or nil when there is nothing to draw.
local function check(info)
    if not info or (ui and ui.worldId ~= info.worldId) then ui = nil end
    if not info then return nil end
    if ui and (not UI.valid(ui.widget) or not ui.widget:IsInViewport()) then ui = nil end
    return MapData[info.map]
end

-- True once the atlas for this world is fully built.
function Atlas.isReady(worldId) return ready() and ui.worldId == worldId end

-- Builds a little more of the hidden atlas. Call it now and then while the atlas is closed.
function Atlas.prepare(info)
    local m = check(info)
    if not m then return end
    if not ui then ui = start(info, m) else build(1) end
end

-- Updates the fog image a little at a time. If anything fails, the cover or the previous fog
-- stays, so nothing unexplored shows.
function Atlas.drawFog(info)
    local m = check(info)
    if not m or not ui then return end
    local fog, version = ui.fog, Fog.version(info.worldId)
    local job = fog.job
    if not job then
        if version == fog.version or os.time() - fog.drawnAt < FOG_SECONDS then return end
        fog.job = { version = version, draw = Fog.startImage(m, Atlas.fogFile), steps = 0 }
        fog.drawnAt = os.time()
        return
    end

    job.steps = job.steps + 1
    local ok, done = pcall(job.draw)
    if ok and not done then return end
    fog.job, fog.version, fog.drawnAt = nil, job.version, os.time()
    if not ok then error("drawing the image: " .. tostring(done)) end

    local t = os.clock()
    local tex = StaticFindObject("/Script/Engine.Default__KismetRenderingLibrary"):ImportFileAsTexture2D(info.world, Atlas.fogFile)
    if not UI.valid(tex) then error("the game could not load " .. Atlas.fogFile) end
    fog.img:SetBrushFromTexture(tex, false)    -- the widget keeps the texture alive
    if not fog.shown then
        fog.shown = true
        UI.log(string.format("fog drawn in %d steps, loaded in %.0f ms", job.steps, (os.clock() - t) * 1000))
    end
end

function Atlas.isShown() return ui ~= nil and ui.shown end

-- info: where you are, or nil outside a game world. open: whether the atlas should show.
function Atlas.update(info, open, marks)
    local t = os.clock()
    local m = check(info)
    if not info then return end
    if open and not m then UI.warnOnce("map" .. info.map, "no map data for " .. info.map) end
    if not open or not m then
        if ui and ui.shown then
            ui.shown = false
            UI.show(ui.widget, false)
            UI.log("atlas closed")
        end
        return
    end

    if ui and not ui.shown then       -- opening: start over if the screen size changed
        local vw, vh = UI.screen(info.pc)
        if vw and ui.screen ~= vw .. "x" .. vh then ui.widget:RemoveFromParent(); ui = nil end
    end
    ui = ui or start(info, m)
    if not ui then return UI.warnOnce("screen", "atlas: the screen size isn't known yet") end
    -- Opened before it was ready: finish quickly, a few tiles per frame.
    if not ready() then build(ui.next <= 2 and 2 or 4) end

    if ui.me then
        drawPlayer(ui, ui.me, m, info, info.color or { 255, 255, 255 })
        UI.show(ui.empty, #marks == 0)
    end
    local others = info.others or {}
    for i, p in ipairs(others) do
        ui.others[i] = ui.others[i] or newPlayer(ui, UI.Z_PLAYER)
        drawPlayer(ui, ui.others[i], m, p, p.color)
        UI.show(ui.others[i].img, true)
    end
    for i = #others + 1, #ui.others do UI.show(ui.others[i].img, false) end

    local k, icon = ui.size / (m.maxX - m.minX), math.max(10, math.floor(ui.size * CAIRN_FRAC))
    local n = 0
    for _, c in ipairs(marks) do
        if Fog.shows(info.worldId, c.x, c.y) then
            n = n + 1
            UI.drawCairn(ui, n, (c.x - m.minX) * k, (c.y - m.minY) * k, c.name, icon, ui.fontSize, MAX_LABEL, true)
        end
    end
    UI.hideCairnsAfter(ui, n)

    if not ui.shown then
        ui.shown = true
        UI.show(ui.widget, true)
        UI.log(string.format("atlas opened in %.1f ms: %s, %d named cairns%s", (os.clock() - t) * 1000,
            info.map, #marks, ready() and "" or ", still loading tiles"))
    end
end

-- True while the open atlas still has tiles to load, so it should be updated every frame.
function Atlas.isLoading() return ui ~= nil and ui.shown and not ready() end

return Atlas
