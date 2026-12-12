local M = moderation
local commands = {"mod", "filter", "names", "iplimit", "clients", "blacklist", "reports", "report", "unsanction"}
for _, cmd in ipairs(commands) do
	assert(core.registered_chatcommands[cmd].mod_origin == "moderation", cmd)
end
assert(core.registered_chatcommands.revoke.mod_origin ~= "moderation")
assert(core.registered_chatcommands.mod.privs.moderation_manager)
assert(core.registered_chatcommands.unsanction.privs.moderation_sanction)
local mock = {}
local function stub(k, value)
	mock[k] = core[k]
	rawset(core, k, value)
end
local permissions = {moderation_manager=true, moderation_sanction=true}
local current, spec, now = "", "", 1000
local old_clock, old_has = M.now, M.has
M.now = function() return now end
M.has = function(_, priv) return permissions[priv] end
local viewer = {get_player_name=function() return "Manager" end}
local function user(hidden)
	return {get_meta=function() return {get_string=function() return hidden and "true" or "" end} end}
end
local players = {Sample=user(), Invisible=user(true)}
local accounts = {Sample=true, Invisible=true, Offline=true}
local ip = "192.0.2.6"
local ver = "5.9];button[0,0;1,1;fake;X]"
stub("get_player_information", function() return {version_string=ver, address=ip, avg_rtt=.05} end)
stub("get_player_by_name", function(n) return players[n] end)
stub("show_formspec", function(_, key, form) current, spec = key, form end)
stub("chat_send_player", function() end)
stub("get_auth_handler", function()
	return {iterate=function() return pairs(accounts) end, get_auth=function(n) return accounts[n] and {} end}
end)
local function send(fields, key)
	assert(M.receive_dashboard(viewer, key or current, fields))
end
local open = core.registered_chatcommands.mod.func
M.write("sanctions:Sample")
M.observe_client("Sample", {version_string=ver}, true)
assert(not open("Manager", "Invisible"))
assert(open("Manager", "Sample"))
for _, language in ipairs({"en", "fr"}) do
	local form = core.get_translated_string(language, spec)
	assert(form:find("Players", 1, true) and form:find("Reports", 1, true))
	assert(not form:find("Joueurs", 1, true))
end
assert(spec:find(core.formspec_escape(ver), 1, true) and not spec:find(ip, 1, true))
assert(not spec:find("Invisible", 1, true))
local count = 0
for x, y, w, h in spec:gmatch("%a+%[([%d.]+),([%d.]+);([%d.]+),([%d.]+);") do
	assert(tonumber(x)+tonumber(w) <= 11.3 and tonumber(y)+tonumber(h) <= 8.5)
	count = count+1
end
assert(count >= 20)
for i=2,5 do send({["tab"..i]=true}) end
send({tab1=true})
local _, public = core.registered_chatcommands.info.func("Manager", "Sample")
assert(not public:find(ip, 1, true))
send({reveal=true})
assert(not spec:find(ip, 1, true))
permissions.moderation_ip = true
send({reveal=true})
assert(spec:find(ip, 1, true))
send({find=true, search="Offline"})
assert(spec:find("Sample", 1, true) and not spec:find(ip, 1, true))
local reason = "test ][x,y;\\texte"
local fields = {mute=true, minutes="2", reason=reason}
local stale = current
send(fields)
assert(spec:find(core.formspec_escape(reason), 1, true))
send({confirm=true}, stale)
assert(not M.active("Sample", "mute"))
permissions.moderation_sanction = false
send({confirm=true})
assert(not M.active("Sample", "mute"))
permissions.moderation_sanction = true
send(fields)
players.Sample, M.online.Sample = nil, nil
send({confirm=true})
assert(not M.active("Sample", "mute"))
players.Sample = user()
M.observe_client("Sample", {version_string=ver}, true)
open("Manager","Sample")
send({ban=true, minutes="-2", reason=reason})
assert(not spec:find(";confirm;",1,true))
send(fields)
now = now+121
send({confirm=true})
assert(not M.active("Sample", "mute"))
open("Manager","Sample")
send(fields)
send({confirm=true, target="Offline", minutes="99", reason="fake"})
assert(M.active("Sample", "mute").expires == now+120 and not M.active("Offline", "mute"))
assert(M.history("Sample")[1].reason == reason)
send({tab2=true})
send({revoke=true, id="1", reason="Correction"})
send({confirm=true})
assert(not M.active("Sample", "mute") and M.history("Sample")[1].revoked)
M.sanction("Sample", "warn", "Manager", "Test", "staff")
assert(core.registered_chatcommands.unsanction.func("Manager", "Sample 2 note"))
assert(not M.history("Sample")[2].revoked)
send({confirm=true})
assert(M.history("Sample")[2].revoked)
local kicks = 0
stub("kick_player", function() kicks = kicks+1 return true end)
send({kick=true, reason=reason})
local ticket = current
send({confirm=true}, ticket)
send({confirm=true}, ticket)
assert(kicks == 1)
send(fields)
permissions.moderation_manager = false
send({confirm=true})
assert(#M.history("Sample") == 3)
M.online.Sample = nil
M.now, M.has = old_clock, old_has
for k, fn in pairs(mock) do rawset(core,k,fn) end
