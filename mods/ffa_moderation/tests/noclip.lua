local M = ffa_moderation
local get = core.get_node_or_nil
local node = "default:stone"
rawset(core, "get_node_or_nil", function(p)
	if p.x == 0 and p.z == 0 and p.y == 0 then
		if not node then return end
		return {name=node,param1=0,param2=0}
	end
	return {name="air",param1=0,param2=0}
end)
local f = {priv={}, env={}, prev={env={}}, box={-.3,0,-.3,.3,1.75,.3}, rtt=.04, distance=2, dy=0}
local function path(x, z, y)
	f.prev.pos, f.pos = vector.new(-x,y,-z), vector.new(x,y,z)
	return M.noclip(f)
end
assert(path(1,0,-.5))
f.priv.noclip = true
assert(not path(1,0,-.5))
f.priv.noclip = nil
f.prev.pos, f.pos = vector.new(-1,-.5,.81), vector.new(1,-.5,.81)
assert(not M.noclip(f))
node = "stairs:slab_stone"
assert(not path(1,0,0))
node = "stairs:stair_stone"
assert(not path(1,0,.5))
node = "doors:door_wood_a"
assert(not path(1,0,-.5))
assert(path(0,1,-.5))
for _, value in ipairs({"ignore", "missing:node", "air", "default:water_source", "default:ladder_wood"}) do
	node = value
	assert(not path(1,0,-.5))
end
node = nil
assert(not path(1,0,-.5))
rawset(core, "get_node_or_nil", get)
