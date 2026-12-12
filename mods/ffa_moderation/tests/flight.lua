local M = ffa_moderation
local f = {physics={jump=1.2}, env={}, priv={}, dt=.25, dy=0, rtt=.05}
local state = {}
for i=1,20 do
	f.dy = 1.7-i*.6
	assert(not M.flight(f, state))
end
assert(not state.air)
f.dy = 0
for _=1,10 do assert(not M.flight(f, state)) end
for _=1,6 do assert(M.flight(f, state)) end
for _, env in ipairs({{special=true}, {ground=true}, {inside=true}}) do
	f.env = env
	assert(not M.flight(f, state) and not state.air)
end
f.env, f.priv.fly = {}, true
assert(not M.flight(f, state) and not state.air)
f.priv.fly, f.physics.gravity = nil, .15
for _=1,18 do assert(not M.flight(f, state)) end
local p = {is_player=function() return true end, get_player_name=function() return "Flight" end}
M.motion.Flight = state
M.grace(p)
assert(not state.air and not state.safe)
M.motion.Flight = nil
