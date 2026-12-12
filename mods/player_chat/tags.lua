local S = core.get_translator(core.get_current_modname())
local function setting(key, default, min, max)
	local n = tonumber(core.settings:get("player_chat_" .. key))
	return n and n >= min and n <= max and math.floor(n) or default
end

local places = setting("places", 10, 0, 20)
local minimum = setting("min_kills", 1, 1, 1000000)
local hours = setting("veteran_hours", 100, 0, 100000)
local podium = {"#FACC15", "#CBD5E1", "#FB923C"}

function player_chat.tag(name)
	local privs = core.get_player_privs(name)
	if privs.server then return {label = "Admin", color = "#F87171"} end
	if privs.moderation_manager or privs.ffa_manager then
		return {label = "Manager", color = "#C084FC"}
	end

	local stats = player_stats.get(name)
	if not stats then return end
	if places > 0 and stats.kills >= minimum then
		local rank = player_stats.get_kill_leader_rank(name)
		if rank and rank <= places then
			return {label = "#" .. rank .. " Kills", color = podium[rank] or "#38BDF8"}
		end
	end
	if hours > 0 and stats.playtime >= hours * 3600 then
		return {label = "Veteran", color = "#34D399"}
	end
end

function player_chat.prefix(name)
	local tag = player_chat.tag(name)
	return tag and core.colorize(tag.color, "[" .. tag.label .. "]") .. " " or ""
end

core.register_chatcommand("tags", {
	description = S("Show your chat badge and how to earn one"),
	func = function(name)
		local prefix = player_chat.prefix(name)
		local lines = {prefix ~= "" and S("Your badge: @1", prefix) or S("You have no chat badge yet.")}
		if places > 0 then
			lines[#lines + 1] = S("Stay in the top @1 on /top kills. Minimum kills: @2.", places, minimum)
		end
		if hours > 0 then
			lines[#lines + 1] = S("Veteran: play for @1 hours. See /stats.", hours)
		end
		lines[#lines + 1] = S("Only one badge is shown. Staff roles take priority, then kills, then playtime.")
		return true, table.concat(lines, "\n")
	end,
})
