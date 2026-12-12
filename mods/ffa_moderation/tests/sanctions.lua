local M = ffa_moderation
local name = "TestBan"
local now = M.now
local first = not M.read("test_restart")
M.now = function() return first and 1000 or 1200 end
if first then
	local x = rawget(_G, "xban")
	if x then
		assert(x.ban_player(name, "Test", os.time() + 3600, "Test externe"))
		assert(M.external_ban(name))
	end
	M.sanction(name, "ban", "Test", "A", "test", 100)
	M.sanction(name, "ban", "Test", "B", "test", 300)
	assert(M.ban_check(name) and M.revoke(name, 2, "Test", "Correction"))
	assert(M.active(name, "ban").id == 1)
	assert(not M.revoke(name, 2, "Test", "Doublon"))
	if x then assert(M.external_ban(name)) end
	M.sanction(name, "mute", "Test", "C", "test", 300)
	M.write("test_restart", true)
else
	assert(not M.ban_check(name) and M.active(name, "mute"))
	assert(#M.history(name) == 3 and M.history(name)[2].revoked)
	if core.get_modpath("xban2") then assert(M.external_ban(name)) end
	core.log("action", "PASS restart")
end
M.now = now
