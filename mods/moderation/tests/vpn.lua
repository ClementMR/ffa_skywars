local M = moderation
local ip = "192.0.2.12"
local function response(vpn, proxy)
	return {succeeded=true, code=200, data=core.write_json({
		ip=ip, is_vpn=vpn, is_proxy=proxy, is_datacenter=true,
	})}
end
assert(M.vpn_result(ip, response(false, false)) == "ok")
assert(M.vpn_result(ip, response(false, true)) == "proxy")
assert(not M.vpn_result(ip, response("true", false)))
assert(not M.vpn_result("192.0.2.2", response(true, false)))
assert(not M.vpn_result(ip, {succeeded=true, code=429, data="{}"}))
local info, sanction, clock = core.get_player_information, M.sanction, M.now
local sent, kicks, now, address, reply = 0, 0, 100, ip
rawset(core, "get_player_information", function() return {address=address} end)
M.sanction = function() kicks = kicks + 1 end
M.now = function() return now end
local function send(_, cb) sent, reply = sent+1, cb end
local function yes() return true end
local check = M.vpn_checker(send, "kick", yes)
M.online.A, M.online.B = {}, {}
check("A", ip)
check("B", ip)
assert(sent == 1)
M.online.A = {}
reply(response(true, false))
assert(kicks == 1)
check("A", ip)
assert(kicks == 2 and sent == 1)
M.vpn_checker(send, "kick", yes)("B", ip)
address = "192.0.2.5"
reply(response(true, false))
address = ip
M.vpn_checker(send, "kick", yes)("B", ip)
now = 200
reply(response(true, false))
M.vpn_checker(send, "alert", yes)("B", ip)
reply(response(true, false))
M.vpn_checker(send, "kick", function() return false end)("A", ip)
assert(kicks == 2 and sent == 4 and M.online.B.alerts)
assert(M.http_available == core.settings:get_bool("moderation_test_http", false))
M.online.A, M.online.B = nil, nil
rawset(core, "get_player_information", info)
M.sanction, M.now = sanction, clock
