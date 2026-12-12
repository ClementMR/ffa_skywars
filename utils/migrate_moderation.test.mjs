import test from "node:test"
import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { existsSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { DatabaseSync } from "node:sqlite"

function fixture(t) {
    const dir = mkdtempSync(join(tmpdir(), "moderation-test-"))
    t.after(() => rmSync(dir, {recursive: true, force: true}))
    const path = name => join(dir, name)
    const write = (name, data) => writeFileSync(path(name), data)
    const read = name => readFileSync(path(name), "utf8")
    write("world.mt", "mod_storage_backend = sqlite3\n")
    function run(script, ok, ...args) {
        const result = spawnSync(process.execPath, [join(import.meta.dirname, script), dir, ...args], {encoding: "utf8"})
        assert.doesNotMatch(result.stdout + result.stderr, /private-value/)
        if (ok) assert.equal(result.status, 0, result.stderr)
        else assert.equal(result.status, 1)
    }
    const config = (ok, ...args) => run("migrate_moderation_config.mjs", ok, path("server.conf"), ...args)
    const storage = (ok, ...args) => run("migrate_moderation.mjs", ok, ...args)
    return {path, write, read, config, storage}
}

test("preview, apply twice and reverse without disclosing values or changing unrelated lines", t => {
    const {path, write, read, config} = fixture(t)
    const input = '\uFEFFffa_mod_chat = false\r\n  ffa_mod_vpn_key=private-value\r\n' +
        'secure.http_mods = other, ffa_moderation ,ffa_moderation_tools\r\n' +
        '# ffa_mod_chat = true\r\nffa_mod_custom = 1\r\nnotes = """\r\nffa_mod_chat = off\r\n"""'
    write("server.conf", input)
    write("ffa_words.json", "{}")
    config(true)
    assert.equal(read("server.conf"), input)
    assert.equal(read("ffa_words.json"), "{}")
    assert.ok(!existsSync(path("server.conf.before-moderation")))
    config(true, "--apply")
    config(true, "--apply")
    assert.equal(read("server.conf.before-moderation"), input)
    assert.equal(read("server.conf"), input.replace("ffa_mod_chat", "moderation_chat")
        .replace("ffa_mod_vpn_key", "moderation_vpn_key").replace("ffa_moderation ", "moderation "))
    assert.equal(read("moderation_words.json"), "{}")
    config(true, "--reverse", "--apply")
    assert.equal(read("server.conf"), input)
    assert.equal(read("ffa_words.json"), "{}")
})

test("conflicts and existing backups prevent changes", t => {
    const {write, read, config} = fixture(t)
    const input = "ffa_mod_ip_max = 4\n"
    write("ffa_words.json", "{}")
    for (const extra of ["moderation_ip_max = 5", "secure.http_mods = moderation,ffa_moderation"]) {
        write("server.conf", input + extra)
        config(false, "--apply")
        assert.equal(read("server.conf"), input + extra)
    }
    write("server.conf", input)
    write("server.conf.before-moderation", "keep")
    config(false, "--apply")
    assert.equal(read("server.conf.before-moderation"), "keep")
    write("moderation_words.json", "other")
    config(false)
    assert.equal(read("server.conf"), input)
    assert.equal(read("ffa_words.json"), "{}")
})

test("SQLite migration preserves binary values, refuses merges and supports rollback", t => {
    const {path, storage} = fixture(t)
    const db = new DatabaseSync(path("mod_storage.sqlite"))
    try {
        db.exec("CREATE TABLE entries(modname TEXT, key BLOB, value BLOB);" +
            "INSERT INTO entries VALUES ('ffa_moderation', x'01', x'00ff'), ('other', x'02', x'11')")
        const rows = () => db.prepare("SELECT modname, hex(value) AS v FROM entries ORDER BY key").all()
            .map(row => [row.modname, row.v])
        const initial = rows()
        storage(true)
        assert.deepEqual(rows(), initial)
        storage(true, "--apply")
        storage(true, "--apply")
        assert.deepEqual(rows(), [["moderation", "00FF"], ["other", "11"]])
        storage(true, "--apply", "--reverse")
        assert.deepEqual(rows(), initial)
        db.exec("INSERT INTO entries VALUES ('moderation', x'03', x'22')")
        const conflict = rows()
        storage(false, "--apply")
        assert.deepEqual(rows(), conflict)
    } finally {
        db.close()
    }
})
