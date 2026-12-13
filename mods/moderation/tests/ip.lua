local M = moderation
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
local manage = core.registered_chatcommands.iplimit.func
local key, other = "accounts:" .. M.ip_key(ip), "2001:db8::1"
local function status()
	local ok, message = manage("Test", "check " .. ip)
	assert(ok)
	return core.get_translated_string("en", message)
end
M.write(key)
M.write("ip_wait:Late")
assert(manage("Test", "set 2"))
-- The login button can cause prejoin without any subsequent auth callback.
for i = 1, 8 do assert(not M.ip_prejoin("Probe" .. i, ip)) end
M.ip_auth("Probe1", ip, false)
M.ip_auth("Probe2", ip, true) -- No account in the auth backend.
assert(not M.ip_prejoin("Existing", ip))
M.ip_auth("Existing", ip, false)
assert(not M.read(key) and status() == "0 accounts, limit 2")
assert(not M.ip_prejoin("Probe3", ip))
timers[3]() -- An old timer must not discard the new attempt.
users.Probe3 = true
M.ip_auth("Probe3", "::ffff:192.0.2.9", true)
assert(status() == "1 accounts, limit 2")
assert(not M.ip_prejoin("Probe3", other))
M.ip_auth("Probe3", other, true)
assert(not M.read("accounts:" .. M.ip_key(M.ip(other))))

-- Two real registrations compete for the last slot.
assert(not M.ip_prejoin("Late", ip) and not M.ip_prejoin("Alpha", ip))
users.Alpha, users.Late = true, true
M.ip_auth("Alpha", ip, true)
M.ip_auth("Late", ip, true)
assert(status() == "2 accounts, limit 2" and not M.read(key).Late)
local denial = assert(M.ip_prejoin("New", ip))
local plain = core.get_translated_string("en", denial)
assert(plain:match("\nAccounts: Alpha, Probe3$") and not plain:find(ip, 1, true))
assert(M.ip_prejoin("Late", ip) == denial)
assert(not M.ip_prejoin("Late", other):find("Alpha", 1, true))
local info, kick = core.get_player_information, core.kick_player
local kicked
rawset(core, "get_player_information", function() return {address = ip} end)
rawset(core, "kick_player", function(n, msg) assert(n == "Late") kicked = msg end)
M.ip_join({get_player_name = function() return "Late" end})
assert(kicked == denial)
rawset(core, "get_player_information", info)
rawset(core, "kick_player", kick)

assert(manage("Test", "set 1"))
assert(not M.ip_prejoin("Existing", ip) and not M.ip_prejoin("Alpha", ip))
M.ip_auth("Existing", ip, true)
assert(not M.read(key).Existing)
assert(manage("Test", "allow " .. ip .. " unlimited"))
assert(not M.ip_prejoin("Late", ip))
M.ip_auth("Late", ip, false)
assert(not M.read(key).Late)
assert(not M.ip_prejoin("Late", ip))
M.ip_auth("Late", ip, true)
assert(M.read(key).Late and not M.read("ip_wait:Late"))
for _, expire in ipairs(timers) do expire() end
assert(manage("Test", "remove " .. ip))
assert(manage("Test", "set 2"))
assert(status() == "3 accounts, limit 2")
assert(manage("Test", "off"))
assert(not M.ip_prejoin("New", ip))
assert(manage("Test", "reset"))
M.write(key)
rawset(core, "get_auth_handler", auth)
rawset(core, "after", after)
