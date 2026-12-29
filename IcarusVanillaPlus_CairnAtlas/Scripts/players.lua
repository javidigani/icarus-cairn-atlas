-- You and the other players for the atlas, each in their in-game colour (identity.lua).

local Identity = require("identity")

local Players = {}

local function valid(o) return o ~= nil and o.IsValid ~= nil and o:IsValid() end

-- Returns your colour { r, g, b } and a list of the others: { x, y, yaw, color }.
-- Players the server hasn't sent a character for (too far away) are left out.
function Players.get(info)
    local pawn, myState = info.pc.Pawn, info.pc.PlayerState
    local me = valid(pawn) and pawn:GetAddress() or nil
    local myAddress = valid(myState) and myState:GetAddress() or nil
    local others, slot, mySlot = {}, 0, 1
    local state = info.world.GameState
    if valid(state) then
        state.PlayerArray:ForEach(function(_, elem)
            slot = slot + 1
            local ps = elem:get()
            if not valid(ps) then return end
            if ps:GetAddress() == myAddress then mySlot = slot; return end
            local p = ps.PawnPrivate
            if not valid(p) or p:GetAddress() == me then return end
            local l = p:K2_GetActorLocation()
            others[#others + 1] = {
                x = l.X, y = l.Y, yaw = p:K2_GetActorRotation().Yaw,
                color = { Identity.color({ ps = ps, pawn = p, name = "player " .. slot }, slot) },
            }
        end)
    end
    return { Identity.color({ ps = myState, pawn = pawn, name = "you" }, mySlot) }, others
end

return Players
