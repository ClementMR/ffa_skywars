local M = ffa_moderation
local ip = "192.0.2.9"
assert(M.ip("::ffff:192.0.2.9") == ip and M.ip("::FFFF:c000:209") == ip)
assert(M.ip("2001:DB8::a") == M.ip("2001:db8:0:0:0:0:0:000a"))
for _, bad in ipairs({"1::1::1", ":::1", "1.2.3.256", "localhost", "1.2.3.4:5", "1:2:3"}) do
	assert(not M.ip(bad), bad)
end
local auth, after = core.get_auth_handler, core.after
local users, timers = {Existing=true}, {}
rawset(core, "get_auth_handler", function() return {get_auth=function(n) return users[n] end} end)
rawset(core, "after", function(_, f) timers[#timers+1] = f end)
local manage = core.registered_chatcommands.ffa_iplimit.func
local key = "accounts:" .. M.ip_key(ip)
M.write(key)
for i = 1, 5 do assert(not M.ip_prejoin("New" .. i, ip)) end
assert(M.ip_prejoin("New6", ip))
M.ip_auth("New1", ip, false)
assert(not M.ip_prejoin("New6", ip))
assert(not M.read(key))
timers[2]()
assert(not M.ip_prejoin("New7", ip))
for i = 3, 7 do
	users["New" .. i] = true
	M.ip_auth("New" .. i, ip, true)
end
assert(M.ip_prejoin("New8", ip))
assert(manage("Test", "set 2"))
assert(not M.ip_prejoin("Existing", ip) and not M.ip_prejoin("New3", "2001:db8::1"))
assert(manage("Test", "allow " .. ip .. " unlimited"))
assert(not M.ip_prejoin("New8", ip))
M.ip_auth("New8", ip, false)
assert(manage("Test", "remove " .. ip))
assert(manage("Test", "reset"))
M.write(key)
rawset(core, "get_auth_handler", auth)
rawset(core, "after", after)
