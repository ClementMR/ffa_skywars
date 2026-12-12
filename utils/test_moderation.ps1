param([string]$Luanti = "../../bin/luanti.exe", [string]$Xban2, [switch]$Http)
$ErrorActionPreference = 'Stop'
$world = Join-Path ([IO.Path]::GetTempPath()) ("ffa-test-" + [guid]::NewGuid())
$runner = New-Item -ItemType Directory -Path "$world/worldmods/ffa_test"
if ($Xban2) { Copy-Item -LiteralPath $Xban2 -Destination "$world/worldmods/xban2" -Recurse }
Set-Content "$world/world.mt" "gameid = ffa_skywars`nbackend = sqlite3`nauth_backend = sqlite3`nplayer_backend = sqlite3`nmod_storage_backend = sqlite3"
Set-Content "$world/test.conf" "bind_address = 127.0.0.1`nserver_announce = false`nport = 39874`nmg_name = singlenode"
if ($Http) { Add-Content "$world/test.conf" "secure.http_mods = ffa_moderation`nffa_test_http = true" }
Set-Content "$runner/mod.conf" "name = ffa_test`ndepends = skywars, ffa_moderation"
@'
local dir = core.get_modpath("ffa_moderation") .. "/tests/"
core.register_on_mods_loaded(function()
	local files = core.get_dir_list(dir, false)
	table.sort(files)
	assert(#files > 0)
	for _, file in ipairs(files) do
		if file:match("%.lua$") then
			dofile(dir .. file)
			core.log("action", "PASS " .. file)
		end
	end
	core.after(0, function()
		core.log("action", "PASS ffa_moderation")
		core.request_shutdown("tests", false, 0)
	end)
end)
'@ | Set-Content "$runner/init.lua"
Write-Output $world
foreach ($run in 1,2) {
    $log = "$world/test$run.log"
    $arguments = '--server --world "{0}" --config "{0}/test.conf" --logfile "{1}"' -f $world,$log
    $process = Start-Process -FilePath $Luanti -WindowStyle Hidden -ArgumentList $arguments -PassThru -Wait
    Get-Content $log -Tail 26
    if ($process.ExitCode -ne 0 -or !(Select-String -Quiet -Path $log -Pattern "PASS ffa_moderation")) {
        throw "Échec des tests dans $world"
    }
}
if (!(Select-String -Quiet -Path $log -Pattern "PASS restart")) { throw "Redémarrage non vérifié" }
