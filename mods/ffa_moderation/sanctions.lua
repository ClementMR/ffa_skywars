local M = ffa_moderation
local S = M.S
core.register_privilege("ffa_sanction", {
	description=S("Appliquer et corriger des sanctions FFA"),
	give_to_admin=true, give_to_singleplayer=false,
})

function M.visible(name)
	local p = core.get_player_by_name(name)
	return not p or p:get_meta():get_string("skywars:vanished") ~= "true"
end

function M.notify(message)
	for _, p in ipairs(core.get_connected_players()) do
		local name = p:get_player_name()
		if M.has(name, "ffa_manager") then core.chat_send_player(name, message) end
	end
end

-- xban2 returns aliases (including IPs). Never expose them or mutate this entry.
function M.external_ban(name)
	local api = rawget(_G, "xban")
	if type(api) ~= "table" or type(api.get_info) ~= "function" then return end
	local ok, names, banned, rec = pcall(api.get_info, name)
	if ok and names and banned == true then return true, rec and rec.expires end
end

function M.history(name)
	return M.read("sanctions:" .. name, {})
end

function M.active(name, kind)
	local latest
	for _, entry in ipairs(M.history(name)) do
		if entry.kind == kind and not entry.revoked and entry.expires > M.now()
				and (not latest or entry.expires > latest.expires) then
			latest = entry
		end
	end
	return latest
end

local labels = {warn=S("Avertissement"), kick=S("Expulsion"), mute=S("Silence"), ban=S("Ban temporaire")}
M.labels = labels
local leaving = {}
core.register_on_leaveplayer(function(p) leaving[p:get_player_name()] = nil end)

function M.sanction(name, kind, author, reason, rule, seconds)
	local timed = kind == "ban" or kind == "mute"
	if not labels[kind] or not reason or not reason:find("%S") then return end
	if timed and (not seconds or seconds < 1 or seconds > 31536000 or seconds % 1 ~= 0) then return end
	local eject = kind == "kick" or kind == "ban"
	if eject and leaving[name] then return end
	local when, history = M.now(), M.history(name)
	local entry = {
		id=#history + 1, kind=kind, author=author, reason=reason, rule=rule, date=when,
		expires=when + (timed and seconds or 0), backend="local",
	}
	history[entry.id] = entry
	M.write("sanctions:" .. name, history)
	local msg = S("@1 — @2", labels[kind], reason)
	if timed then msg = msg .. " " .. S("Fin @1", os.date("!%Y-%m-%d %H:%M UTC", entry.expires)) end
	if core.get_player_by_name(name) then
		if eject then
			leaving[name] = true
			if not core.kick_player(name, msg) then leaving[name] = nil end
		else
			core.chat_send_player(name, msg)
		end
	end
	if M.visible(name) then
		M.notify(S("@1 • @2 • compte local #@3 • @4", name, labels[kind], entry.id, rule))
	end
	core.log("action", ("[ffa_moderation] %s %s %s #%d %s"):format(author, kind, name, entry.id, rule))
	return entry
end

function M.revoke(name, id, author, reason)
	local history = M.history(name)
	local entry = history[id]
	if not entry or entry.revoked or not reason:find("%S") then return false end
	entry.revoked = {author=author, date=M.now(), reason=reason}
	M.write("sanctions:" .. name, history)
	core.log("action", ("[ffa_moderation] %s revoke %s #%d"):format(author, name, id))
	return true
end

function M.ban_check(name)
	local ban = M.active(name, "ban")
	if ban then
		return S("Compte suspendu jusqu’au @1 — @2", os.date("!%Y-%m-%d %H:%M UTC", ban.expires), ban.reason)
	end
end
core.register_on_prejoinplayer(M.ban_check)

core.register_chatcommand("ffa_revoke", {
	params = "<pseudo> <id> <motif>",
	privs = {ffa_manager=true, ffa_sanction=true},
	description = S("Corriger uniquement une sanction locale"),
	func = function(author, param)
		local name, id, reason = param:match("^(%S+) (%d+) (.+)$")
		if name and M.visible(name) and #reason <= 160 and not reason:find("%c")
				and M.revoke(name, tonumber(id), author, reason) then
			return true, S("Correction enregistrée.")
		end
		return false, S("Sanction introuvable, déjà corrigée ou motif invalide.")
	end,
})
