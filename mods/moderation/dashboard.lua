local M = moderation
local S = M.S
local views, sequence = {}, 0
local ttl = M.number("form_ttl", 120, 15, 600)

local function known(name)
	return name and M.visible(name) and (M.clients[name] or core.player_exists(name))
end

local function show(viewer, state, reveal)
	if not M.has(viewer, "moderation_manager") then return end
	if state.target and not known(state.target) then state.target = nil end
	sequence = sequence + 1
	state.key = "moderation:desk_" .. sequence
	state.expires = M.now() + ttl
	state.session = state.target and M.online[state.target]
	state.revealed = reveal
	views[viewer] = state
	core.show_formspec(viewer, state.key, M.dashboard_form(viewer, state, reveal))
end

local function valid_target(state)
	local name = state.target
	return known(name) and core.player_exists(name) and state.session == M.online[name]
		and (state.session ~= nil) == (core.get_player_by_name(name) ~= nil)
end

local function validate(viewer, state, action)
	if not valid_target(state) then return false end
	local kind, target = action.kind, state.target
	if kind == "claim" or kind == "close" then
		local item = M.reports[action.id]
		return state.tab == 5 and item and item.target == target and not item.closed and M.visible(item.author)
			and ((kind == "claim" and not item.owner) or (kind == "close" and M.reason(action.reason)
			and (item.owner == viewer or M.has(viewer, "moderation_config"))))
	end
	if state.tab == 5 or not M.has(viewer, "moderation_sanction") or not M.reason(action.reason) then return false end
	if kind == "revoke" then
		local item = M.history(target)[action.id]
		return item and not item.revoked
	end
	if kind == "mute" or kind == "ban" then
		local n = action.seconds
		return n and n >= 60 and n <= 31536000 and n % 60 == 0
	end
	return (kind == "warn" or kind == "kick") and state.session ~= nil
end

local function apply(viewer, state, action)
	local target = state.target
	if action.kind == "claim" or action.kind == "close" then
		return M.handle_report(viewer, action.id, action.kind, action.reason)
	elseif action.kind == "revoke" then
		return M.revoke(target, action.id, viewer, action.reason)
	end
	return M.sanction(target, action.kind, viewer, action.reason, "staff", action.seconds)
end

local function read_action(fields)
	local kind, label
	for _, entry in ipairs(M.controls) do
		if fields[entry[1]] then kind, label = entry[1], entry[2] break end
	end
	if fields.claim then kind, label = "claim", S("Claim report") end
	if fields.close then kind, label = "close", S("Close report") end
	if not kind then return end
	local minutes = (fields.minutes or ""):match("^%d+$")
	local timed = kind == "ban" or kind == "mute"
	local numbered = kind == "claim" or kind == "close" or kind == "revoke"
	return {
		kind=kind, label=label, reason=fields.reason,
		id=numbered and tonumber((fields.id or ""):match("^%d+$") or "") or nil,
		seconds=timed and minutes and tonumber(minutes)*60 or nil,
	}
end

function M.confirm_revoke(viewer, target, id, reason)
	local state = {target=target, tab=2, page=1, filter="", session=M.online[target]}
	local action = {kind="revoke", label=S("Correct"), reason=reason, id=id}
	if not M.has(viewer, "moderation_manager") or not validate(viewer, state, action) then return false end
	state.pending = action
	show(viewer, state)
	return true
end

local function invalid(viewer)
	core.chat_send_player(viewer, S("Action denied. Check the target, privileges, reason, number and duration."))
end

function M.receive_dashboard(player, formname, fields)
	if not formname:match("^moderation:desk_") then return false end
	local viewer = player:get_player_name()
	local state = views[viewer]
	if not state or state.key ~= formname then return true end
	-- Each rendered form is single use, including a rejected confirmation.
	views[viewer] = nil
	if fields.quit or not M.has(viewer, "moderation_manager") then return true end
	if state.expires <= M.now() then
		core.chat_send_player(viewer, S("Form expired. Run /mod again."))
		return true
	end
	if state.pending then
		local action = state.pending
		state.pending = nil
		if fields.confirm then
			if not validate(viewer, state, action) or not apply(viewer, state, action) then
				invalid(viewer)
			else
				core.chat_send_player(viewer, S("Action recorded for @1.", state.target))
			end
		end
		show(viewer, state)
		return true
	end
	local action = read_action(fields)
	local reveal = false
	if action then
		if not validate(viewer, state, action) then
			invalid(viewer)
		elseif action.kind == "claim" then
			apply(viewer, state, action)
		else
			state.pending = action
		end
	elseif fields.reveal then
		reveal = not state.revealed and valid_target(state) and M.has(viewer, "moderation_ip")
	elseif fields.find or fields.key_enter_field == "search" then
		local filter = fields.search or ""
		if #filter <= 32 and not filter:find("%c") then state.filter, state.page = filter:lower(), 1 end
	elseif fields.prev then
		state.page = state.page-1
	elseif fields.next then
		state.page = state.page+1
	else
		for i=1,5 do if fields["tab"..i] then state.tab = i end end
		for i, target in ipairs(state.rows) do
			if fields["row"..i] and known(target) then state.target = target break end
		end
	end
	show(viewer, state, reveal)
	return true
end

core.register_on_player_receive_fields(M.receive_dashboard)
core.register_on_leaveplayer(function(p) views[p:get_player_name()] = nil end)
core.register_chatcommand("mod", {
	privs={moderation_manager=true}, params="[player]", description=S("Open the moderation dashboard"),
	func=function(viewer, param)
		if param ~= "" and (not param:match("^[%w_-]+$") or not known(param)) then
			return false, S("Account unavailable.")
		end
		show(viewer, {tab=1, page=1, filter="", target=param ~= "" and param or nil})
		return true
	end,
})
