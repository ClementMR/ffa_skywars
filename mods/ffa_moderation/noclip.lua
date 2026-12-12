local M = ffa_moderation
local S = M.S
local axes = {"x", "y", "z"}

-- Sweep the player's centre against the obstacle expanded by the player box.
-- Keep an inset for rounding along walls and require travel through the interior.
local function crosses(a, b, player, p, box)
	local enter, leave = 0, 1
	for i, axis in ipairs(axes) do
		local low = p[axis] + box[i] - player[i+3] + .07
		local high = p[axis] + box[i+3] - player[i] - .07
		local origin, delta = a[axis], b[axis]-a[axis]
		if math.abs(delta) < .001 then
			if origin <= low or origin >= high then return false end
		else
			local first, last = (low-origin)/delta, (high-origin)/delta
			enter = math.max(enter, math.min(first, last))
			leave = math.min(leave, math.max(first, last))
			if leave <= enter then return false end
		end
	end
	return enter > 0 and leave < 1 and leave-enter > .04
end

function M.noclip(f)
	if f.priv.noclip or f.distance < .45 or f.distance > 4 or math.abs(f.dy) > .5
			or f.rtt > .25 or f.env.inside or f.prev.env.inside then return end
	local a, b, box = f.prev.pos, f.pos, f.box
	local lo, hi, cells = {}, {}, 1
	for i, axis in ipairs(axes) do
		lo[i] = math.floor(math.min(a[axis], b[axis]) + box[i] + .5)
		hi[i] = math.floor(math.max(a[axis], b[axis]) + box[i+3] + .5)
		cells = cells * (hi[i] - lo[i] + 1)
	end
	if cells > 48 then return end
	local obstacle, budget = nil, 64
	for x=lo[1],hi[1] do
		for y=lo[2],hi[2] do
			for z=lo[3],hi[3] do
				local p = {x=x, y=y, z=z}
				local node = core.get_node_or_nil(p)
				local def = node and core.registered_nodes[node.name]
				if not def or node.name == "ignore" or def.climbable or def.liquidtype ~= "none" then return end
				if def.walkable then
					local boxes = core.get_node_boxes("collision_box", p, node)
					if not boxes then return end
					budget = budget - #boxes
					if budget < 0 then return end
					for _, part in ipairs(boxes) do
						local top = y + part[5]
						if top > math.max(a.y,b.y) + box[2] + .65 and crosses(a, b, box, p, part) then
							obstacle = node.name
						end
					end
				end
			end
		end
	end
	if obstacle then return S("Traversée de @1 sur @2 blocs", obstacle, ("%.2f"):format(f.distance)) end
end

M.movement_check("noclip", M.noclip, true)
