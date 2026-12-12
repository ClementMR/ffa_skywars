// Node.js 18+, no network. Parse only the identifier before the first space.
import { readFileSync, readdirSync, writeFileSync } from "node:fs"
import { execFileSync } from "node:child_process"
import { join } from "node:path"

const [, , source, output = "mods/ffa_moderation/clients.json"] = process.argv
if (!source) throw Error("Usage: node utils/import_clients.mjs <beowulf> [output]")
const git = (...args) => execFileSync("git", ["-C", source, ...args], {encoding:"utf8"}).trim()
const revision = git("rev-parse", "HEAD")
const root = join(source, "hashes")
const files = readdirSync(root).sort()
if (!files.includes("custom.txt") || files.length < 2) throw Error("Missing hashes")
const ids = new Map(), hints = new Set()
let invalid = 0, collisions = 0
for (const file of files) {
    if (!/^[\w-]+\.txt$/.test(file)) throw Error("Unexpected file " + file)
    const lines = readFileSync(join(root, file), "utf8").replace(/\r?\n$/, "").split(/\r?\n/)
    for (const [i, line] of lines.entries()) {
        const custom = file === "custom.txt"
        const id = line.split(" ", 1)[0]
        if (custom ? !/^[a-z][a-z0-9_-]+$/.test(line) : !/^(?:[0-9a-f]{7}|[0-9a-f]{9})$/.test(id)) {
            console.error("Invalid entry", file, i+1)
            invalid++
            continue
        }
        if (custom) {
            if (hints.has(id)) console.error("Duplicate hint", id)
            hints.add(id)
            continue
        }
        const owners = ids.get(id) || new Set()
        if (owners.has(file)) console.error("Duplicate", file, id)
        owners.add(file)
        ids.set(id, owners)
    }
}
if (invalid || git("status", "--porcelain", "--", "hashes", "LICENSE"))
    throw Error("Invalid or modified source, output unchanged")
const builds = {}
for (const id of [...ids.keys()].sort()) {
    const labels = [...ids.get(id)].map(f => f.slice(0, -4))
    if (labels.length > 1) {
        console.error("Collision", id, labels.join(", "))
        collisions++
    }
    builds[id] = labels.join("|")
}
const exact = {
    "5.9.0-dev-196a7d3": "Otter Client (v1.0.1)",
    "5.9.0-dev-4b62aed": "Otter Client (v1.0.0)",
    "5.6.0-350b6d175": "Dragonfire (2022.05)",
    "5.5.0-b7abc8df2": "Dragonfire (2021.05)",
    "5.5.0-c47eae316": "Dragonfire (2021.03)",
    "5.4.0--dragonfire": "waspsaliva",
    "5.9.0-cloakv4": "Cloakv4 (5.9.0)"
}
const sourceInfo = {
    url: "https://github.com/mt-mods/beowulf", revision, files,
    license: readFileSync(join(source, "LICENSE"), "utf8").replaceAll("\r\n","\n")
}
// This client claims an official version. Never add that version to "exact".
const headless = {
    name: "luanti-bot",
    source: "https://github.com/elliott-wen/luanti-bot/blob/2da1797d4eedc5f0456181053ecf3e8f73f9fad6/luantibot/client.py",
    version: "5.16.1", protocol: 48, formspec: 8
}
const data = {source: sourceInfo, exact, headless, hints: [...hints].sort(), builds}
writeFileSync(output, JSON.stringify(data, null, 2) + "\n")
console.log({files:files.length, builds:ids.size, hints:hints.size, collisions, invalid})
