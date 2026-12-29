-- Finds every stone cairn that a player has named. Unnamed cairns, and those still called
-- by the default name the game gives a new cairn, are ignored. The name
-- is the cairn's own, saved and shared by the game, so everyone sees the same markers.
--
-- A dedicated server only sends cairns within about 1 km, so named cairns you have seen
-- are remembered per prospect in IcarusVanillaPlus_CairnAtlas_cairns.txt in ue4ss\Mods (keep.lua).

local SAME_PLACE = 50         -- a cairn within 50 cm of a remembered one is the same cairn
local GONE_RADIUS = 30000     -- forget a remembered cairn that is missing within 300 m of you...
local GONE_SECONDS = 15       -- ...for this long (gives the server time to send it)
local PICKED_UP_SECONDS = 2   -- the same, for a cairn that was there earlier in this session

local CLASS = "BP_Stone_Cairn_C"
local FOLDER = "/Game/BP/Objects/World/Items/Deployables/Decorations/BP_Stone_Cairn."
local DEFAULT_OBJECT = FOLDER .. "Default__BP_Stone_Cairn_C"
local ENGLISH_DEFAULT = "Waystone"   -- a new cairn's name, if the game's own default can't be read

local Tracker = require("tracker")
local Keep = require("keep")

local Cairns = { log = function(_) end, file = nil, oldFile = nil }

Tracker.add("cairns", "/Script/Icarus.Deployable", FOLDER .. "BP_Stone_Cairn_C", CLASS, function(cls) return cls == CLASS end)

local marks = {}              -- named cairns: { x, y, z, name, missingSince }
local world, prospect = nil, nil
local logged = {}

local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end

local function logOnce(key, msg)
    if not logged[key] then logged[key] = true; Cairns.log(msg) end
end

