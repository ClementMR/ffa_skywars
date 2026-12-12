local M = ffa_moderation
local S, F = M.S, core.formspec_escape
local tabs = {S("Joueurs"), S("Sanctions"), S("Clients"), S("Alertes"), S("Signalements")}
local style = "bgcolor[#10131CF4;true]style_type[button;bgcolor=#284B63;bgcolor_hovered=#3C6E71;border=true]"
	.. "style_type[button_exit;bgcolor=#A23B3B;border=true]style_type[field;bgcolor=#10131C]"
local controls = {
	{"warn", S("Avertir")}, {"mute", S("Silence")}, {"kick", S("Expulser")},
	{"ban", S("Bannir")}, {"revoke", S("Corriger")},
}
M.controls = controls

local function button(x, y, w, code, label, active)
	local color = active and ("style[" .. code .. ";bgcolor=#13776F]") or ""
	return color .. ("button[%.2f,%.2f;%.2f,0.64;%s;%s]"):format(x,y,w,code,F(label))
end

local function field(x, y, w, code, title, value)
	return ("field[%.2f,%.2f;%.2f,0.62;%s;%s;%s]field_close_on_enter[%s;false]"):format(
		x, y, w, code, F(title), F(value or ""), code)
end

local function confirmation(state)
	local action = state.pending
	local scope = action.kind == "close" and S("Signalement concernant @1", state.target)
		or S("Compte local uniquement • @1", state.target)
	local text = scope .. "\n" .. action.label
	if action.seconds then text = text .. " • " .. S("@1 secondes", action.seconds)
	else text = text .. " • " .. S("action ponctuelle") end
	if action.id then text = text .. " #" .. action.id end
	text = text .. "\n" .. S("Motif • @1", action.reason)
	return "formspec_version[6]size[9,5]" .. style
		.. "label[0.45,0.5;" .. F(S("Confirmer l’action")) .. "]"
		.. "box[0.35,1;8.3,2.55;#243147]textarea[0.55,1.15;7.9,2.2;;;" .. F(text) .. "]"
		.. button(.45,3.98,3.8,"cancel",S("Retour"))
		.. "style[confirm;bgcolor=#A23B3B]" .. button(4.65,3.98,3.9,"confirm",S("Confirmer"))
end

local function actions(spec, viewer, state)
	local reports = state.tab == 5
	if not reports and not M.has(viewer, "ffa_sanction") then
		spec[#spec+1] = "label[4.04,7.44;" .. F(S("Consultation seule")) .. "]"
		return
	end
	spec[#spec+1] = field(4.04,6.53,3.98,"reason",S("Motif"))
	spec[#spec+1] = field(8.14,6.53,1.24,"id",S("N°"))
	if reports then
		spec[#spec+1] = button(4.04,7.42,3.38,"claim",S("Prendre en charge"))
		spec[#spec+1] = button(7.53,7.42,3.38,"close",S("Clôturer"))
	else
		spec[#spec+1] = field(9.5,6.53,1.41,"minutes",S("Minutes"),"30")
		for i, entry in ipairs(controls) do
			spec[#spec+1] = button(4.04+(i-1)*1.39,7.42,1.32,entry[1],entry[2])
		end
	end
end

function M.dashboard_form(viewer, state, reveal)
	if state.pending then return confirmation(state) end
	local spec = {
		"formspec_version[6]size[11.3,8.5]padding[0.025,0.025]", style,
		"box[0.2,1.12;3.47,7.13;#18212C]box[3.83,1.12;7.27,7.13;#18212C]",
		"button_exit[10.46,0.27;0.64,0.64;exit;×]",
		field(.36,1.49,2.27,"search",S("Pseudo"),state.filter),
		button(2.73,1.48,.78,"find",S("OK")),
	}
	for i, title in ipairs(tabs) do
		spec[#spec+1] = button(.2+(i-1)*2.05,.27,1.98,"tab"..i,title,i == state.tab)
	end
	local list = M.roster(state.filter, state.tab)
	local pages = math.max(1, math.ceil(#list/7))
	state.page = math.max(1, math.min(state.page, pages))
	state.rows = {}
	for i=1,7 do
		local name = list[(state.page-1)*7+i]
		if not name then break end
		state.rows[i] = name
		local short = #name > 14 and name:sub(1,13) .. "…" or name
		local label = (M.online[name] and "●  " or "○  ") .. short
		spec[#spec+1] = button(.36,2.28+(i-1)*.71,3.15,"row"..i,label,name == state.target)
		spec[#spec+1] = "tooltip[row" .. i .. ";" .. F(name) .. "]"
	end
	if #list == 0 then spec[#spec+1] = "label[0.54,2.7;" .. F(S("Aucun résultat")) .. "]" end
	spec[#spec+1] = button(.36,7.42,.71,"prev","‹") .. button(2.8,7.42,.71,"next","›")
	spec[#spec+1] = "label[1.39,7.74;" .. F(S("@1 / @2", state.page, pages)) .. "]"
	if not state.target then
		spec[#spec+1] = "label[4.04,1.8;" .. F(S("Sélectionnez un compte à gauche.")) .. "]"
	else
		local status = M.online[state.target] and S("en ligne") or S("hors ligne")
		spec[#spec+1] = "label[4.04,1.64;" .. F(state.target .. " • " .. status) .. "]"
		if M.has(viewer, "ffa_ip") and M.online[state.target] then
			spec[#spec+1] = button(9.63,1.32,1.28,"reveal",reveal and S("Masquer") or S("IP"))
		end
		local detail = M.profile(viewer, state, reveal)
		spec[#spec+1] = "box[4.04,2.08;6.87,3.87;#243147]textarea[4.16,2.2;6.63,3.6;;;" .. F(detail) .. "]"
		actions(spec, viewer, state)
	end
	return table.concat(spec)
end
