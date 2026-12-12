local M = ffa_moderation
local expected = {
	["5.9.0-dev-196a7d3"]="Otter Client (v1.0.1)", ["5.9.0-dev-4b62aed"]="Otter Client (v1.0.0)",
	["5.6.0-350b6d175"]="Dragonfire (2022.05)", ["5.5.0-b7abc8df2"]="Dragonfire (2021.05)",
	["5.5.0-c47eae316"]="Dragonfire (2021.03)", ["5.4.0--dragonfire"]="waspsaliva",
	["5.9.0-cloakv4"]="Cloakv4 (5.9.0)",
}
assert(not M.load_blacklist({builds={bad=true}}) and not M.load_blacklist(nil))
for version, label in pairs(expected) do
	local action, match = M.classify(version)
	assert(action == "kick" and match == label, version)
end
assert(not M.classify("5.9.0") and not M.classify("") and not M.classify(nil))
assert(M.classify("5.9.0-dev-00d51fbd5") == "alert")
assert(M.classify("5.9.0-dev-b8d148af3") == "kick")
assert(M.classify("unofficial-dragonfire") == "alert")
assert(M.classify("x-196a7d3") == "alert")
assert(not M.classify("5.9.0-dev-196a7d3a"))
