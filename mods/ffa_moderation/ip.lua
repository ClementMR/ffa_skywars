local M = ffa_moderation
local S = M.S
for priv, description in pairs({
	ffa_config = S("Configurer la modération"),
	ffa_ip = S("Consulter les adresses et comptes associés"),
}) do
	core.register_privilege(priv, {description=description, give_to_admin=true, give_to_singleplayer=false})
end

local function ipv4(s)
	if not s:match("^%d+%.%d+%.%d+%.%d+$") then return end
	local parts = {}
	for n in s:gmatch("%d+") do
		if #n > 3 or tonumber(n) > 255 then return end
		parts[#parts + 1] = tonumber(n)
	end
	return parts
end

-- Canonicalize mapped IPv4 too. Reject ports, scope IDs and multiple compressions.
function M.ip(s)
	if type(s) ~= "string" or #s > 45 or s:find("[^%x:.]") then return end
	if not s:find(":") then
		local parts = ipv4(s)
		if parts then return table.concat(parts, ".") end
		return
	end
	local tail = s:match(":([%d.]+%.[%d.]+)$")
	if tail then
		local p = ipv4(tail)
		if not p then return end
		s = s:sub(1, -#tail - 1) .. ("%x:%x"):format(p[1]*256+p[2], p[3]*256+p[4])
	end
	local left, right = s:match("^(.-)::(.*)$")
	local function groups(side)
		if side:find("::") or side:find("^:") or side:find(":$") then return end
		local t = {}
		for g in side:gmatch("[^:]+") do
			if not g:match("^%x+$") or #g > 4 then return end
			t[#t + 1] = ("%x"):format(tonumber(g, 16))
		end
		return t
	end
	local a, b = groups(left or s), groups(right or "")
	if not a or not b then return end
	local gap = 8 - #a - #b
	if (left and gap < 1) or (not left and gap ~= 0) then return end
	for _ = 1, gap do a[#a + 1] = "0" end
	for _, g in ipairs(b) do a[#a + 1] = g end
	local canonical = table.concat(a, ":")
	if canonical:match("^0:0:0:0:0:ffff:") then
		local x, y = tonumber(a[7], 16), tonumber(a[8], 16)
		return table.concat({math.floor(x/256), x%256, math.floor(y/256), y%256}, ".")
	end
	return canonical
end

local salt = M.read("salt")
if not salt then
	salt = SecureRandom():next_bytes(32)
	M.write("salt", salt)
end

function M.ip_key(ip)
	return core.sha256(salt .. ip)
end

local function count(t)
	local n = 0
	for _ in pairs(t) do n = n + 1 end
	return n
end

local pending = {}
local timeout = M.number("reservation", 90, 10, 600)
local function config()
	return M.read("ip_mode", M.enabled("ip_enabled", true) and "on" or "off"),
		M.read("ip_max", math.floor(M.number("ip_max", 5, 1, 10000)))
end

function M.ip_prejoin(name, address)
	local mode, limit = config()
	if mode == "off" or core.get_auth_handler().get_auth(name) then return end
	local ip = M.ip(address)
	if not ip then return S("Adresse invalide.") end
	local key = M.ip_key(ip)
	local accounts = M.read("accounts:" .. key, {})
	local queue = pending[key] or {}
	if queue[name] then return end
	limit = M.read("limit:" .. key, limit)
	if limit ~= "unlimited" and not accounts[name] and count(accounts) + count(queue) >= limit then
		return S("Limite de @1 comptes pour cette adresse. Contactez un administrateur.", limit)
	end
	local ticket = {}
	queue[name], pending[key] = ticket, queue
	core.after(timeout, function()
		if queue[name] == ticket then queue[name] = nil end
		if pending[key] == queue and not next(queue) then pending[key] = nil end
	end)
end

function M.ip_auth(name, address, success)
	local ip = M.ip(address)
	if not ip then return end
	local key = M.ip_key(ip)
	local queue = pending[key]
	if not queue or not queue[name] then return end
	queue[name] = nil
	if not next(queue) then pending[key] = nil end
	if success and core.get_auth_handler().get_auth(name) then
		local accounts = M.read("accounts:" .. key, {})
		accounts[name] = true
		M.write("accounts:" .. key, accounts)
	end
end

core.register_on_prejoinplayer(M.ip_prejoin)
core.register_on_authplayer(M.ip_auth)

local function number(s)
	local n = tonumber(s)
	if n and n >= 1 and n <= 10000 and n == math.floor(n) then return n end
end

core.register_chatcommand("ffa_iplimit", {
	privs = {ffa_config=true, ffa_ip=true},
	params = "status | on | off | set <n> | allow <ip> <n|unlimited> | remove <ip> | check <ip> | reset",
	description = S("Plafond des nouveaux comptes par IP"),
	func = function(name, param)
		local cmd, arg, value = param:match("^(%a+)%s*(%S*)%s*(%S*)$")
		local ip = M.ip(arg)
		local key = ip and M.ip_key(ip)
		if cmd == "reset" and arg == "" then
			M.write("ip_mode")
			M.write("ip_max")
		elseif (cmd == "on" or cmd == "off") and arg == "" then
			M.write("ip_mode", cmd)
		elseif cmd == "set" and number(arg) and value == "" then
			M.write("ip_max", number(arg))
		elseif cmd == "allow" and key and (value == "unlimited" or number(value)) then
			M.write("limit:" .. key, number(value) or value)
		elseif cmd == "remove" and key and value == "" then
			M.write("limit:" .. key)
		elseif cmd == "check" and key and value == "" then
			local _, limit = config()
			return true, S("@1 comptes, @2 réservations, plafond @3", count(M.read("accounts:" .. key, {})),
				count(pending[key] or {}), M.read("limit:" .. key, limit))
		elseif param ~= "status" then
			return false, S("Paramètres invalides. Voir /help ffa_iplimit.")
		end
		if cmd ~= "status" then core.log("action", "[ffa_moderation] " .. name .. " iplimit " .. cmd) end
		local mode, limit = config()
		return true, S("Limite IP @1, plafond général @2.", mode, limit)
	end,
})
