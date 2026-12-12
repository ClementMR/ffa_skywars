local M = ffa_moderation
local S = M.S
local interval = M.number("sample", 0.25, 0.1, 0.5)
local tolerance = M.number("speed_margin", 1.65, 1.1, 4)
local delay = M.number("grace", 3, 1, 10)
local threshold = M.number("threshold", 4, 3, 20)
local cooldown = M.number("alert_delay", 20, 5, 600)
local walk = tonumber(core.settings:get("movement_speed_walk")) or 4
local states, elapsed, clock = {}, 0, 0
local checks = {}
M.motion = states

function M.movement_check(kind, check, only_alert)
	local mode = core.settings:get("ffa_mod_" .. kind) or "observe"
	if mode ~= "off" then
		checks[#checks+1] = {kind=kind, test=check, mode=only_alert and "observe" or mode}
	end
end

function M.grace(player)
	if not player or not player:is_player() then return end
	local state = states[player:get_player_name()]
	if state then
		state.until_time = clock + delay
		state.prev, state.safe, state.air = nil, nil, nil
		state.score = {}
	end
end

function M.start_motion(player)
	local name = player:get_player_name()
	states[name] = {priv=core.get_player_privs(name), notified={}}
	M.grace(player)
end
core.register_on_joinplayer(M.start_motion)
core.register_on_leaveplayer(function(p) states[p:get_player_name()] = nil end)
core.register_on_respawnplayer(function(p) M.grace(p) end)
core.register_on_punchplayer(function(p) M.grace(p) end)
local function refresh(name)
	local state = states[name]
	if state then state.priv = nil end
end
core.register_on_priv_grant(refresh)
core.register_on_priv_revoke(refresh)

-- Only inspect the player's footprint and height. Never emerge unloaded mapblocks.
function M.surround(pos, box)
	local bottom, top = pos.y + box[2], pos.y + box[5]
	local x1, x2 = pos.x + box[1], pos.x + box[4]
	local z1, z2 = pos.z + box[3], pos.z + box[6]
	if x2-x1 > 1.5 or z2-z1 > 1.5 or top-bottom > 3 then return end
	local env = {}
	for x = math.floor(x1+.5), math.floor(x2+.5) do
		for z = math.floor(z1+.5), math.floor(z2+.5) do
			for y = math.floor(bottom+.28), math.floor(top+.5) do
				local p = {x=x, y=y, z=z}
				local node = core.get_node_or_nil(p)
				local def = node and core.registered_nodes[node.name]
				if not def or node.name == "ignore" then return end
				if def.climbable or def.liquidtype ~= "none" then env.special = true end
				if def.walkable then
					local boxes = core.get_node_boxes("collision_box", p, node)
					if not boxes or #boxes > 32 then return end
					for _, b in ipairs(boxes) do
						if x+b[1] < x2 and x+b[4] > x1 and z+b[3] < z2 and z+b[6] > z1 then
							local dy = bottom - (y+b[5])
							if dy >= -.04 and dy <= .22 then env.ground = true
							elseif dy < -.04 and y+b[2] < top-.04 then env.inside = true end
						end
					end
				end
			end
		end
	end
	return env
end

local function respond(p, state, check, detail, frame)
	local kind = check.kind
	if (state.notified[kind] or 0) > clock then return end
	state.notified[kind] = clock + cooldown
	local name = p:get_player_name()
	M.alert(name, S("@1 • @2 • RTT @3 ms", kind, detail, math.floor(frame.rtt*1000)))
	if frame.dy < -.05 or frame.env.inside then return end
	if check.mode == "kick" then
		M.sanction(name, "kick", "FFA", S("Déplacement anormal répété (@1).", kind), kind)
		M.grace(p)
	elseif check.mode == "return" and state.safe then
		local env = M.surround(state.safe, frame.box)
		if env and env.ground and not env.inside and not env.special then
			p:set_pos(state.safe)
			M.grace(p)
		end
	end
end

function M.sample(p, state, dt)
	if clock < state.until_time then return end
	local name, pos = p:get_player_name(), p:get_pos()
	local info = core.get_player_information(name) or {}
	local rtt = info.avg_rtt or 0
	if not pos or dt > interval*2.2 or dt <= 0 or rtt > .45 or (info.avg_jitter or 0) > .25
			or p:get_attach() or p:get_hp() <= 0 then return M.grace(p) end
	state.priv = state.priv or core.get_player_privs(name)
	local box = p:get_properties().collisionbox
	local env = box and M.surround(pos, box)
	if not env or env.special then return M.grace(p) end
	local prev = state.prev
	local physics = p:get_physics_override()
	local speed = walk * (physics.speed or 1) * (physics.speed_walk or 1)
	local current = {pos=pos, speed=speed, env=env}
	state.prev = current
	if not prev then
		if env.ground and not env.inside then state.safe = pos end
		return
	end
	local dx, dz, dy = pos.x-prev.pos.x, pos.z-prev.pos.z, pos.y-prev.pos.y
	local distance = math.sqrt(dx*dx+dz*dz)
	if distance > 20 or math.abs(dy) > 20 then return M.grace(p) end
	local frame = {pos=pos, env=env, box=box, physics=physics, dt=dt, rtt=rtt, prev=prev,
		priv=state.priv, distance=distance, dy=dy, speed=math.max(speed, prev.speed)}
	local suspect = false
	for _, check in ipairs(checks) do
		local kind = check.kind
		local detail = check.test(frame, state)
		local score = state.score[kind] or 0
		if detail then
			suspect = true
			score = math.min(threshold, score + 1)
		else
			score = math.max(0, score - dt*1.5)
		end
		state.score[kind] = score
		if detail and score >= threshold then
			respond(p, state, check, detail, frame)
			if not state.prev then return end
		end
	end
	if env.ground and not env.inside and not suspect then state.safe = pos end
end

M.movement_check("fast", function(f)
	if f.priv.fast or f.priv.fly or f.priv.noclip or f.dy < -.4 then return end
	local jump = f.env.ground and 1 or 1.25
	local limit = f.speed * tolerance * jump * (f.dt + f.rtt*.5) + .35
	if f.distance > limit then
		return S("vitesse @1, limite @2 blocs/s", ("%.1f"):format(f.distance/f.dt), ("%.1f"):format(limit/f.dt))
	end
end)

core.register_globalstep(function(dt)
	clock, elapsed = clock+dt, elapsed+dt
	if elapsed < interval then return end
	local step = elapsed
	elapsed = 0
	for name, state in pairs(states) do
		local player = core.get_player_by_name(name)
		if player then M.sample(player, state, step) end
	end
end)
