local M = ffa_moderation
local S = M.S

local function date(t)
	if not t or t < 1 then return S("inconnue") end
	return os.date("!%d/%m/%Y %H:%M UTC", t)
end

function M.roster(filter, tab)
	local seen, list = {}, {}
	local function add(name)
		if seen[name] or not name:lower():find(filter, 1, true) or not M.visible(name) then return end
		seen[name] = true
		list[#list+1] = name
	end
	if tab == 4 then
		for name, session in pairs(M.online) do
			if session.alerts then add(name) end
		end
	elseif tab == 5 then
		for _, report in pairs(M.reports) do
			if not report.closed and M.visible(report.author) then add(report.target) end
		end
	else
		for name in pairs(M.clients) do add(name) end
		local auth = core.get_auth_handler()
		if auth.iterate then
			for name in auth.iterate() do add(name) end
		end
	end
	table.sort(list, function(a, b)
		local x, y = M.online[a] ~= nil, M.online[b] ~= nil
		if x ~= y then return x end
		return a:lower() < b:lower()
	end)
	return list
end

local function network(name, info)
	local ip = info and M.ip(info.address)
	if not ip then return S("Adresse indisponible.") end
	local associated = M.read("accounts:" .. M.ip_key(ip), {})
	for other in pairs(M.online) do
		local data = core.get_player_information(other)
		if data and ip == M.ip(data.address) then associated[other] = true end
	end
	local list = {}
	for account in pairs(associated) do
		if account ~= name and M.visible(account) then list[#list+1] = account end
	end
	table.sort(list)
	return S("IP actuelle @1 • autres inscriptions ou sessions visibles @2", ip, table.concat(list, ", "))
end

local function sanctions(name, lines, full)
	local warnings, records = 0, M.history(name)
	for i=#records,1,-1 do
		local r = records[i]
		if not r.revoked and r.kind == "warn" then warnings = warnings + 1 end
		local active = not r.revoked and r.expires > M.now()
		if full or active then
			local status = r.revoked and S("Corrigée par @1 le @2 — @3",
				r.revoked.author, date(r.revoked.date), r.revoked.reason)
				or (active and S("Active jusqu’au @1", date(r.expires)))
				or (r.expires > r.date and S("Expirée le @1", date(r.expires))) or ""
			lines[#lines+1] = S("N° @1 • @2 • @3 par @4 • @5", i, date(r.date), M.labels[r.kind], r.author, r.rule)
			lines[#lines+1] = r.reason .. " " .. status
		end
	end
	lines[#lines+1] = S("@1 avertissement(s) • @2 entrée(s) locales", warnings, #records)
	local ban, expires = M.external_ban(name)
	if ban then lines[#lines+1] = S("Ban xban2 indépendant • fin @1", date(expires)) end
end

function M.profile(viewer, state, reveal)
	local name = state.target
	local session, record = M.online[name], M.clients[name] or {}
	local info = session and core.get_player_information(name)
	local lines = {}
	if reveal and M.has(viewer, "ffa_ip") then
		lines[#lines+1] = network(name, info)
		core.log("action", "[ffa_moderation] " .. viewer .. " view_ip " .. name)
	end
	if state.tab == 1 then
		local rtt = info and tonumber(info.avg_rtt)
		local auth = core.get_auth_handler().get_auth(name) or {}
		lines[#lines+1] = S("Dernière connexion • @1", date(record.last or auth.last_login))
		lines[#lines+1] = S("Version @1 • protocole @2", M.version(record.version), record.protocol or "—")
		lines[#lines+1] = S("RTT @1 • VPN @2", rtt and ("%.0f ms"):format(rtt*1000) or "—",
			session and session.vpn or S("non vérifié"))
		local alerts = session and session.alerts or {}
		lines[#lines+1] = S("Alertes de session • @1", #alerts)
		if #alerts > 0 then lines[#lines+1] = alerts[#alerts].message end
		sanctions(name, lines, false)
	elseif state.tab == 2 then
		sanctions(name, lines, true)
	elseif state.tab == 3 then
		for version, protocol in pairs(record.versions or {}) do
			local action, label = M.classify(version)
			lines[#lines+1] = S("@1 • protocole @2", M.version(version), protocol)
			if action then lines[#lines+1] = action .. " — " .. label end
		end
	elseif state.tab == 4 then
		for _, alert in ipairs(session and session.alerts or {}) do
			lines[#lines+1] = date(alert.date) .. " • " .. alert.message
		end
	else
		for _, item in pairs(M.reports) do
			if item.target == name and M.visible(item.author) then lines[#lines+1] = M.report_line(item) end
		end
	end
	if #lines == 0 then return S("Aucune donnée pour cette rubrique.") end
	return table.concat(lines, "\n")
end
