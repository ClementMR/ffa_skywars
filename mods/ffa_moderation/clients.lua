local M = ffa_moderation
local S = M.S
local size = math.floor(M.number("page", 10, 1, 25))
M.online, M.clients = {}, {}
for _, key in ipairs(M.keys()) do
	local name = key:match("^client:(.+)$")
	if name then M.clients[name] = M.read(key) end
end

function M.page(rows, page)
	table.sort(rows)
	page = math.max(1, tonumber(page) or 1)
	local start = (page - 1) * size + 1
	if start > #rows then return true, S("Aucun résultat sur cette page.") end
	return true, S("Page @1/@2", page, math.ceil(#rows/size)) .. "\n" ..
		table.concat(rows, "\n", start, math.min(start + size - 1, #rows))
end

function M.version(v)
	return v and v ~= "" and v or S("inconnue")
end

function M.observe_client(name, info, joining)
	info = info or {}
	local v = info.version_string
	if type(v) ~= "string" or v:find("%c") or #v > 256 then v = "" end
	local protocol = tonumber(info.protocol_version) or "?"
	local record = M.clients[name] or {versions={}}
	local session = M.online[name] or {}
	if joining then
		session = {}
		record.last = M.now()
	end
	session.version, session.protocol = v, protocol
	M.online[name] = session
	if joining or record.versions[v] ~= protocol or record.version ~= v then
		record.versions[v] = protocol
		record.version, record.protocol = v, protocol
		M.clients[name] = record
		M.write("client:" .. name, record)
	end
	return session
end

core.register_on_joinplayer(function(player)
	local name = player:get_player_name()
	M.observe_client(name, core.get_player_information(name), true)
end)
core.register_on_leaveplayer(function(player) M.online[player:get_player_name()] = nil end)

function M.client_counts()
	local counts = {}
	for name, record in pairs(M.clients) do
		if M.visible(name) then
			for v in pairs(record.versions) do counts[v] = (counts[v] or 0) + 1 end
		end
	end
	return counts
end

local function line(name, v, p)
	return S("@1 — @2 (protocole @3)", name, M.version(v), p)
end

local function query(_, param)
	local cmd, arg = param:match("^(%a+)%s*(.-)%s*$")
	local rows, page = {}, 1
	if cmd == "stats" then
		page = arg
		for v, count in pairs(M.client_counts()) do
			rows[#rows+1] = S("@1 — @2 comptes uniques", M.version(v), count)
		end
	elseif cmd == "online" then
		page = arg
		for name, data in pairs(M.online) do
			if M.visible(name) then rows[#rows+1] = line(name, data.version, data.protocol) end
		end
	elseif cmd == "scan" then
		local count = 0
		for _, player in ipairs(core.get_connected_players()) do
			local name = player:get_player_name()
			if (arg == "" or arg == name) and M.visible(name) then
				M.observe_client(name, core.get_player_information(name))
				count = count + 1
			end
		end
		return true, S("@1 comptes analysés. Voir /ffa_clients online.", count)
	elseif (cmd == "contains" or cmd == "exact" or cmd == "player") and arg ~= "" then
		local value, n = arg:match("^(.-) #(%d+)$")
		arg, page = value or arg, n or page
		for name, record in pairs(M.clients) do
			if M.visible(name) then
				for v, protocol in pairs(record.versions) do
					if (cmd == "player" and name == arg) or (cmd == "exact" and v == arg)
							or (cmd == "contains" and M.lower(v):find(M.lower(arg), 1, true)) then
						rows[#rows+1] = line(name, v, protocol)
					end
				end
			end
		end
	else
		return false, S("Voir /help ffa_clients.")
	end
	return M.page(rows, page)
end

core.register_chatcommand("ffa_clients", {
	privs={ffa_manager=true},
	params="scan [joueur] | stats [page] | online [page] | contains <texte> | exact <version> | player <pseudo>",
	description=S("Versions déclarées et protocoles des comptes"),
	func=query,
})
