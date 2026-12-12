local M = moderation
local S = M.S
local char = "[%z\1-\127\194-\244][\128-\191]*"
local lower, upper = {}, {}
local function chars(text)
	local result = {}
	for c in text:gmatch(char) do result[#result + 1] = c end
	return result
end
local small = chars("abcdefghijklmnopqrstuvwxyzàáâäãåæçčèéêëìíîïłñòóôöõøœřšùúûüýÿžćęńśźżß"
	.. "абвгдеёжзийклмнопрстуфхцчшщъыьэюя")
local caps = chars("ABCDEFGHIJKLMNOPQRSTUVWXYZÀÁÂÄÃÅÆÇČÈÉÊËÌÍÎÏŁÑÒÓÔÖÕØŒŘŠÙÚÛÜÝŸŽĆĘŃŚŹŻẞ"
	.. "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ")
for i, c in ipairs(small) do
	lower[c], lower[caps[i]], upper[caps[i]] = c, c, true
end
local fold = {["æ"]="ae", ["œ"]="oe", ["ß"]="ss", ["ё"]="е"}
for plain, group in pairs({
	a="àáâäãå", c="çčć", e="èéêëę", i="ìíîï", l="ł", n="ñń", o="òóôöõø",
	r="ř", s="šś", u="ùúûü", y="ýÿ", z="žźż",
}) do
	for c in group:gmatch(char) do fold[c] = plain end
end

function M.lower(text)
	return (text:gsub(char, lower))
end

function M.shouting(text, min)
	local count = 0
	for c in core.strip_colors(text):gmatch(char) do
		if upper[c] then count = count + 1
		elseif lower[c] then return false end
	end
	return count >= min
end

local leet = {["0"]="o", ["1"]="i", ["3"]="e", ["4"]="a", ["5"]="s", ["7"]="t", ["8"]="b",
	["@"]="a", ["$"]="s"}
local invisible = {["​"]=true, ["‌"]=true, ["‍"]=true, ["﻿"]=true}
function M.normalize(text, substitute)
	local out, prev, count = {}, nil, 0
	for c in M.lower(core.strip_colors(text)):gmatch(char) do
		if not invisible[c] and not c:match("^\204[\128-\191]$") then
			local letter = fold[c] or (substitute and leet[c]) or c
			if not lower[c] and not letter:match("^%w+$") and (#c == 1 or c:match("^\226\128")) then
				letter = " "
			end
			count = prev == letter and count + 1 or 1
			prev = letter
			if count <= 2 or (not substitute and letter:match("%d")) then
				out[#out + 1] = letter
			end
		end
	end
	return (table.concat(out):gsub(" +", " "):gsub("^ ", ""):gsub(" $", ""))
end

local function compact(s)
	local prev
	return (s:gsub(char, function(c)
		if prev == c then return "" end
		prev = c
		return c
	end))
end

local dict = assert(M.json(M.path .. "/words.json"))
local local_rules = M.json(core.get_worldpath() .. "/moderation_words.json") or {}
local words, fuzzy, contains, ambiguous, allowed = {}, {}, {}, {}, {}
local longest = 0
local function index(list, target, lang)
	for _, raw in ipairs(list or {}) do
		local key = M.normalize(raw, true):gsub(" ", "")
		if key ~= "" then
			target[key] = lang or true
			if target == words then
				fuzzy[compact(key)] = key
				longest = math.max(longest, #key * 2)
			end
		end
	end
end
for lang, list in pairs(dict.words) do index(list, words, lang) end
index(local_rules.add, words, "local")
index(dict.name_contains, contains)
index(local_rules.name_contains, contains)
index(dict.ambiguous, ambiguous)
index(local_rules.allow, allowed)

-- Joining fragments only up to the longest rule keeps the work linear in message length.
function M.filter(text, scope)
	local tokens = {}
	for token in M.normalize(text, true):gmatch("%S+") do tokens[#tokens + 1] = token end
	local suspect
	for i, token in ipairs(tokens) do
		local joined = ""
		for j = i, #tokens do
			joined = joined .. tokens[j]
			if #joined > longest then break end
			local key = words[joined] and joined or fuzzy[compact(joined)]
			if key and not allowed[key] and not allowed[joined] then
				local doubt = ambiguous[key] or key ~= joined or (i ~= j and #key < 4)
				local hit = {rule=words[key] .. "/" .. key, ambiguous=not not doubt}
				if not doubt then return hit end
				suspect = hit
			end
		end
		if scope == "name" and not allowed[token] then
			for key in pairs(contains) do
				if not allowed[key] and compact(token):find(compact(key), 1, true) then
					return {rule="name/" .. key}
				end
			end
		end
	end
	return suspect
end

core.register_chatcommand("filter", {
	privs = {moderation_manager=true},
	params = "chat|name <text>",
	description = S("Test a rule without sanctions"),
	func = function(_, param)
		local scope, text = param:match("^(%a+)%s+(.+)$")
		if scope ~= "chat" and scope ~= "name" then return false, S("Use chat or name.") end
		local hit = M.filter(text, scope)
		if not hit then return true, S("No matching rule.") end
		return true, hit.ambiguous and S("Ambiguous @1", hit.rule) or S("Rule @1", hit.rule)
	end,
})
