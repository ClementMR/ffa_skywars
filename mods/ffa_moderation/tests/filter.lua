local M = ffa_moderation
for _, text in ipairs({"salut", "classique", "ordinateur", "Scunthorpe", "espagnol", "passage"}) do
	assert(not M.filter(text, "chat") and not M.filter(text, "name"), text)
end
for _, text in ipairs({"c0nn@rd", "f.u.c.k", "P O R N", "connnnard", "СУКА", "hijo de puta",
	"caralho", "stronzo", "Arschloch", core.colorize("red", "ENCULÉ"), "fuuuuuck", "klootzak"}) do
	assert(M.filter(text, "chat"), text)
end
assert(M.filter("xP0rnX", "name"))
assert(not M.filter("xP0rnX", "chat"))
assert(M.filter("con", "chat").ambiguous)
assert(M.shouting("Я ÉCOLE", 6) and not M.shouting("École", 5))
assert(M.normalize("été 😊") == "ete 😊")
