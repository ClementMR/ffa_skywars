local M = ffa_moderation
for _, name in ipairs({"xxPorn00", "4dm1n", "Admin_42", "M0derator", "STAFF"}) do
	assert(M.names_prejoin(name), name)
end
assert(not M.names_prejoin("Administer"))
assert(not M.names_prejoin("Scunthorpe"))
assert(not M.names_prejoin("Bob"))
