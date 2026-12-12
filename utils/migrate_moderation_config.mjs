// Offline only. Never print configuration values or parse the private dictionary.
import { lstatSync, readFileSync, renameSync, writeFileSync } from "node:fs"
import { join } from "node:path"

const [, , world, file, ...options] = process.argv
if (!world || !file || file.startsWith("--") || options.some(arg => !["--apply", "--reverse"].includes(arg))) {
    throw Error("Usage: node utils/migrate_moderation_config.mjs <world> <minetest.conf> [--apply] [--reverse]")
}

function regular(path) {
    const stat = lstatSync(path, {throwIfNoEntry: false})
    if (stat && (!stat.isFile() || stat.nlink !== 1)) throw Error("Expected an unlinked regular file: " + path)
    return stat
}

if (!regular(join(world, "world.mt")) || !regular(file)) throw Error("Missing world.mt or server configuration.")
const reverse = options.includes("--reverse")
const old = {prefix: "ffa_mod_", mod: "ffa_moderation", words: "ffa_words.json"}
const current = {prefix: "moderation_", mod: "moderation", words: "moderation_words.json"}
const [from, to] = reverse ? [current, old] : [old, current]
const source = join(world, from.words)
const target = join(world, to.words)
const move = !!regular(source)
if (move && regular(target)) throw Error("Both dictionaries exist. Resolve the conflict first.")

const settings = readFileSync(new URL("../mods/moderation/settingtypes.txt", import.meta.url), "utf8")
const known = new Set(Array.from(settings.matchAll(/^moderation_(\w+) /gm), match => match[1]))
const original = readFileSync(file)
const input = original.toString("utf8")
if (!Buffer.from(input).equals(original) || input.includes("\0")) throw Error("Expected UTF-8 configuration.")
const seen = new Set()
let changes = 0
let multiline = false
const output = input.replace(/^[^\r\n]+/gm, line => {
    if (multiline) {
        if (line.trim() === '"""') multiline = false
        return line
    }
    const match = line.match(/^(\s*)([\w.]+)(\s*=\s*)(.*)$/)
    if (!match) return line
    const [, indent, key, equals, value] = match
    multiline = value.trim() === '"""'
    let next = key
    if (key.startsWith(from.prefix) && known.has(key.slice(from.prefix.length))) {
        next = to.prefix + key.slice(from.prefix.length)
        changes++
    } else if (key !== "secure.http_mods" && !(key.startsWith(to.prefix) && known.has(key.slice(to.prefix.length)))) {
        return line
    }
    if (seen.has(next)) throw Error("Duplicate or conflicting setting: " + next)
    seen.add(next)
    if (key !== "secure.http_mods") return indent + next + equals + value
    if (multiline) throw Error("Use a single line for secure.http_mods.")
    const mods = value.split(",").map(token => token.trim())
    if (!mods.includes(from.mod)) return line
    if (mods.includes(to.mod)) throw Error("Both HTTP names are enabled.")
    changes++
    return indent + key + equals + value.split(",").map(token =>
        token.trim() === from.mod ? token.replace(from.mod, to.mod) : token
    ).join(",")
})
if (multiline) throw Error("Unterminated multiline setting.")
console.log("Settings to change:", changes, "Dictionary to move:", move)
if (!options.includes("--apply")) {
    console.log("Dry run. No changes made.")
} else {
    const backup = file + (reverse ? ".before-reverse" : ".before-moderation")
    const temp = file + ".moderation.tmp"
    if (changes) {
        writeFileSync(backup, original, {flag: "wx", mode: 0o600})
        writeFileSync(temp, output, {flag: "wx", mode: 0o600})
        renameSync(temp, file)
    }
    try {
        if (move) renameSync(source, target)
    } catch (error) {
        if (changes) renameSync(backup, file)
        throw error
    }
    console.log(changes || move ? "Migration complete." : "Nothing to migrate.")
}
