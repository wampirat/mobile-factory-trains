<#
Loads the mod in the installed Factorio and runs the tests, without touching
your normal saves, mods or settings. Everything it writes goes to .factorio-test\.
There are three: smoke (one train with every wagon), cases (single rules, each on its own track)
and planets (the wagons of the Space Age add-on, only on Space Age).

  .\dev\test.ps1                  all tests on the base game, with only the recycler mods, and on Space Age, in parallel
  .\dev\test.ps1 -Variant base    base game only
  .\dev\test.ps1 -Test cases      one of the tests
  .\dev\test.ps1 -Mod <folder>    another copy of the mod, for example from a worktree
#>
param(
    [ValidateSet('all', 'base', 'recycler', 'space-age')][string]$Variant = 'all',
    [ValidateSet('all', 'smoke', 'cases', 'planets')][string]$Test = 'all',
    [string]$Mod,
    [string]$FactorioExe = $env:FACTORIO_EXE,
    [int]$TimeoutSec = 300
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (-not $FactorioExe) { $FactorioExe = 'D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe' }
if (-not (Test-Path $FactorioExe)) { throw "Factorio not found: $FactorioExe. Set FACTORIO_EXE or pass -FactorioExe." }
$data = (Resolve-Path (Join-Path (Split-Path $FactorioExe) '..\..\data')).Path -replace '\\', '/'
$prefix = ''
if ($Mod) { $modDir = Get-Item $Mod; $prefix = "$($modDir.Parent.Name)-" } # own run folder, so copies can be tested side by side
else { $modDir = Get-Item "$root\mobile-factory-trains" }
# The other mods next to the tested copy, or the ones of this repo
function Find-Mod($name) { $near = "$($modDir.Parent.FullName)\$name"; if (Test-Path $near) { $near } else { "$root\$name" } }
$graphics = Find-Mod 'mobile-factory-trains-graphics'
$recycler = @('mobile-factory-trains-recycler', 'mobile-factory-trains-recycler-graphics' | ForEach-Object { Find-Mod $_ })
$spaceAge = @('mobile-factory-trains-space-age', 'mobile-factory-trains-space-age-graphics' | ForEach-Object { Find-Mod $_ })
foreach ($folder in $graphics, $recycler[1], $spaceAge[1], (Find-Mod 'mobile-factory-trains-frost-graphics')) {
    & "$PSScriptRoot\check-graphics.ps1" -Graphics $folder
    if ($LASTEXITCODE) { Write-Output 'RESULT: FAILED (graphics files)'; exit 1 }
}
$frost = Find-Mod 'mobile-factory-trains-frost-graphics'
$variants = if ($Variant -eq 'all') { 'base', 'recycler', 'space-age' } else { , $Variant }
$ticks = @{ smoke = 2310; cases = 4410; planets = 3020 }
$tests = if ($Test -eq 'all') { 'smoke', 'cases', 'planets' } else { , $Test }

function Start-Factorio($run, $arguments, $log) {
    $p = Start-Process $FactorioExe -PassThru -WindowStyle Hidden -RedirectStandardOutput "$($run.Dir)\$log" -RedirectStandardError "$($run.Dir)\$log.err" `
        -ArgumentList "--config `"$($run.Dir)\config.ini`" --mod-directory `"$($run.Dir)\mods`" $arguments"
    $null = $p.Handle # keeps ExitCode readable
    $run.Process = $p; $run.Log = "$($run.Dir)\$log"
}
function Wait-Factorio($runs) {
    foreach ($r in $runs) {
        if (-not $r.Process.WaitForExit($TimeoutSec * 1000)) { $r.Process.Kill(); $r.Failed = 'timeout' }
        elseif ($r.Process.ExitCode -ne 0) { $r.Failed = "exit code $($r.Process.ExitCode)" }
    }
}

$runs = foreach ($v in $variants) { foreach ($t in $tests) {
    if ($t -eq 'planets' -and $v -ne 'space-age') { continue }
    $dir = Join-Path $root ".factorio-test\$prefix$v-$t"
    New-Item -ItemType Directory -Force "$dir\mods" | Out-Null
    Get-ChildItem "$dir\mods" -Directory | ForEach-Object { $_.Delete() } # links of the last run
    $own = @($modDir.FullName, $graphics, "$PSScriptRoot\mobile-factory-trains-$t") + @(if ($v -ne 'base') { $recycler }) + @(if ($v -eq 'space-age') { $spaceAge + $frost })
    foreach ($src in $own) {
        New-Item -ItemType Junction -Path "$dir\mods\$(Split-Path $src -Leaf)" -Target $src | Out-Null
    }
    $list = @(@('base') + @($own | Split-Path -Leaf) | ForEach-Object { @{name = $_; enabled = $true } })
    foreach ($m in 'elevated-rails', 'quality', 'recycler', 'space-age') { $list += @{name = $m; enabled = ($v -eq 'space-age' -or $v -eq $m) } }
    [IO.File]::WriteAllText("$dir\mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
    [IO.File]::WriteAllText("$dir\config.ini", "[path]`nread-data=$data`nwrite-data=$($dir -replace '\\', '/')`n[other]`ncache-prototype-data=true`n")
    @{ Name = "$t on $v"; Dir = $dir; Ticks = $ticks[$t]; Process = $null; Log = $null; Failed = $null }
} }
$runs = @($runs)

foreach ($r in $runs) { Start-Factorio $r "--create `"$($r.Dir)\test.zip`"" 'create.log' }
Wait-Factorio $runs
$ok = @($runs | Where-Object { -not $_.Failed })
foreach ($r in $ok) { Start-Factorio $r "--benchmark `"$($r.Dir)\test.zip`" --benchmark-ticks $($r.Ticks) --benchmark-runs 1" 'run.log' }
Wait-Factorio $ok

$bad = 0
foreach ($r in $runs) {
    Write-Output "== $($r.Name)"
    $lines = @(Get-Content $r.Log)
    $smoke = @($lines | Select-String 'SMOKE (PASS|FAIL|INFO|DONE).*' | ForEach-Object { $_.Matches[0].Value })
    $smoke
    if ($r.Failed -or -not ($smoke -contains 'SMOKE DONE')) {
        $bad++
        Write-Output "RUN FAILED: $($r.Failed) - last lines of $($r.Log):"
        $lines | Select-Object -Last 25
    }
    $bad += @($smoke | Where-Object { $_ -like 'SMOKE FAIL*' }).Count
}
if ($bad) { Write-Output "RESULT: FAILED ($bad)"; exit 1 }
Write-Output 'RESULT: OK'
