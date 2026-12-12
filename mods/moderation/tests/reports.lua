local M = moderation
local get, has, clock = core.get_player_by_name, M.has, M.now
local now = os.time()
M.now = function() return now end
M.has = function(name, priv) return name == "Manager" and priv == "moderation_manager" end
rawset(core, "get_player_by_name", function()
	return {get_meta=function() return {get_string=function() return "" end} end}
end)
local submit = core.registered_chatcommands.report.func
local n = "Witness" .. M.read("report_seq", 0)
assert(not submit(n, "Target " .. ("a"):rep(161)))
assert(not submit(n, n .. " test"))
assert(submit(n, "Target texte ];[,"))
local id = M.read("report_seq")
assert(not submit(n, "Other test"))
now = now + 65
assert(not submit(n, "Target autre texte"))
assert(not M.handle_report("Other", id, "claim"))
assert(M.handle_report("Manager", id, "claim"))
assert(not M.handle_report("Manager", id, "claim"))
assert(M.handle_report("Manager", id, "close", "Test"))
assert(not M.handle_report("Manager", id, "close", "Test"))
assert(#M.history("Target") == 0)
M.now, M.has = clock, has
rawset(core, "get_player_by_name", get)
