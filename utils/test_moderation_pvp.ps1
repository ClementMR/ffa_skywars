# Run from the game directory with a Windows RUN_IN_PLACE build.
param([string]$Root = "../..", [switch]$Preview)
$ErrorActionPreference = 'Stop'
$world = Join-Path ([IO.Path]::GetTempPath()) ("ffa-match-" + [guid]::NewGuid())
$runner = New-Item -ItemType Directory -Path "$world/worldmods/ffa_match"
Write-Output $world
Set-Content "$world/world.mt" "gameid = ffa_skywars`nbackend = sqlite3`nauth_backend = sqlite3`nplayer_backend = sqlite3`nmod_storage_backend = sqlite3"
Set-Content "$runner/mod.conf" "name = ffa_match`ndepends = skywars, moderation, player_chat, throwables, ffa_timers, sprint"
Copy-Item -LiteralPath 'utils/test_moderation_pvp.lua' -Destination "$runner/init.lua"
@'
bind_address = 127.0.0.1
server_announce = false
port = 39875
mg_name = singlenode
static_spawnpoint = (0,11,0)
enable_damage = true
enable_pvp = true
immunity_timer = 0
default_password = TestOnly
'@ | Set-Content "$world/server.conf"
if ($Preview) { Add-Content "$world/server.conf" "ffa_match_preview = true" }
$jobs = @()
try {
    $arguments = '--server --world "{0}" --config "{0}/server.conf" --logfile "{0}/server.log"' -f $world
    $server = Start-Process -FilePath "$Root/bin/luanti.exe" -WindowStyle Hidden -ArgumentList $arguments -PassThru
    $jobs += $server
    foreach ($name in 'Runner','Observer') {
        $client = New-Item -ItemType Directory -Path "$world/$name"
        New-Item -ItemType Directory -Path "$client/textures","$client/client" | Out-Null
        foreach ($part in 'bin','builtin','fonts','textures/base','client/shaders') {
            Copy-Item -LiteralPath "$Root/$part" -Destination "$client/$part" -Recurse -Force
        }
        @'
screen_w = 800
screen_h = 600
fullscreen = false
window_maximized = false
enable_split_login_register = false
pause_on_lost_focus = false
mute_sound = true
fps_max = 30
enable_client_modding = false
'@ | Set-Content "$client/minetest.conf"
        for ($i=0; $i -lt 80 -and !$server.HasExited; $i++) {
            if ((Test-Path "$world/server.log") -and (Select-String -Quiet -Path "$world/server.log" 'listening on')) { break }
            Start-Sleep -Milliseconds 250
        }
        if ($server.HasExited -or $i -eq 80) { throw 'Serveur indisponible' }
        $arguments = '--go --address 127.0.0.1 --port 39875 --name {0} --password TestOnly --logfile "{1}/client.log"' -f $name,$client
        $jobs += Start-Process -FilePath "$client/bin/luanti.exe" -WindowStyle Hidden -ArgumentList $arguments -PassThru
    }
    if (!$server.WaitForExit(110000)) { throw 'Délai dépassé' }
    if ($server.ExitCode -ne 0 -or !(Select-String -Quiet -Path "$world/server.log" 'PASS match')) {
        throw 'Test PvP incomplet'
    }
} finally {
    foreach ($proc in $jobs) {
        if (!$proc.HasExited) { $proc.Kill() }
    }
    Get-Content "$world/server.log" -Tail 25
    foreach ($name in 'Runner','Observer') {
        if (Test-Path "$world/$name/client.log") { Get-Content "$world/$name/client.log" -Tail 6 }
    }
}
