import test from "node:test"
import assert from "node:assert/strict"
import { existsSync, readFileSync } from "node:fs"
import { resolve, dirname } from "node:path"

const root = resolve(import.meta.dirname, "..")
const read = file => readFileSync(resolve(root, file), "utf8")

for (const mod of ["moderation", "player_chat"]) {
    test(mod + " documents every default consistently", () => {
        const base = "mods/" + mod + "/"
        const example = new Map(read(base + "minetest.conf.example").split(/\r?\n/)
            .filter(line => line && !line.startsWith("#")).map(line => line.trim().split(/\s*=\s*/)))
        const rows = read(base + "README.md").split(/\r?\n/)
        for (const line of read(base + "settingtypes.txt").split(/\r?\n/)) {
            if (!line || line.startsWith("#")) continue
            const [, key, value = ""] = line.match(/^(\w+) \(.*\) \w+(?: (\S+))?/)
            assert.equal(example.get(key), value, key)
            const cells = rows.map(row => row.split("|").map(cell => cell.trim().replaceAll("`", "")))
                .filter(row => row[1] === key)
            assert.equal(cells.length, 1, key)
            assert.equal(cells[0][2], value || "vide", key)
            example.delete(key)
        }
        assert.equal(example.size, 0)
    })
}

test("local guide links and section anchors resolve", () => {
    for (const guide of ["README.md", "mods/moderation/README.md", "mods/player_chat/README.md",
        "utils/migrate_moderation.md"]) {
        for (const [, url] of read(guide).matchAll(/\]\(([^)]+)\)/g)) {
            if (/^https?:/.test(url)) continue
            const [file, anchor] = url.split("#")
            const target = resolve(root, file ? dirname(guide) : "", file || guide)
            assert.ok(existsSync(target), guide + " -> " + url)
            if (anchor) {
                const headings = Array.from(read(target).matchAll(/^#+ (.+)$/gm),
                    match => match[1].toLowerCase().replaceAll(" ", "-"))
                assert.equal(headings.filter(h => h === anchor).length, 1, url)
            }
        }
    }
})
