local M = ffa_moderation
local name = "TestProfile"
local previous = {
	after=core.after, get_player_information=core.get_player_information,
	get_player_window_information=core.get_player_window_information,
}
local sanction, alert = M.sanction, M.alert
local info = {version_string="5.16.1", protocol_version=48, formspec_version=8}
local window, callback, kicks, alerts = nil, nil, 0, 0
rawset(core, "get_player_information", function() return info end)
rawset(core, "get_player_window_information", function() return window end)
rawset(core, "after", function(delay, f)
	assert(delay == 5 and not callback)
	callback = f
end)
M.alert = function(n, text)
	assert(n == name and text:find("luanti-bot", 1, true))
	alerts = alerts+1
end
M.sanction = function(n, kind, _, _, rule)
	assert(n == name and kind == "kick" and rule == "client/luanti-bot")
	kicks = kicks+1
end
local function check(policy)
	M.online[name] = {version=info.version_string}
	M.check_headless(name, M.online[name], policy)
end
local function finish()
	assert(callback)
	callback()
	callback = nil
end

assert(not M.classify("5.16.1"))
check("off")
assert(not callback)
info.protocol_version, info.formspec_version = 52, 10
check("kick")
assert(not callback)
info.protocol_version = 48
check("kick")
assert(not callback)
info.formspec_version = 8
check("kick")
M.online[name] = {version="5.16.1"}
finish()
check("kick")
info.formspec_version = nil
finish()
assert(kicks == 0 and alerts == 0)
info.formspec_version = 8
check("kick")
window = {size={x=800,y=600}}
finish()
check("kick")
window = nil
finish()
check("alert")
finish()
assert(kicks == 0 and alerts == 3)
check("kick")
finish()
assert(kicks == 1 and alerts == 3)
check("kick")
assert(M.load_blacklist(M.json(M.path .. "/clients.json")))
finish()
assert(kicks == 1)
for key, value in pairs(previous) do rawset(core, key, value) end
M.online[name], M.sanction, M.alert = nil, sanction, alert
