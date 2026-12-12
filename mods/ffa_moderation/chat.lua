local M = ffa_moderation
local S = M.S
local enabled = M.enabled("chat", true)
local strikes = M.number("strikes", 3, 1, 100)
local period = M.number("period", 604800, 1, 31536000)
local suspension = M.number("ban", 86400, 1, 31536000)
local caps = M.number("caps", 6, 1, 100)
local repeats = M.number("repeats", 3, 1, 30)
local repeat_window = M.number("repeat_window", 10, 1, 120)
local rate = M.number("rate", 6, 1, 50)
local window = M.number("window", 4, 1, 60)
local mute = M.number("mute", 30, 1, 3600)

-- The previous ban closes its cycle. Corrections invalidate individual points.
local function offense(name, rule)
	local count, now, history = 1, M.now(), M.history(name)
	for i = #history, 1, -1 do
		local item = history[i]
		if item.date <= now - period then break end
		if item.rule:sub(1, 5) == "chat/" and not item.revoked then
			if item.kind == "ban" then break end
			count = count + 1
		end
	end
	return M.sanction(name, count >= strikes and "ban" or "kick", "FFA",
		S("Contenu interdit (@1/@2)", count, strikes), "chat/" .. rule, suspension)
end

local function spam(name, text)
	local key = "spam:" .. name
	local now, hash = M.now(), core.sha256(M.normalize(text))
	local recent, total, same, warned = {}, 0, 0, false
	for _, event in ipairs(M.read(key, {})) do
		local age = now - event.at
		if age >= 0 and age < math.max(window, repeat_window) then
			recent[#recent + 1] = event
			if age < window then
				total = total + 1
				warned = warned or event.limited
			end
			if age < repeat_window and event.hash == hash then same = same + 1 end
		end
	end
	if same >= repeats then
		M.write(key)
		M.sanction(name, "kick", "FFA", S("Message répété trop souvent."), "repeat")
		return true
	end
	local limited = total >= rate
	if limited and warned then
		M.write(key)
		M.sanction(name, "mute", "FFA", S("Débit excessif."), "rate", mute)
		return true
	end
	recent[#recent + 1] = {hash=hash, at=now, limited=limited}
	M.write(key, recent)
	if limited then core.chat_send_player(name, S("Ralentissez avant le prochain message.")) end
	return limited
end

function M.block_chat(name, text)
	if not M.has(name, "shout") then
		core.chat_send_player(name, S("Vous n’avez pas le droit de parler."))
		return true
	end
	local silence = M.active(name, "mute")
	if silence then
		core.chat_send_player(name, S("Silence encore @1 s.", silence.expires - M.now()))
		return true
	end
	if not enabled then return false end
	local hit = M.filter(text, "chat")
	if hit then
		if hit.ambiguous then
			core.chat_send_player(name, S("Formulation ambiguë, merci de reformuler."))
		else
			offense(name, hit.rule)
		end
		return true
	end
	if M.shouting(text, caps) then
		core.chat_send_player(name, S("Évitez les messages tout en majuscules."))
		return true
	end
	return spam(name, text)
end
