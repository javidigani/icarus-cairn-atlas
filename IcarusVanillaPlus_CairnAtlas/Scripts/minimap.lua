-- Optional: draws the cairns on top of the Icarus Minimap mod, if that is installed.
-- The minimap says where it is through a UE4SS shared variable, "IcarusMinimap.view":
--   "visible;left;top;size;metres"  (visible 0 or 1, place and size in widget units,
--                                    metres shown across the map)
-- Without it, nothing is drawn here and the atlas works as usual.
-- The minimap's settings window has a checkbox for the cairns. It reads whether they are on from
-- "IcarusVanillaPlus_CairnAtlas.onMinimap" (1 or 0) and writes "number;1" or "number;0" to
-- "IcarusVanillaPlus_CairnAtlas.onMinimap.pick", with a new number for each click.

local UI = require("ui")

local Minimap = {}

local ICON_FRAC  = 0.065    -- cairn badge size, fraction of the minimap
local LABEL_FRAC = 0.032    -- text size, fraction of the minimap
local MAX_LABEL  = 28       -- longer names are shortened

local ui = nil

-- Where the minimap is right now: { left, top, size, metres }, or nil if it isn't showing.
function Minimap.view()
    local text = ModRef:GetSharedVariable("IcarusMinimap.view")
    if type(text) ~= "string" then
        UI.warnOnce("hint", "no minimap that shares its position yet, so cairns show only on the atlas")
        return nil
    end
    local on, left, top, size, metres = text:match("^(%d);([^;]+);([^;]+);([^;]+);([^;]+)")
    left, top, size, metres = tonumber(left), tonumber(top), tonumber(size), tonumber(metres)
    if on ~= "1" or not (left and top and size and metres) or size <= 0 or metres <= 0 then return nil end
    return { left = left, top = top, size = size, metres = metres }
end

local ON = "IcarusVanillaPlus_CairnAtlas.onMinimap"
local lastPick = ModRef:GetSharedVariable(ON .. ".pick")
function Minimap.tell(on) ModRef:SetSharedVariable(ON, on and "1" or "0") end

-- What was just chosen in the minimap's settings: true, false, or nil when nothing was.
function Minimap.wanted()
    local pick = ModRef:GetSharedVariable(ON .. ".pick")
    if pick == lastPick then return nil end
    lastPick = pick
    return tostring(pick):match(";(%d)$") == "1"
end

function Minimap.isBuilt() return ui ~= nil end

-- view: from Minimap.view(), or nil to hide the cairns.
function Minimap.update(info, view, marks)
    if not info or (ui and ui.worldId ~= info.worldId) then ui = nil end   -- see Atlas.update
    if not info then return end
    if ui and (not UI.valid(ui.widget) or not ui.widget:IsInViewport()) then ui = nil end
    if not info.x then view = nil end

    local place = view and string.format("%.1f;%.1f;%.1f", view.left, view.top, view.size)
    if ui and ui.place ~= place then ui.widget:RemoveFromParent(); ui = nil end
    if not view then return end
    if not ui then
        ui = UI.newPanel(info, view.left, view.top, view.size, 0, 6)
        ui.place = place
        UI.warnOnce("layer", "showing cairns on the minimap")
    end

    local k, half = view.size / (view.metres * 100), view.size / 2
    local icon = math.max(8, math.floor(view.size * ICON_FRAC))
    local font = math.max(6, math.floor(view.size * LABEL_FRAC))
    local n = 0
    for _, c in ipairs(marks) do
        local x, y = (c.x - info.x) * k + half, (c.y - info.y) * k + half
        if x >= 0 and y >= 0 and x <= view.size and y <= view.size then
            n = n + 1
            UI.drawCairn(ui, n, x, y, c.name, icon, font, MAX_LABEL)
        end
    end
    UI.hideCairnsAfter(ui, n)
end

return Minimap
