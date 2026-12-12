local path = core.get_modpath(core.get_current_modname())
local S = core.get_translator(core.get_current_modname())
player_chat = {}

dofile(path .. "/tags.lua")
dofile(path .. "/announcements.lua")

function player_chat.chat_message(name, message)
	if message:sub(1, 1) == "/" then return false end
	if not moderation.visible(name) then
		core.chat_send_player(name, S("Leave vanish mode before speaking in public chat."))
		return true
	end
	if moderation.block_chat(name, message) then return true end
	core.chat_send_all(player_chat.prefix(name) .. core.format_chat_message(name, message))
	return true
end

core.register_on_chat_message(player_chat.chat_message)
