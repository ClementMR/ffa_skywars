local S = core.get_translator(core.get_current_modname())

local places = 20
local minimum = 100
local hours = 100
local podium = {"#FACC15", "#CBD5E1", "#FB923C"}

function player_chat.tags(name)
	local privs = core.get_player_privs(name)
	local tags = {}

	if privs.server then
		return {{label = "Admin", color = "#F87171"}}
	end
	if privs.moderation_manager or privs.ffa_manager then
		return {{label = "Manager", color = "#C084FC"}}
	end

	local stats = player_stats.get(name)
	if not stats then return tags end

	if hours > 0 and stats.playtime >= hours * 3600 then
		tags[#tags + 1] = {label = "Veteran", color = "#34D399"}
	end

	if places > 0 and stats.kills >= minimum then
		local rank = player_stats.get_kill_leader_rank(name)
		if rank and rank <= places then
			tags[#tags + 1] = {
				label = S("#@1 Kills", rank),
				color = podium[rank] or "#38BDF8"
			}
		end
	end

	return tags
end

function player_chat.prefix(name)
	local prefix = ""

	for _, tag in ipairs(player_chat.tags(name)) do
		prefix = prefix .. core.colorize(tag.color, "[" .. tag.label .. "]") .. " "
	end

	return prefix
end

core.register_chatcommand("tags", {
	description = S("Show your chat badges and how to earn them"),
	func = function(name)
		local prefix = player_chat.prefix(name)
		local lines = {prefix ~= "" and S("Your badges: @1", prefix) or S("You have no chat badges yet.")}
		if places > 0 then
			lines[#lines + 1] = S("Stay in the top @1 on /top kills. Minimum kills: @2.", places, minimum)
		end
		if hours > 0 then
			lines[#lines + 1] = S("Veteran: play for @1 hours. See /stats.", hours)
		end
		return true, table.concat(lines, "\n")
	end,
})