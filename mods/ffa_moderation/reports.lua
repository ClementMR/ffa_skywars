local M = ffa_moderation
local S = M.S
local cooldown = M.number("report_delay", 60, 1, 3600)
local length = M.number("report_length", 160, 10, 300)
local retention = M.number("report_days", 30, 1, 365)*86400
local reports, last, pending = {}, {}, {}
M.reports = reports

local function pair(author, target)
	return author .. "/" .. target
end

local function remember(report)
	reports[report.id] = report
	last[report.author] = math.max(last[report.author] or 0, report.date)
	if not report.closed then pending[pair(report.author, report.target)] = true end
end

for _, k in ipairs(M.keys()) do
	if k:match("^report:%d+$") then remember(M.read(k)) end
end

local function purge()
	local now = M.now()
	for id, report in pairs(reports) do
		if report.closed and now - report.closed >= retention then
			M.write("report:" .. id)
			reports[id] = nil
		end
	end
	for name, date in pairs(last) do
		if now - date >= cooldown then last[name] = nil end
	end
	core.after(3600, purge)
end
purge()

function M.reason(value, max)
	return type(value) == "string" and #value <= (max or 160) and not value:find("%c") and value:find("%S")
end

local function report(author, param)
	local target, reason = param:match("^([%w_-]+)%s+(.+)$")
	if not target or target == author or not core.get_player_by_name(target) or not M.visible(target)
			or not M.visible(author) or not M.reason(reason, length) then
		return false, S("Joueur indisponible ou motif invalide (maximum @1 octets).", length)
	end
	if pending[pair(author, target)] then return false, S("Signalement déjà ouvert.") end
	local now = M.now()
	if last[author] and now - last[author] < cooldown then
		return false, S("Patientez encore @1 s.", cooldown - (now - last[author]))
	end
	local id = M.read("report_seq", 0) + 1
	local item = {id=id, author=author, target=target, reason=reason, date=now}
	M.write("report_seq", id)
	M.write("report:" .. id, item)
	remember(item)
	M.notify(S("Signalement #@1 concernant @2. Voir /ffa_reports.", id, target))
	return true, S("Signalement #@1 transmis au staff.", id)
end

function M.handle_report(name, id, action, note)
	local item = reports[id]
	if not M.has(name, "ffa_manager") or not item or item.closed
			or not M.visible(item.target) or not M.visible(item.author) then return false end
	if action == "claim" and not item.owner then
		item.owner, item.taken = name, M.now()
	elseif action == "close" and (item.owner == name or M.has(name, "ffa_config")) and M.reason(note) then
		item.closed, item.by, item.note = M.now(), name, note
		pending[pair(item.author, item.target)] = nil
	else
		return false
	end
	M.write("report:" .. id, item)
	core.log("action", ("[ffa_moderation] %s %s report #%d"):format(name, action, id))
	return true
end

function M.report_line(r)
	return S("#@1 • @2 • @3 → @4 • @5 • @6", r.id, os.date("!%d/%m %H:%M", r.date), r.author,
		r.target, r.reason, r.closed and S("Clos par @1 — @2", r.by, r.note) or r.owner or S("À traiter"))
end

core.register_chatcommand("report", {
	params="<joueur> <motif>",
	description=S("Signaler un joueur en privé au staff"),
	func=report,
})
core.register_chatcommand("ffa_reports", {
	privs={ffa_manager=true},
	params="[list|closed] [page] | claim <id> | close <id> <motif>",
	description=S("Gérer les signalements"),
	func=function(name, param)
		local cmd, id, note = param:match("^(%a*)%s*(%d*)%s*(.*)$")
		if cmd == "" or cmd == "list" or cmd == "closed" then
			local rows = {}
			for _, r in pairs(reports) do
				if (cmd == "closed") == (r.closed ~= nil) and M.visible(r.target) and M.visible(r.author) then
					rows[#rows+1] = M.report_line(r)
				end
			end
			return M.page(rows, id)
		end
		if M.handle_report(name, tonumber(id), cmd, note) then return true, S("Signalement mis à jour.") end
		return false, S("Action impossible. Vérifier le numéro, la prise en charge et le motif.")
	end,
})
