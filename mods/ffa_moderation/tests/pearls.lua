local M = ffa_moderation
local mock, defs = {}, {}
local function stub(key, fn)
	mock[key] = core[key]
	rawset(core, key, fn)
end
local function nothing() end
local function yes() return true end
local function player(name, x)
	M.motion[name] = {prev=true}
	return {
		get_player_name=function() return name end, is_player=yes, get_hp=function() return 20 end,
		get_pos=function() return vector.new(x, 2, 0) end,
		get_properties=function() return {} end, get_luaentity=nothing,
		get_meta=function() return {get_string=function() return "" end} end,
		get_velocity=function() return vector.new() end,
		add_velocity=function(self) self.boosted = true end,
		set_pos=function(self, pos) self.destination = pos end,
	}
end
local a, b = player("Thrower", 1), player("Nearby", 2)
stub("register_craftitem", nothing)
stub("sound_play", nothing)
stub("get_objects_inside_radius", function() return {a, b} end)
stub("get_node_or_nil", function() return {name="air"} end)
for _, pearl in ipairs({"ender_pearl","wind_pearl"}) do
	dofile(core.get_modpath("throwables") .. "/" .. pearl .. ".lua")({
		register_projectile=function(_, def) defs[pearl] = def end,
		S=function(s) return s end, particle=nothing, use=nothing, clear_path=yes, can_hit=yes,
	})
end
local hit = {type="object", pos=vector.new(), normal=vector.new(0,1,0)}
defs.ender_pearl.on_hit({owner=a}, hit)
assert(a.destination and not M.motion.Thrower.prev and M.motion.Nearby.prev)
M.motion.Thrower.prev, a.boosted = true, nil
defs.wind_pearl.on_hit({owner=a}, hit)
assert(a.boosted and b.boosted and not M.motion.Thrower.prev and not M.motion.Nearby.prev)
M.motion.Thrower, M.motion.Nearby = nil, nil
for k, fn in pairs(mock) do rawset(core, k, fn) end
