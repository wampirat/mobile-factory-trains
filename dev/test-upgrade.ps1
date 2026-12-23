<#
Tests that a save from an older version of the mod goes on with the present one, on the base game.
The old version plays a train with every wagon and saves it, the present one loads that save and checks it.
Everything is written to .factorio-test\.

  git worktree add ..\old 73af8fd; .\dev\test-upgrade.ps1 -From ..\old\mobile-factory-trains
#>
param(
    [Parameter(Mandatory)][string]$From,
    [string]$Mod,
    [string]$FactorioExe = $env:FACTORIO_EXE,
    [int]$Port = 34990,
    [int]$TimeoutSec = 120
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not $FactorioExe) { $FactorioExe = 'D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe' }
if (-not (Test-Path $FactorioExe)) { throw "Factorio not found: $FactorioExe. Set FACTORIO_EXE or pass -FactorioExe." }
$data = (Resolve-Path (Join-Path (Split-Path $FactorioExe) '..\..\data')).Path -replace '\\', '/'
$old = Get-Item $From
$new = if ($Mod) { Get-Item $Mod } else { Get-Item "$root\mobile-factory-trains" }
$d = Join-Path $root ".factorio-test\upgrade-$($old.Parent.Name)"
New-Item -ItemType Directory -Force "$d\mods" | Out-Null
$autosave = "$d\saves\_autosave-upgrade.zip"
if (Test-Path $autosave) { Remove-Item $autosave }

function Use-Mod($modDir) {
    $graphics = "$($modDir.Parent.FullName)\mobile-factory-trains-graphics" # version 1.0.1 and older had none
    if (-not (Test-Path $graphics)) { $graphics = "$root\mobile-factory-trains-graphics" }
    Get-ChildItem "$d\mods" -Directory | ForEach-Object { $_.Delete() } # links of the last run
    foreach ($src in $modDir.FullName, $graphics, "$PSScriptRoot\mobile-factory-trains-upgrade") {
        New-Item -ItemType Junction -Path "$d\mods\$(Split-Path $src -Leaf)" -Target $src | Out-Null
    }
}
function Start-Factorio($arguments, $log) {
    $p = Start-Process $FactorioExe -PassThru -WindowStyle Hidden -RedirectStandardOutput "$d\$log" -RedirectStandardError "$d\$log.err" `
        -ArgumentList "--config `"$d\config.ini`" --mod-directory `"$d\mods`" $arguments"
    $null = $p.Handle # keeps ExitCode readable
    $p
}
function Stop-Test($why, $log) { Write-Output "RESULT: FAILED ($why) - last lines of ${log}:"; Get-Content "$d\$log" | Select-Object -Last 25; exit 1 }

$list = @('base', 'mobile-factory-trains', 'mobile-factory-trains-graphics', 'mobile-factory-trains-upgrade' | ForEach-Object { @{name = $_; enabled = $true } })
$list += @('elevated-rails', 'quality', 'recycler', 'space-age' | ForEach-Object { @{name = $_; enabled = $false } })
[IO.File]::WriteAllText("$d\mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
[IO.File]::WriteAllText("$d\config.ini", "[path]`nread-data=$data`nwrite-data=$($d -replace '\\', '/')`n[other]`ncache-prototype-data=true`n")
$server = Get-Content "$data/server-settings.example.json" -Raw | ConvertFrom-Json # the game wants every field
$server.visibility.public = $false; $server.visibility.lan = $false; $server.require_user_verification = $false
$server.autosave_interval = 0; $server.auto_pause = $false
[IO.File]::WriteAllText("$d\server.json", ($server | ConvertTo-Json -Depth 4))

Use-Mod $old
$p = Start-Factorio "--create `"$d\old.zip`"" 'create.log'
if (-not $p.WaitForExit($TimeoutSec * 1000)) { $p.Kill(); Stop-Test 'timeout' 'create.log' }
if ($p.ExitCode) { Stop-Test "exit code $($p.ExitCode)" 'create.log' }

# Only a server can save from a script. It listens on this computer only
$p = Start-Factorio "--start-server `"$d\old.zip`" --server-settings `"$d\server.json`" --bind 127.0.0.1 --port $Port" 'old.log'
$end = (Get-Date).AddSeconds($TimeoutSec)
while (-not (Test-Path $autosave) -and -not $p.HasExited -and (Get-Date) -lt $end) { Start-Sleep -Milliseconds 500 }
Start-Sleep 2 # the file is complete by then
if (-not $p.HasExited) { $p.Kill(); $p.WaitForExit() }
if (-not (Test-Path $autosave)) { Stop-Test 'the old version did not save' 'old.log' }

Use-Mod $new
$p = Start-Factorio "--benchmark `"$autosave`" --benchmark-ticks 720 --benchmark-runs 1" 'new.log'
if (-not $p.WaitForExit($TimeoutSec * 1000)) { $p.Kill(); Stop-Test 'timeout' 'new.log' }
$smoke = @(Get-Content "$d\new.log" | Select-String 'SMOKE (PASS|FAIL|INFO|DONE).*' | ForEach-Object { $_.Matches[0].Value })
$smoke
if ($p.ExitCode -or -not ($smoke -contains 'SMOKE DONE')) { Stop-Test "exit code $($p.ExitCode)" 'new.log' }
$bad = @($smoke | Where-Object { $_ -like 'SMOKE FAIL*' }).Count
if ($bad) { Write-Output "RESULT: FAILED ($bad)"; exit 1 }
Write-Output 'RESULT: OK'