-- One line, no surrounding space. Blank names become "". The bytes are listed because
-- %s can match part of a UTF-8 character in some Windows locales.
local function clean(s)
    return (s:gsub("[\0-\32\127]+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- The name every new cairn starts with, in the game's language. It can only be read while there
-- is a cairn: without one the game may not have loaded it, and looking for it would be slow.
local defaultName = nil
local function isDefaultName(name, cairnExists)
    if not defaultName and cairnExists then
        local ok, s = pcall(function() return StaticFindObject(DEFAULT_OBJECT).Title:ToString() end)
        s = ok and type(s) == "string" and clean(s) or ""
        if s ~= "" then
            defaultName = s
            Cairns.log("cairns: the default name is '" .. s .. "', cairns called that stay hidden")
        end
    end
    return name == defaultName or name == ENGLISH_DEFAULT
end

-- A cairn in an inventory still exists as an object, parked at the centre of the world.
local function isParked(x, y, z)
    return math.abs(x) < 100 and math.abs(y) < 100 and math.abs(z) < 100
end

-- Where the game says an item is (EIcarusItemContext).
local IN_WORLD, IN_HAND, ON_BACK, PLACED = 1, 2, 3, 5
local seenPlaced = false

-- True for a cairn that stands in the world: not in an inventory, carried or dropped.
local function isPlaced(a, x, y, z, name)
    local ok, context = pcall(function() return a.SpawnedContext end)
    context = ok and tonumber(context) or nil
    if context == PLACED then seenPlaced = true end
    local placed = not isParked(x, y, z) and context ~= IN_HAND and context ~= ON_BACK
    -- A dropped cairn is "in the world". Only trust that once a placed one has shown that
    -- the game marks those differently, so that placed cairns are never lost to a wrong guess.
    if context == IN_WORLD and seenPlaced then placed = false end
    logOnce(string.format("context %s %s %s", name, tostring(context), tostring(placed)),
        string.format("cairns: '%s' has item context %s, %s", name, tostring(context),
            placed and "counted as placed" or "not placed, ignored"))
    return placed
end

local function findMark(x, y, z)
    for i, m in ipairs(marks) do
        if math.abs(m.x - x) <= SAME_PLACE and math.abs(m.y - y) <= SAME_PLACE
            and math.abs(m.z - z) <= SAME_PLACE then return i, m end
    end
end

-- The file: one line per cairn, "prospect <tab> x <tab> y <tab> z <tab> name".
local function readFile()
    local rows = {}
    local name = Cairns.file and Keep.find(Cairns.file, Cairns.oldFile)
    local fh = name and io.open(name, "r")
    if not fh then return rows end
    for line in fh:lines() do
        local p, x, y, z, name = line:match("^([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\t]+)\t([^\r]+)")
        x, y, z = tonumber(x), tonumber(y), tonumber(z)
        if x and y and z then rows[#rows + 1] = { p = p, x = x, y = y, z = z, name = name } end
    end
    fh:close()
    return rows
end

local function save()
    if not Cairns.file or not prospect then return end
    local lines = {}
    local function add(p, m)
        lines[#lines + 1] = string.format("%s\t%.0f\t%.0f\t%.0f\t%s\n", p, m.x, m.y, m.z, m.name)
    end
    for _, r in ipairs(readFile()) do
        if r.p ~= prospect then add(r.p, r) end
    end
    for _, m in ipairs(marks) do add(prospect, m) end
    local tmp = Cairns.file .. ".tmp"
    local fh = io.open(tmp, "w")
    if not fh then return logOnce("save", "cairns: cannot write " .. tmp) end
    fh:write(table.concat(lines))
    fh:close()
    os.remove(Cairns.file)
    os.rename(tmp, Cairns.file)
end

-- Which prospect this is. The server may send it a moment after you join; until then
-- cairns are shown but not saved.
local function findProspect(worldObj, map)
    local ok, id = pcall(function()
        return worldObj.GameState.ReplicatedActiveProspect.ProspectID:ToString()
    end)
    if not ok or type(id) ~= "string" then return nil end
    id = clean(id)
    if id == "" then return nil end
    return map .. "/" .. id
end

local function loadRemembered()
    local n = 0
    for _, r in ipairs(readFile()) do
        if r.p == prospect and not isDefaultName(r.name) and not isParked(r.x, r.y, r.z) and not findMark(r.x, r.y, r.z) then
            marks[#marks + 1] = { x = r.x, y = r.y, z = r.z, name = r.name }
            n = n + 1
        end
    end
    Cairns.log(string.format("cairns: prospect %s, %d remembered", prospect, n))
end

local function scan(controller, px, py)
    local now, changed = os.time(), false
    local live = {}           -- marks whose cairn is loaded right now
    Tracker.each("cairns", controller, function(a)
        local ok, x, y, z, name = pcall(function()
            local l = a:K2_GetActorLocation()
            return l.X, l.Y, l.Z, a.Title:ToString()
        end)
        if not ok then return logOnce("read", "cairns: could not read a cairn: " .. tostring(x)) end
        name = clean(name)
        if isDefaultName(name, true) then name = "" end
        if name ~= "" and not isPlaced(a, x, y, z, name) then return end
        local i, m = findMark(x, y, z)
        if name == "" then
            if m then table.remove(marks, i); changed = true end
            return
        end
        if not m then
            m = { x = x, y = y, z = z, name = name }
            marks[#marks + 1] = m
            changed = true
            Cairns.log(string.format("cairns: found '%s' %.0f m away", name,
                math.sqrt((x - px) ^ 2 + (y - py) ^ 2) / 100))
        elseif m.name ~= name then
            m.name = name
            changed = true
        end
        live[m] = true
        m.seen = true
    end)
    -- A remembered cairn that should be loaded this close to you but isn't was removed.
    for i = #marks, 1, -1 do
        local m = marks[i]
        local near = (m.x - px) ^ 2 + (m.y - py) ^ 2 < GONE_RADIUS ^ 2
        if live[m] or not near then
            m.missingSince = nil
        elseif not m.missingSince then
            m.missingSince = now
        elseif now - m.missingSince >= (m.seen and PICKED_UP_SECONDS or GONE_SECONDS) then
            table.remove(marks, i)
            changed = true
        end
    end
    if changed then save() end
end

-- Reads all cairns once and returns the named ones: a list of { x, y, z, name }.
-- Call it about once a second, not every frame.
function Cairns.get(controller, worldObj, map, px, py)
    local address = worldObj:GetAddress()
    if address ~= world then
        world, prospect, marks = address, nil, {}
        Tracker.clear("cairns")
        local ok, err = pcall(Tracker.seed, "cairns")
        if not ok then Cairns.log("cairns: seed scan failed: " .. tostring(err)) end
    end
    local p = findProspect(worldObj, map)
    if p and p ~= prospect then
        if prospect then marks = {} end   -- moved to another prospect
        prospect = p
        loadRemembered()
        save()
    end
    scan(controller, px, py)
    return marks
end

return Cairns
