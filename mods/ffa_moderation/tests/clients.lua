local M = ffa_moderation
local version = "5.8.1"
local info = {version_string=version, protocol_version=42}
if M.read("test_restart") then assert(M.client_counts()[version] == 5) end
for i = 1,5 do
	local n = "Client" .. i
	for _ = 1,2 do
		M.observe_client(n, info, true)
		for _ = 1,10 do M.observe_client(n, info) end
	end
	M.online[n] = nil
end
assert(M.client_counts()[version] == 5)
M.observe_client("Client1", {version_string="5.10.0[1]", protocol_version=44}, true)
assert(M.client_counts()[version] == 5 and M.client_counts()["5.10.0[1]"] == 1)
assert(M.clients.Client1.versions[version] == 42)
assert(M.observe_client("Missing", {}).version == "")
local command = core.registered_chatcommands.ffa_clients.func
local _, result = command("Test", "contains [")
assert(result:find("Client1", 1, true))
local _, online = command("Test", "online")
assert(not online:find("Client2", 1, true))
M.online.Client1, M.online.Missing = nil, nil
