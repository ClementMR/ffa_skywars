local M = moderation
local sent, private, time = {}, {}, M.now
local all, tell, privs = core.chat_send_all, core.chat_send_player, core.get_player_privs
local check = core.check_player_privs
rawset(core, "chat_send_all", function(text) sent[#sent+1] = core.strip_colors(text) end)
rawset(core, "chat_send_player", function(_, text) private[#private+1] = text end)
rawset(core, "get_player_privs", function(n) return {server=n=="Adm", moderation_manager=n=="Mgr"} end)
rawset(core, "check_player_privs", function(n) return n ~= "NoVoice" end)
local now = 1000000
M.now = function() return now end
local chat = player_chat.chat_message
for _, n in ipairs({"Adm","Mgr","User","Other","Abuse","Burst","Muted","NoVoice"}) do
	M.write("sanctions:" .. n)
	M.write("spam:" .. n)
end
assert(not chat("User", "/help"))
chat("NoVoice", "salut")
chat("User", "SALUT A")
assert(#sent == 0 and not M.read("spam:User"))
chat("Adm", "GG")
chat("Mgr", "OK")
chat("User", "123456")
assert(#sent == 3 and sent[1]:find("Admin") and sent[2]:find("Manager"))
assert(sent[3] == core.strip_colors(core.format_chat_message("User", "123456")))
for _, text in ipairs({"salut","hello","Salût","salut","salut"}) do chat("User", text) end
chat("Other", "salut")
assert(#sent == 8 and M.history("User")[1].rule == "repeat" and #M.history("Other") == 0)
chat("Abuse", "CONNARD")
chat("Abuse", "f.u.c.k")
chat("Abuse", "con")
assert(#M.history("Abuse") == 2 and not M.ban_check("Abuse"))
chat("Abuse", "putain")
assert(M.active("Abuse", "ban").expires == now + 86400)
now = now + 86401
chat("Abuse", "connard")
assert(M.history("Abuse")[4].kind == "kick")
now = now + 604801
chat("Abuse", "connard")
chat("Abuse", "connard")
assert(not M.ban_check("Abuse"))
M.sanction("Muted", "mute", "Test", "Test", "test", 10)
chat("Muted", "CONNARD")
assert(#M.history("Muted") == 1 and #sent == 8)
for i = 1,8 do chat("Burst", "msg" .. i) end
assert(#sent == 14 and M.active("Burst", "mute") and #private >= 4)
M.now = time
rawset(core, "chat_send_all", all)
rawset(core, "chat_send_player", tell)
rawset(core, "get_player_privs", privs)
rawset(core, "check_player_privs", check)
