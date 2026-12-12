local mod = core.get_current_modname()
local path = core.get_modpath(mod)
local storage = core.get_mod_storage()
moderation = {
	path = path,
	S = core.get_translator(mod),
	now = os.time,
}

local M = moderation
core.register_privilege("moderation_manager", {
	description = M.S("View moderation records and manage reports"),
	give_to_admin = true,
	give_to_singleplayer = true,
})

function M.keys()
	return storage:get_keys()
end

function M.read(key, fallback)
	local raw = storage:get_string(key)
	if raw == "" then return fallback end
	return core.deserialize(raw, true) or fallback
end

function M.write(key, value)
	storage:set_string(key, value ~= nil and core.serialize(value) or "")
end

function M.json(file)
	local f = io.open(file, "r")
	if not f then return end
	local data = f:read("*a")
	f:close()
	return core.parse_json(data)
end

function M.number(key, default, min, max)
	local n = tonumber(core.settings:get("moderation_" .. key))
	return n and n >= min and n <= max and n or default
end

function M.enabled(key, default)
	return core.settings:get_bool("moderation_" .. key, default)
end

function M.has(name, priv)
	return core.check_player_privs(name, {[priv] = true})
end

function M.csv(key, default)
	local result = {}
	for value in (core.settings:get("moderation_" .. key) or default or ""):gmatch("[^,%s]+") do
		result[value] = true
	end
	return result
end

dofile(path .. "/filter.lua")
dofile(path .. "/names.lua")
dofile(path .. "/ip.lua")
dofile(path .. "/sanctions.lua")
dofile(path .. "/chat.lua")
dofile(path .. "/clients.lua")
dofile(path .. "/blacklist.lua")
dofile(path .. "/vpn.lua")(core.request_http_api and core.request_http_api())
dofile(path .. "/movement.lua")
dofile(path .. "/flight.lua")
dofile(path .. "/noclip.lua")
dofile(path .. "/reports.lua")
dofile(path .. "/profiles.lua")
dofile(path .. "/forms.lua")
dofile(path .. "/dashboard.lua")
