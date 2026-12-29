-- Finds the living game objects of a class. The game tells us (NotifyOnNewObject) whenever one
-- is created. From then on the game is asked for its own list of living actors of that class,
-- which is quick. So there is no need to scan every object in the game (FindAllOf), and no
-- object is kept between calls, because the game can free it and touching a freed one crashes.
--
-- If the game's list can't be used, objects are looked up by name instead. That is quick
-- for a living object, but looking up a deleted one stops the game for about 50 ms.

local Tracker = { log = function(_) end }

local lists = {}   -- key -> { names = {path=true}, class = path, filter = fn, short = "ClassName" }
local works = nil      -- the game's lists can be used. nil: not tried yet
local wrapped = false  -- list entries are parameters, with the object inside

local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end

local function pathOf(obj)
    local full = obj:GetFullName()            -- "ClassName /Path/To.Object"
    return full and full:match("^%S+%s+(.+)$") or nil
end

local function className(obj)
    local ok, n = pcall(function() return obj:GetClass():GetFName():ToString() end)
    return ok and n or ""
end

local function consider(list, obj)
    local okP, path = pcall(pathOf, obj)
    if not okP or not path or path:find("Default__", 1, true) then return end
    if list.filter and not list.filter(className(obj), path) then return end
    list.names[path] = true
end

-- The living actors of a class, as the game lists them. context: any object in the world.
local function ask(context, class)
    local out = {}
    StaticFindObject("/Script/Engine.Default__GameplayStatics"):GetAllActorsOfClass(context, class, out)
    out = out.OutActors or out
    if type(out) == "table" then return out end
    local list = {}
    out:ForEach(function(i, entry) list[i] = entry end)
    return list
end

-- Tries the lists with a class that always has an actor: the player's controller.
local function try(controller)
    local ok, err = pcall(function()
        local me = controller:GetAddress()
        for _, entry in ipairs(ask(controller, StaticFindObject("/Script/Engine.PlayerController"))) do
            wrapped = tostring(entry:type()):find("UnrealParam") ~= nil
            local actor = entry
            if wrapped then actor = entry:get() end
            if actor:GetAddress() == me then return end
        end
        error("the list doesn't hold the controller")
    end)
    works = ok
    Tracker.log(ok and "actor lists: from the game" or "actor lists: by name, because: " .. tostring(err))
end

-- key: name of the list. watch: native class to watch, e.g. "/Script/Icarus.Deployable".
-- class: path of the class to list. short: its name for the one-off seed scan.
-- filter(className, path): optional, picks the wanted class among the watched ones.
function Tracker.add(key, watch, class, short, filter)
    local list = { names = {}, class = class, filter = filter, short = short }
    lists[key] = list
    local ok, err = pcall(NotifyOnNewObject, watch, function(obj) pcall(consider, list, obj) end)
    if not ok then Tracker.log("tracker: cannot watch " .. watch .. ": " .. tostring(err)) end
end

-- One full scan to pick up objects that existed before we started watching
-- (call once per world, not per frame).
function Tracker.seed(key)
    local list = lists[key]
    if not list then return end
    for _, obj in ipairs(FindAllOf(list.short) or {}) do
        if valid(obj) then consider(list, obj) end
    end
end

local function eachByName(list, fn)
    for path in pairs(list.names) do
        local obj = StaticFindObject(path)
        if valid(obj) then fn(obj) else list.names[path] = nil end
    end
end

-- Calls fn(obj) for every living object of the list. controller: the local player's.
function Tracker.each(key, controller, fn)
    local list = lists[key]
    -- None was ever created in this world. The class may not be loaded then, and
    -- looking up something that isn't there is slow.
    if not list or next(list.names) == nil then return end
    if works == nil then try(controller) end
    if not works then return eachByName(list, fn) end
    local class = StaticFindObject(list.class)
    if not valid(class) then list.names = {}; return end   -- unloaded, so no object is left
    for _, entry in ipairs(ask(controller, class)) do
        local actor = entry
        if wrapped then actor = entry:get() end
        if valid(actor) then fn(actor) end
    end
end

-- Forgets everything, for a new world.
function Tracker.clear(key) lists[key].names = {} end

return Tracker
