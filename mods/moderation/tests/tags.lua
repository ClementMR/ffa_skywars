local stats = core.registered_chatcommands.statsadmin.func
local rank = player_stats.get_kill_leader_rank
local function badge(name)
	return core.strip_colors(player_chat.prefix(name))
end

local privs, visible = core.get_player_privs, moderation.visible
rawset(core, "get_player_privs", function(n)
	return {server = n == "Owner", moderation_manager = n == "Owner" or n == "Staff",
		ffa_manager = n == "Builder", creative = n == "Creative"}
end)
assert(badge("Owner") == "[Admin] " and badge("Staff") == "[Manager] ")
assert(badge("Builder") == "[Manager] " and badge("Creative") == "")
assert(badge("Unknown") == "")
assert(stats("Owner", "set Regular playtime 359999"))
assert(badge("Regular") == "")
assert(player_stats.add("Regular", "playtime", 1))
assert(badge("Regular") == "[Veteran] ")

for i = 1, 21 do assert(stats("Owner", "set Leader" .. i .. " kills " .. (30 - i))) end
assert(badge("Leader1") == "[#1 Kills] " and badge("Leader10") == "[#10 Kills] ")
assert(badge("Leader11") == "" and rank("Leader20") == 20 and not rank("Leader21"))
assert(player_stats.add("Regular", "kills", 29))
assert(rank("Leader1") == 1 and badge("Regular") == "[#2 Kills] ")
assert(player_stats.add("Regular", "kills", 1))
assert(badge("Regular") == "[#1 Kills] " and rank("Leader1") == 2 and not rank("Leader20"))
local ok, text = core.registered_chatcommands.tags.func("Regular", "")
assert(ok and text:find("[#1 Kills]", 1, true))
assert(stats("Owner", "reset Regular kills"))
assert(badge("Regular") == "[Veteran] " and rank("Leader20") == 20)
assert(stats("Owner", "set Staff kills 50"))
assert(badge("Staff") == "[Manager] " and rank("Leader1") == 2)
assert(stats("Owner", "reset Staff kills"))

local all, tell = core.chat_send_all, core.chat_send_player
local count = 0
rawset(core, "chat_send_all", function(message)
	count = count + 1
	assert(core.strip_colors(message) == "[#1 Kills] " .. core.strip_colors(core.format_chat_message("Leader1", "gg")))
end)
rawset(core, "chat_send_player", function(name) assert(name == "Leader1") end)
moderation.write("spam:Leader1")
moderation.visible = function() return false end
assert(player_chat.chat_message("Leader1", "gg") and count == 0)
core.send_leave_message("Leader1", false)
assert(count == 0)
moderation.visible = visible
local check = core.check_player_privs
rawset(core, "check_player_privs", function() return true end)
assert(player_chat.chat_message("Leader1", "gg") and count == 1)
rawset(core, "check_player_privs", check)
rawset(core, "chat_send_all", all)
rawset(core, "chat_send_player", tell)
rawset(core, "get_player_privs", privs)
