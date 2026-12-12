-- Luanti exposes these hooks for custom status and join/leave announcements.
-- luacheck: globals core.send_join_message core.send_leave_message core.get_server_status
local S = core.get_translator(core.get_current_modname())
local C = core.colorize

local last_logins = {}

local function rtt_details(info)
	local rtt = info and tonumber(info.avg_rtt)
	if not rtt or rtt ~= rtt or rtt < 0 or rtt > 60 then
		return nil
	end

	local milliseconds = math.floor(rtt * 1000 + 0.5)
	local color = milliseconds <= 80 and "#22C55E"
		or milliseconds <= 160 and "#F59E0B" or "#EF4444"
	return " - " .. C("#A1A1AA", "RTT: ")
		.. C(color, milliseconds .. " ms")
end

local function last_login(name)
	local timestamp = last_logins[name]
	if not timestamp then
		return nil
	end

	local diff = os.time() - timestamp

	local time
	if diff < 60 then
		time = diff .. "s ago"
	elseif diff < 3600 then
		time = math.floor(diff / 60) .. "m ago"
	elseif diff < 86400 then
		time = math.floor(diff / 3600) .. "h ago"
	else
		time = math.floor(diff / 86400) .. "d ago"
	end

	return " - " .. C("#A1A1AA", "Last seen: ")
		.. C("#38BDF8", time)
end

core.register_on_joinplayer(function(player, previous_login)
	last_logins[player:get_player_name()] = previous_login
end)

core.register_on_leaveplayer(function(player)
	last_logins[player:get_player_name()] = nil
end)

local function is_admin(name)
	return core.get_player_privs(name).creative or
		core.get_player_privs(name).protection_bypass
end

local function is_manager(name)
	local privs = core.get_player_privs(name)
	return privs.ffa_manager or privs.moderation_manager
end

local admin_color = "#D10000"
local manager_color = "#D100D1"
local player_color = "#00D100"

local leave_message = core.send_leave_message
core.send_leave_message = function(name, timed_out)
	if moderation.visible(name) then leave_message(name, timed_out) end
end

local status = core.get_server_status
core.get_server_status = function(name, joined)
	local message = status(name, joined)
	if not message or message == "" then return message end
	local visible, hidden = {}, false
	for _, player in ipairs(core.get_connected_players()) do
		local other = player:get_player_name()
		if moderation.visible(other) then visible[#visible+1] = other else hidden = true end
	end
	if hidden then return S("Online players: @1", table.concat(visible, ", ")) end
	return message
end

core.send_join_message = function(name)
	core.after(0.1, function()
		if not core.get_player_by_name(name) or not moderation.visible(name) then
			return
		end

		local details = ""

		local rtt = rtt_details(core.get_player_information(name))
		if rtt then
			details = rtt
		end

		local seen = last_login(name)
		if seen then
			details = details .. seen
		end

		local color = player_color
		if is_admin(name) then
			color = admin_color
		elseif is_manager(name) then
			color = manager_color
		end

		local text = S("@1 joined the game.", C(color, name))
		core.chat_send_all("*** " .. text .. details)
	end)
end

function skywars.chat_message(name, message)
	if message:sub(1, 1) == "/" then return false end
	if moderation.block_chat(name, message) then return true end
	if is_admin(name) then
		core.chat_send_all(C(admin_color, "[Admin] ") .. core.format_chat_message(name, message))
		return true
	elseif is_manager(name) then
		core.chat_send_all(C(manager_color, "[Manager] ") .. core.format_chat_message(name, message))
		return true
	end

	core.chat_send_all(C(player_color, "[Player] ") .. core.format_chat_message(name, message))
	return true
end

core.register_on_chat_message(skywars.chat_message)
