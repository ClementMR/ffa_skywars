local M = ffa_moderation
local info, ground, alert = core.get_player_information, M.surround, M.alert
local count, x, rtt, speed = 0, 0, .05, 1.6
rawset(core, "get_player_information", function() return {avg_rtt=rtt} end)
M.surround = function() return {ground=true} end
M.alert = function() count = count+1 end
local p = {
	get_player_name=function() return "Runner" end, is_player=function() return true end,
	get_properties=function() return {collisionbox={-.3,0,-.3,.3,1.75,.3}} end,
	get_attach=function() end, get_hp=function() return 20 end,
	get_pos=function() return {x=x,y=1,z=1} end,
	get_physics_override=function() return {speed=speed, jump=1.2} end,
}
local state = {score={}, priv={}, notified={}, until_time=0}
M.motion.Runner = state
local function run(dx)
	for _ = 1,10 do
		x = x+dx
		M.sample(p, state, .25)
	end
end
run(1.6)
speed = 2
run(2)
state.priv.fast = true
run(5)
assert(count == 0)
state.priv.fast, speed = nil, 1
run(4)
assert(count == 1)
M.grace(p)
run(6)
assert(not state.prev and count == 1)
state.until_time = 0
M.sample(p, state, 1)
assert(state.until_time > 0)
state.until_time, rtt = 0, .9
M.sample(p, state, .25)
assert(state.until_time > 0)
M.motion.Runner = nil
M.alert, M.surround = alert, ground
rawset(core, "get_player_information", info)
