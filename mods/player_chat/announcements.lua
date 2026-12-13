-- Luanti exposes these hooks for custom status and join/leave announcements.
-- luacheck: globals core.send_join_message core.send_leave_message core.get_server_status
local S = core.get_translator(core.get_current_modname())
local C = core.colorize

core.send_join_message = function(name)
	local joining = core.get_player_by_name(name)
	core.after(0.1, function()
		if not joining or core.get_player_by_name(name) ~= joining then return end
		core.chat_send_all(C("#A1A1AA", ">>> ") .. S("@1 joined the game.", C("#4ADE80", name)))
	end)
end

core.send_leave_message = function(name, timeout)
	local message = C("#A1A1AA", "<<< ") .. S("@1 left the game.", C("#de564a", name))
	if timeout then
		message = message .. " (timeout)"
	end

	core.chat_send_all(message)
end
