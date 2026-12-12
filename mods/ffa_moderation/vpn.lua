local M = ffa_moderation
local S = M.S
local key = core.settings:get("ffa_mod_vpn_key") or ""
local mode = core.settings:get("ffa_mod_vpn") or "off"
local ttl = M.number("vpn_ttl", 3600, 60, 86400)
local timeout = M.number("vpn_timeout", 5, 1, 15)
local quota = M.number("vpn_quota", 900, 1, 1000)
local exceptions = {}
for value in pairs(M.csv("vpn_allow")) do exceptions[M.ip(value) or value] = true end

function M.vpn_result(ip, response)
	if type(response) ~= "table" or not response.succeeded or response.timeout or response.code ~= 200
			or type(response.data) ~= "string" or #response.data > 65536 then return end
	local data = core.parse_json(response.data)
	if type(data) ~= "table" or data.error or M.ip(data.ip) ~= ip
			or type(data.is_vpn) ~= "boolean" or type(data.is_proxy) ~= "boolean" then return end
	if data.is_vpn then return "VPN" end
	if data.is_proxy then return "proxy" end
	return "ok"
end

local function budget()
	local day = math.floor(M.now()/86400)
	local used = M.read("vpn_budget", {})
	if used.day ~= day then used = {day=day, count=0} end
	if used.count >= quota then return false end
	used.count = used.count + 1
	M.write("vpn_budget", used)
	return true
end

local function apply(name, session, ip, result, policy)
	if M.online[name] ~= session then return end
	local info = core.get_player_information(name)
	if not info or M.ip(info.address) ~= ip then return end
	session.vpn = result or S("indisponible")
	if result ~= "VPN" and result ~= "proxy" then return end
	if policy == "kick" then
		M.sanction(name, "kick", "FFA", S("Connexion VPN ou proxy refusée. Contactez le staff."), "vpn")
	else
		M.alert(name, S("Adresse signalée (@1), à vérifier.", result))
	end
end

-- Keep the HTTP capability and credential private. Tests inject their own transport.
function M.vpn_checker(send, policy, reserve)
	local pending, cache = {}, {}
	return function(name, ip)
		local session = M.online[name]
		if not session or not ip then return end
		if exceptions[ip] or exceptions[name] then session.vpn = S("exception") return end
		local item = cache[ip]
		if item and item.expires > M.now() then return apply(name, session, ip, item.result, policy) end
		session.vpn = S("en attente")
		if pending[ip] then
			pending[ip].sessions[name] = session
			return
		end
		if not reserve() then session.vpn = S("quota atteint") return end
		local task = {sessions={[name]=session}, deadline=M.now()+timeout}
		pending[ip] = task
		local function finish(response)
			if pending[ip] ~= task then return end
			pending[ip] = nil
			local result = M.now() < task.deadline and M.vpn_result(ip, response) or nil
			if result then
				local record = {result=result, expires=M.now()+ttl}
				cache[ip] = record
				core.after(ttl, function() if cache[ip] == record then cache[ip] = nil end end)
			end
			for n, s in pairs(task.sessions) do apply(n, s, ip, result, policy) end
		end
		core.after(timeout, finish)
		if not pcall(send, ip, finish) then finish() end
	end
end

return function(http)
	M.http_available = http ~= nil
	if mode ~= "alert" and mode ~= "kick" then return end
	if not http or not key:match("^[%w_%-]+$") then
		core.log("warning", "[ffa_moderation] VPN désactivé (HTTP ou clé indisponible)")
		return
	end
	local check = M.vpn_checker(function(ip, callback)
		http.fetch({
			url="https://api.ipapi.is", method="POST", timeout=timeout, quiet=true,
			extra_headers={"Content-Type: application/json", "Authorization: Bearer " .. key},
			data=core.write_json({q=ip}),
		}, callback)
	end, mode, budget)
	core.register_on_joinplayer(function(player)
		local name = player:get_player_name()
		local info = core.get_player_information(name)
		local ip = info and M.ip(info.address)
		if not ip or ip:match("^127%.") or ip:match("^10%.") or ip:match("^192%.168%.")
				or ip:match("^172%.1[6-9]%.") or ip:match("^172%.2%d%.") or ip:match("^172%.3[01]%.")
				or ip:match("^[fF][cd]") or ip:match("^fe[89ab]") or ip == "0:0:0:0:0:0:0:1" then return end
		check(name, ip)
	end)
end
