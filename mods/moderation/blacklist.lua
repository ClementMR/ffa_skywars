local M = moderation
local S = M.S
local rules, edits = nil, M.read("blacklist", {})
local mode = core.settings:get("moderation_blacklist") or "kick"
local profile_delay = M.number("profile_delay", 5, 2, 30)

function M.alert(name, message)
	local session = M.online[name]
	if session then
		local alerts = session.alerts or {}
		alerts[#alerts+1] = {date=M.now(), message=message}
		if #alerts > 12 then table.remove(alerts, 1) end
		session.alerts = alerts
	end
	if M.visible(name) then M.notify(S("Alert for @1 — @2", name, message)) end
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
	local profile = data.headless
	if type(profile) ~= "table" or not valid(profile.name) or not valid(profile.source)
			or not valid(profile.version) or data.exact[profile.version]
			or type(profile.protocol) ~= "number" or type(profile.formspec) ~= "number"
			or profile.protocol < 1 or profile.formspec < 1 then return false end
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
if not reload() then core.log("error", "[moderation] invalid clients.json") end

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

local function matches_profile(info, profile)
	return info and profile and edits[profile.version] == nil
		and info.version_string == profile.version and info.protocol_version == profile.protocol
		and info.formspec_version == profile.formspec
end

-- Check twice, after allowing time for the client to report window information.
-- An inconsistent declaration with a functioning GUI warrants review only.
function M.check_headless(name, session, policy)
	local profile = rules and rules.headless
	if policy == "off" or not session or not profile or session.version ~= profile.version
			or not matches_profile(core.get_player_information(name), profile) then return end
	local saw_window = core.get_player_window_information(name) ~= nil
	core.after(profile_delay, function()
		if M.online[name] ~= session or not rules or rules.headless ~= profile
				or not matches_profile(core.get_player_information(name), profile) then return end
		local no_window = not saw_window and core.get_player_window_information(name) == nil
		local detail = S("@1 profile: version @2, protocol @3, formspec @4",
			profile.name, profile.version, profile.protocol, profile.formspec)
		if no_window and policy == "kick" then
			M.sanction(name, "kick", "Server", S("Disallowed automated client profile. Use an official client."),
				"client/" .. profile.name)
		else
			M.alert(name, detail .. (no_window and S(" (no window information)") or S(" (window reported)")))
		end
	end)
end

core.register_on_joinplayer(function(player)
	local name = player:get_player_name()
	local session = M.online[name]
	if not session or mode == "off" then return end
	local action, match = M.classify(session.version)
	if action == "kick" and mode == "kick" then
		M.sanction(name, "kick", "Server", S("Disallowed version (@1). Use an official client.", match), "client")
	elseif action then
		M.alert(name, S("Review the reported version (@1).", match))
	else
		M.check_headless(name, session, mode)
	end
end)

local function command(author, param)
	local cmd, arg = param:match("^(%a+)%s*(.-)%s*$")
	if cmd == "check" and valid(arg) then
		local action, label = M.classify(arg)
		return true, action and action .. " — " .. label or S("No match.")
	elseif cmd == "list" then
		local rows = {}
		for v, label in pairs(rules and rules.exact or {}) do
			if edits[v] == nil then rows[#rows+1] = v .. " — " .. label end
		end
		for v, label in pairs(edits) do
			rows[#rows+1] = v .. " — " .. (label or S("local exception"))
		end
		for id, label in pairs(rules and rules.builds or {}) do rows[#rows+1] = id .. " — " .. label end
		for _, word in ipairs(rules and rules.hints or {}) do rows[#rows+1] = S("Hint @1", word) end
		if rules then rows[#rows+1] = S("Headless client profile: @1", rules.headless.name) end
		return M.page(rows, arg)
	end
	if not M.has(author, "moderation_config") then return false, S("Requires moderation_config.") end
	if cmd == "reload" and arg == "" then
		if not reload() then return false, S("File rejected. Previous list retained.") end
	elseif cmd == "remove" and valid(arg) then
		if edits[arg] == false then edits[arg] = nil else edits[arg] = false end
	elseif cmd == "add" then
		local v, label = arg:match("^(%S+) (.+)$")
		if not valid(v) or not valid(label) then return false, S("Version and label required.") end
		edits[v] = label
	else
		return false, S("See /help blacklist.")
	end
	M.write("blacklist", edits)
	core.log("action", "[moderation] " .. author .. " blacklist " .. cmd)
	return true, S("List updated.")
end

core.register_chatcommand("blacklist", {
	privs={moderation_manager=true},
	params="list [page] | check <version> | add <version> <label> | remove <version> | reload",
	description=S("Review or edit disallowed builds"),
	func=command,
})
