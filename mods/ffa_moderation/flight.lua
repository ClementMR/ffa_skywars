local M = ffa_moderation
local S = M.S
local gravity = tonumber(core.settings:get("movement_gravity")) or 9.81
local jump = tonumber(core.settings:get("movement_speed_jump")) or 6.5
local minimum = M.number("airtime", 2.5, 1, 15)

function M.flight(f, state)
	local g = gravity * (f.physics.gravity or 1)
	if f.priv.fly or f.priv.noclip or g < 1 or f.env.ground or f.env.inside or f.env.special
			or f.dy < -.35*f.dt then
		state.air = nil
		return
	end
	-- Give the player at least a full jump arc even after a physics change.
	local arc = 2 * jump * (f.physics.jump or 1)/g
	local allowed = math.max(minimum, arc + .6 + 2*f.rtt)
	state.air = (state.air or 0) + f.dt
	if state.air > allowed then
		return S("En l’air @1 s, variation verticale @2 blocs/s, gravité @3",
			("%.1f"):format(state.air), ("%.1f"):format(f.dy/f.dt), ("%.1f"):format(g))
	end
end

M.movement_check("fly", M.flight)
