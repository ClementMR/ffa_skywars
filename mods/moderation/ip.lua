local M = moderation
local S = M.S
for priv, description in pairs({
	moderation_config = S("Configure moderation"),
	moderation_ip = S("View addresses and linked accounts"),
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

-- Prejoin happens even when a client only asks whether the name exists.
-- Candidates identify possible first logins but never occupy a quota slot.
local candidates = {}
local timeout = M.number("reservation", 90, 10, 600)
local function config()
	return M.read("ip_mode", M.enabled("ip_enabled", true) and "on" or "off"),
		M.read("ip_max", math.floor(M.number("ip_max", 5, 1, 10000)))
end

local function check_limit(name, key, default, same_address)
	local accounts = M.read("accounts:" .. key, {})
	local limit = M.read("limit:" .. key, default)
	if accounts[name] or limit == "unlimited" or count(accounts) < limit then
		return nil, accounts
	end
	if not same_address then return S("Registration limit reached. Contact an administrator.") end
	local names = {}
	for account in pairs(accounts) do names[#names + 1] = account end
	table.sort(names)
	return S("Limit of @1 accounts for this address. Contact an administrator.", limit)
		.. "\n" .. S("Accounts: @1", table.concat(names, ", "))
end

function M.ip_prejoin(name, address)
	local mode, limit = config()
	if mode == "off" then return end
	local exists = core.get_auth_handler().get_auth(name)
	local waiting = M.read("ip_wait:" .. name)
	if exists and not waiting then
		candidates[name] = nil
		return
	end
	local ip = M.ip(address)
	if not ip then return S("Invalid address.") end
	local key = M.ip_key(ip)
	local origin = exists and waiting or key
	local denial = check_limit(name, origin, limit, origin == key)
	if denial then return denial end
	if exists then return end

	local attempts = candidates[name] or {}
	local ticket = {}
	attempts[key], candidates[name] = ticket, attempts
	core.after(timeout, function()
		if attempts[key] == ticket then attempts[key] = nil end
		if candidates[name] == attempts and not next(attempts) then candidates[name] = nil end
	end)
end

-- Two registrations can pass prejoin with only one free slot. Luanti
-- has already created the second login at this point. Keep it out of the
-- admitted set until its original address has room, without deleting it.
local function admit(name, origin, current)
	local wait_key = "ip_wait:" .. name
	local mode, limit = config()
	if mode == "on" then
		local denial, accounts = check_limit(name, origin, limit, origin == current)
		if denial then
			M.write(wait_key, origin)
			return denial
		end
		accounts[name] = true
		M.write("accounts:" .. origin, accounts)
	end
	M.write(wait_key)
end

function M.ip_auth(name, address, success)
	local ip = M.ip(address)
	if not ip then return end
	local key = M.ip_key(ip)
	local attempts = candidates[name]
	local candidate = attempts and attempts[key]
	if candidate then
		attempts[key] = nil
		if not next(attempts) then candidates[name] = nil end
	end
	if not success then return end
	candidates[name] = nil
	local origin = candidate and key or M.read("ip_wait:" .. name)
	if not origin then return end
	if not core.get_auth_handler().get_auth(name) then return end
	admit(name, origin, key)
end

function M.ip_join(player)
	local name = player:get_player_name()
	local waiting = M.read("ip_wait:" .. name)
	if not waiting then return end
	local info = core.get_player_information(name)
	local ip = info and M.ip(info.address)
	local denial = admit(name, waiting, ip and M.ip_key(ip))
	if denial then core.kick_player(name, denial) end
end

core.register_on_prejoinplayer(M.ip_prejoin)
core.register_on_authplayer(M.ip_auth)
core.register_on_joinplayer(M.ip_join)

local function number(s)
	local n = tonumber(s)
	if n and n >= 1 and n <= 10000 and n == math.floor(n) then return n end
end

core.register_chatcommand("iplimit", {
	privs = {moderation_config=true, moderation_ip=true},
	params = "status | on | off | set <n> | allow <ip> <n|unlimited> | remove <ip> | check <ip> | reset",
	description = S("New account limit per IP"),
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
			return true, S("@1 accounts, limit @2", count(M.read("accounts:" .. key, {})),
				M.read("limit:" .. key, limit))
		elseif param ~= "status" then
			return false, S("Invalid arguments. See /help iplimit.")
		end
		if cmd ~= "status" then core.log("action", "[moderation] " .. name .. " iplimit " .. cmd) end
		local mode, limit = config()
		return true, S("IP limit @1, default cap @2.", mode, limit)
	end,
})
