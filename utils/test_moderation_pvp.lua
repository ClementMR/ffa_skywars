-- Disposable loopback world only. Two real clients, deterministic server-side impacts.
local M = moderation
local function pass(step) core.log("action", "PASS " .. step) end
local ready, running
local broadcast, joins = core.chat_send_all, 0
rawset(core, "chat_send_all", function(text)
	if text:find("joined the game", 1, true) then
		assert(not text:find("RTT") and not text:find("Last seen"))
		joins = joins + 1
	end
	return broadcast(text)
end)
local spawn = vector.new(0, 10.5, 0)
core.after(0, function()
	core.emerge_area(vector.new(-16,0,-16), vector.new(16,24,16), function(_, _, left)
		if left ~= 0 then return end
		for x=-12,12 do
			for z=-12,12 do core.set_node(vector.new(x,10,z), {name="default:stone"}) end
		end
		skywars.maps.test = {pos1=vector.new(-12,1,-12), pos2=vector.new(12,20,12), spawns={spawn}}
		assert(skywars.set_current_map("test"))
		ready = true
	end)
end)

local function impact(pearl, pos)
	local obj = assert(core.add_entity(pos, "throwables:thrown_" .. pearl, "Runner"))
	local e = obj:get_luaentity()
	e.def.on_hit(e, {pos=pos, type="object", normal=vector.new(0,1,0)})
	obj:remove()
end

local function match()
	local a, b = core.get_player_by_name("Runner"), core.get_player_by_name("Observer")
	assert(a and b and M.online.Runner and M.online.Observer)
	local accounts = M.read("accounts:" .. M.ip_key("127.0.0.1"), {})
	assert(accounts.Runner and accounts.Observer)
	pass("authentication and IP reservations")
	assert(joins == 2, "Expected one public announcement per player, got " .. joins)
	rawset(core, "chat_send_all", broadcast)
	assert(player_chat.prefix("Runner") == "")
	pass("join announcements and plain chat")
	a:set_pos(spawn)
	b:set_pos(vector.offset(spawn, 2, 0, 0))
	core.change_player_privs("Observer", {moderation_manager=true, moderation_sanction=true, moderation_ip=true})
	assert(core.registered_chatcommands.mod.func("Observer", "Runner"))
	local window = assert(core.get_player_window_information("Observer"))
	local size, max = window.size, window.max_formspec_size
	pass(("dashboard sent at %dx%d (available %.1f x %.1f)"):format(size.x, size.y, max.x, max.y))
	assert(max.x*.95 >= 11.3 and max.y*.95 >= 8.5, "Panel will shrink on this display")
	core.after(4, function()
		a:set_physics_override({speed=1.6, jump=1.2})
		assert(a:get_physics_override().speed > 1.5)
		local hp = b:get_hp()
		b:punch(a, 1, {full_punch_interval=1, damage_groups={fleshy=2}}, vector.new(1,0,0))
		assert(b:get_hp() < hp and not M.motion.Observer.prev)
		pass("sprint multipliers and PvP hit")
		impact("ender_pearl", vector.new(1,10.5,0))
		assert(math.abs(a:get_pos().x-1) < .1 and not M.motion.Runner.prev)
		pass("ender pearl")
		M.motion.Runner.prev, M.motion.Observer.prev = {}, {}
		impact("wind_pearl", vector.new(1,11,0))
		assert(not M.motion.Runner.prev and not M.motion.Observer.prev)
		pass("wind pearl")
	end)
	core.after(6, function()
		b:set_hp(0)
		assert(core.strip_colors(player_chat.prefix("Runner")) == "[#1 Kills] ")
		assert(core.strip_colors(player_chat.prefix("Observer")) == "[Manager] ")
		pass("chat badges after a PvP kill")
		b:respawn()
		assert(b:get_hp() > 0 and not M.motion.Observer.prev)
		pass("respawn")
	end)
	core.after(10, function()
		assert(not M.online.Runner.alerts and not M.online.Observer.alerts)
		pass("match")
		if core.settings:get_bool("ffa_match_preview") then
			assert(core.registered_chatcommands.mod.func("Observer", "Runner"))
			core.after(50, function() core.request_shutdown("done", false, 0) end)
		else
			core.request_shutdown("done", false, 0)
		end
	end)
end

core.register_globalstep(function()
	if ready and not running and M.online.Runner and M.online.Observer then
		running = true
		core.after(1, match)
	end
end)
core.after(95, function() core.request_shutdown("timeout", false, 0) end)
