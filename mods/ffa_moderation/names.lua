local M = ffa_moderation
local S = M.S
local allowed = M.csv("name_allow")
local reserved = M.csv("reserved", "admin,administrator,moderator,moderateur,manager,staff")

local function skeleton(name)
	return (M.normalize(name, true):gsub("[ _%-]", ""):gsub("[269]+$", ""))
end

function M.name_issue(name)
	if allowed[name] then return end
	local hit = M.filter(name, "name")
	if hit and not hit.ambiguous then return hit.rule end
	local id = skeleton(name)
	for role in pairs(reserved) do
		if id == skeleton(role) or skeleton(name:gsub("%d+$", "")) == skeleton(role) then
			return "staff/" .. role
		end
	end
end

function M.names_prejoin(name)
	local rule = M.name_issue(name)
	if rule then
		return S("Pseudo interdit ou réservé (@1). Changez de pseudo ou contactez le staff.", rule)
	end
end

if M.enabled("names", false) then core.register_on_prejoinplayer(M.names_prejoin) end

core.register_chatcommand("ffa_names", {
	params = "check <pseudo> | audit [page]",
	privs = {ffa_manager=true},
	description = S("Vérifier les pseudos avant activation"),
	func = function(_, param)
		local name = param:match("^check ([%w_-]+)$")
		if name then return true, M.names_prejoin(name) or S("Pseudo accepté.") end
		local page = param:match("^audit%s*(%d*)$")
		if not page then return false, S("Utiliser check ou audit.") end
		local auth = core.get_auth_handler()
		if not auth.iterate then return false, S("Liste des comptes indisponible.") end
		local matches = {}
		for account in auth.iterate() do
			local rule = M.name_issue(account)
			if rule and M.visible(account) then matches[#matches + 1] = account .. " — " .. rule end
		end
		table.sort(matches)
		local start = (math.max(1, tonumber(page) or 1) - 1) * 10 + 1
		if start > #matches then return true, S("Aucun résultat sur cette page.") end
		return true, table.concat(matches, "\n", start, math.min(start + 9, #matches))
	end,
})
