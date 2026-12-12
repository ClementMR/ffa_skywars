// Offline only. Move all ModStorage keys together, including the IP hash salt.
import { readFileSync, statSync } from "node:fs"
import { join } from "node:path"
import { DatabaseSync } from "node:sqlite"

const [, , world, ...options] = process.argv
if (!world || options.some(arg => !["--apply", "--reverse"].includes(arg))) {
    throw Error("Usage: node utils/migrate_moderation.mjs <world> [--apply] [--reverse]")
}
const config = readFileSync(join(world, "world.mt"), "utf8")
const backend = config.match(/^mod_storage_backend\s*=\s*(\S+)/m)?.[1]
if (backend && backend !== "sqlite3") throw Error("Only SQLite ModStorage is supported.")
const file = join(world, "mod_storage.sqlite")
if (!statSync(file).isFile()) throw Error("No SQLite database found.")
const apply = options.includes("--apply")
const names = ["ffa_moderation", "moderation"]
const [from, to] = options.includes("--reverse") ? names.reverse() : names
const db = new DatabaseSync(file, {readOnly: !apply})
try {
    db.exec(apply ? "BEGIN IMMEDIATE" : "BEGIN")
    const count = db.prepare("SELECT COUNT(*) AS n FROM entries WHERE modname = ?")
    const source = count.get(from).n
    const target = count.get(to).n
    console.log(from, source, "->", to, target)
    if (source && target) throw Error("Both namespaces contain data. No changes made.")
    if (apply && source) {
        const result = db.prepare("UPDATE entries SET modname = ? WHERE modname = ?").run(to, from)
        if (result.changes !== source || count.get(from).n || count.get(to).n !== source) {
            throw Error("Verification failed. Rolling back.")
        }
    }
    db.exec("COMMIT")
    console.log(!source ? "Nothing to migrate." : apply ? "Migration complete." : "Dry run. No changes made.")
} finally {
    // Closing SQLite also rolls back any uncommitted transaction after a failure.
    db.close()
}
