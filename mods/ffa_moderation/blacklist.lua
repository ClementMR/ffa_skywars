local M = ffa_moderation
local S = M.S
local rules, edits = nil, M.read("blacklist", {})
local mode = core.settings:get("ffa_mod_blacklist") or "kick"

function M.alert(name, message)
	local session = M.online[name]
	if session then
		local alerts = session.alerts or {}
		alerts[#alerts+1] = {date=M.now(), message=message}
		if #alerts > 12 then table.remove(alerts, 1) end
		session.alerts = alerts
	end
	if M.visible(name) then M.notify(S("Alerte @1 — @2", name, message)) end
end

local function valid(s)
	return type(s) == "string" and #s <= 128 and s:find("%S") and not s:find("%c")
end

function M.load_blacklist(data)
	if type(data) ~= "table" or type(data.source) ~= "table" or not valid(data.source.revision)
			or type(data.builds) ~= "table" or not next(data.builds)
			or type(data.exact) ~= "table" or type(data.hints) ~= "table" or #data.hints == 0 then return false end
	local count = 0
	for v, label in pairs(data.exact) do
		if not valid(v) or not valid(label) then return false end
		count = count + 1
	end
	if count ~= 7 then return false end
	for id, label in pairs(data.builds) do
		if not valid(id) or not id:match("^%x+$") or (#id ~= 7 and #id ~= 9)
				or not valid(label) then return false end
	end
	for i, word in pairs(data.hints) do
		if type(i) ~= "number" or not valid(word) or not word:match("^[%w_-]+$") then return false end
	end
	rules = data
	return true
end

local function reload()
	return M.load_blacklist(M.json(M.path .. "/clients.json"))
end
if not reload() then core.log("error", "[ffa_moderation] clients.json invalide") end

function M.classify(v)
	if not valid(v) then return end
	if edits[v] == false then return end
	local exact = edits[v] or (rules and rules.exact[v])
	if exact then return "kick", exact end
	if not rules then return end
	local text = v:lower()
	local id = text:match("^%d+%.%d+%.%d+%-dev%-(%x+)$") or text:match("^%d+%.%d+%.%d+%-(%x+)$")
	local match = id and rules.builds[id]
	if match and not match:find("|", 1, true) then return "kick", id .. " " .. match end
	for token in text:gmatch("%x+") do
		if rules.builds[token] then return "alert", token .. " " .. rules.builds[token] end
	end
	for _, word in ipairs(rules.hints) do
		if text:find(word, 1, true) then return "alert", word end
	end
end

core.register_on_joinplayer(function(player)
	local name = player:get_player_name()
	local session = M.online[name]
	if not session or mode == "off" then return end
	local action, match = M.classify(session.version)
	if action == "kick" and mode == "kick" then
		M.sanction(name, "kick", "FFA", S("Version interdite (@1). Utilisez un client officiel.", match), "client")
	elseif action then
		M.alert(name, S("Vérifier la version déclarée (@1).", match))
	end
end)

local function command(author, param)
	local cmd, arg = param:match("^(%a+)%s*(.-)%s*$")
	if cmd == "check" and valid(arg) then
		local action, label = M.classify(arg)
		return true, action and action .. " — " .. label or S("Aucune correspondance.")
	elseif cmd == "list" then
		local rows = {}
		for v, label in pairs(rules and rules.exact or {}) do
			if edits[v] == nil then rows[#rows+1] = v .. " — " .. label end
		end
		for v, label in pairs(edits) do
			rows[#rows+1] = v .. " — " .. (label or S("exception locale"))
		end
		for id, label in pairs(rules and rules.builds or {}) do rows[#rows+1] = id .. " — " .. label end
		for _, word in ipairs(rules and rules.hints or {}) do rows[#rows+1] = S("Indice @1", word) end
		return M.page(rows, arg)
	end
	if not M.has(author, "ffa_config") then return false, S("Privilège ffa_config requis.") end
	if cmd == "reload" and arg == "" then
		if not reload() then return false, S("Fichier rejeté, liste précédente conservée.") end
	elseif cmd == "remove" and valid(arg) then
		if edits[arg] == false then edits[arg] = nil else edits[arg] = false end
	elseif cmd == "add" then
		local v, label = arg:match("^(%S+) (.+)$")
		if not valid(v) or not valid(label) then return false, S("Version et libellé requis.") end
		edits[v] = label
	else
		return false, S("Voir /help ffa_blacklist.")
	end
	M.write("blacklist", edits)
	core.log("action", "[ffa_moderation] " .. author .. " blacklist " .. cmd)
	return true, S("Liste mise à jour.")
end

core.register_chatcommand("ffa_blacklist", {
	privs={ffa_manager=true},
	params="list [page] | check <version> | add <version> <libellé> | remove <version> | reload",
	description=S("Examiner ou modifier les versions interdites"),
	func=command,
})
