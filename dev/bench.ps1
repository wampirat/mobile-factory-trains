<#
Measures how much time the script of the main mod takes per tick, with many trains and without a window, and compares versions.
Everything it writes goes to .factorio-test\. The numbers are only good while nothing else works hard on this PC.

  .\dev\bench.ps1                                   the files of this folder, 200 working trains
  .\dev\bench.ps1 -Version origin/main,.            a commit against the files of this folder (.)
  .\dev\bench.ps1 -Mode busy,idle,ride -Rounds 5    what the trains do, see dev\mobile-factory-trains-bench
  .\dev\bench.ps1 -View screen                      where the player looks: away from all trains, at a screen with some of them, or at all
#>
param(
    [string[]]$Version = @('.'),
    [string[]]$Mode = @('busy'),
    [ValidateSet('away', 'screen', 'all')][string]$View = 'away',
    [int]$Trains = 200,
    [int]$Rounds = 3,
    [int]$Ticks = 1200,
    [string]$FactorioExe = $env:FACTORIO_EXE,
    [int]$TimeoutSec = 300
)
$ErrorActionPreference = 'Stop'
$Version = @($Version -split ',' | Where-Object { $_ }) # powershell -File passes a,b as one string
$Mode = @($Mode -split ',' | Where-Object { $_ })
foreach ($m in $Mode) { if ($m -notin 'busy', 'idle', 'ride') { throw "Unknown mode: $m" } }
$root = Split-Path $PSScriptRoot -Parent
if (-not $FactorioExe) { $FactorioExe = 'D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe' }
if (-not (Test-Path $FactorioExe)) { throw "Factorio not found: $FactorioExe. Set FACTORIO_EXE or pass -FactorioExe." }
$data = (Resolve-Path (Join-Path (Split-Path $FactorioExe) '..\..\data')).Path -replace '\\', '/'
$warm = @{busy = 300; idle = 900; ride = 300 } # an idle train is looked at less only after 600 ticks
$utf8 = [Text.UTF8Encoding]::new($false)

# Other games and renders would spoil the numbers
function Get-Busy { @(Get-Process | Where-Object { $_.Name -in 'factorio', 'render', 'blender' }) }
if ($busy = Get-Busy) { throw "Running: $(($busy.Name | Sort-Object -Unique) -join ', '). Measure when nothing else works on this PC." }

function Invoke-Factorio($run, $arguments) {
    $p = Start-Process $FactorioExe -PassThru -WindowStyle Hidden -RedirectStandardOutput "$($run.Dir)\out.log" -RedirectStandardError "$($run.Dir)\err.log" `
        -ArgumentList "--config `"$($run.Dir)\config.ini`" --mod-directory `"$($run.Dir)\mods`" --disable-audio $arguments"
    $null = $p.Handle # keeps ExitCode readable
    if (-not $p.WaitForExit($TimeoutSec * 1000)) { $p.Kill(); $p.WaitForExit(); $why = 'timeout' } elseif ($p.ExitCode) { $why = "exit code $($p.ExitCode)" }
    $lines = @(Get-Content "$($run.Dir)\out.log")
    if ($lines -match 'BENCH FAIL') { $why = 'BENCH FAIL' }
    if ($why) { # Write-Host, because the caller keeps the output of this function
        $lines + @(Get-Content "$($run.Dir)\err.log") | Select-Object -Last 15 | Write-Host
        Write-Host "RESULT: FAILED ($($run.Name): $why)"
        exit 1
    }
    $lines
}

$number = 0
$runs = @(foreach ($v in $Version) {
    $number++
    $base = "$root\.factorio-test\bench\$number"
    $mods = "$base\mods"
    if (Test-Path $mods) { Get-ChildItem $mods -Directory | Where-Object { $_.Attributes -band [IO.FileAttributes]::ReparsePoint } | ForEach-Object { $_.Delete() } } # links of the last run
    if (Test-Path $base) { Remove-Item $base -Recurse -Force }
    New-Item -ItemType Directory -Force $mods | Out-Null
    if ($v -eq '.') { Copy-Item "$root\mobile-factory-trains" $mods -Recurse }
    else {
        git -C $root archive --format=zip -o "$base\mod.zip" $v mobile-factory-trains
        if ($LASTEXITCODE) { throw "No such version: $v" }
        Expand-Archive "$base\mod.zip" $mods
    }
    # The timer goes into the copy
    Copy-Item "$PSScriptRoot\mobile-factory-trains-bench\timer.lua" "$mods\mobile-factory-trains\bench-timer.lua"
    [IO.File]::WriteAllText("$mods\mobile-factory-trains\bench-view.lua", "return `"$View`"`n")
    $control = "$mods\mobile-factory-trains\control.lua"
    [IO.File]::WriteAllText($control, "require(`"bench-timer`")`n" + [IO.File]::ReadAllText($control), $utf8)
    New-Item -ItemType Junction -Path "$mods\mobile-factory-trains-graphics" -Target "$root\mobile-factory-trains-graphics" | Out-Null
    Copy-Item "$PSScriptRoot\mobile-factory-trains-bench" $mods -Recurse
    $list = @('base', 'mobile-factory-trains', 'mobile-factory-trains-graphics', 'mobile-factory-trains-bench' | ForEach-Object { @{name = $_; enabled = $true } })
    $list += foreach ($m in 'elevated-rails', 'quality', 'recycler', 'space-age') { @{name = $m; enabled = $false } }
    [IO.File]::WriteAllText("$mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
    [IO.File]::WriteAllText("$base\config.ini", "[path]`nread-data=$data`nwrite-data=$($base -replace '\\', '/')`n[other]`ncache-prototype-data=true`n")
    foreach ($m in $Mode) {
        [IO.File]::WriteAllText("$mods\mobile-factory-trains-bench\options.lua", "return {mode = `"$m`", trains = $Trains, warm = $($warm[$m]), ticks = $Ticks}`n")
        $run = @{ Name = "$m, $v"; Dir = $base; Save = "$base\$m.zip"; Mode = $m; Script = @(); Game = @(); Info = '' }
        $null = Invoke-Factorio $run "--create `"$($run.Save)`""
        $run
    }
})

# The versions in turns, so that a slow minute of the PC hits all of them
for ($round = 1; $round -le $Rounds; $round++) {
    foreach ($run in $runs) {
        if (Get-Busy) { Write-Output 'RESULT: FAILED (another game or render was started)'; exit 1 }
        [IO.File]::WriteAllText("$($run.Dir)\mods\mobile-factory-trains-bench\options.lua", "return {mode = `"$($run.Mode)`", trains = $Trains, warm = $($warm[$run.Mode]), ticks = $Ticks}`n")
        $lines = Invoke-Factorio $run "--benchmark `"$($run.Save)`" --benchmark-ticks $($warm[$run.Mode] + $Ticks + 5) --benchmark-runs 1"
        if (-not ($lines -match 'BENCH DONE')) { Write-Output "RESULT: FAILED ($($run.Name): no BENCH DONE)"; exit 1 }
        $culture = [Globalization.CultureInfo]::InvariantCulture
        foreach ($line in $lines) {
            if ($line -match 'BENCH TIME .*?([\d.]+)ms') { $run.Script += [double]::Parse($Matches[1], $culture) }
            if ($line -match 'avg: ([\d.]+) ms') { $run.Game += [double]::Parse($Matches[1], $culture) }
            if ($line -match 'BENCH INFO (.*)') { $run.Info = $Matches[1] }
        }
    }
}

function Get-Median($values) { $s = @($values | Sort-Object); $s[[math]::Floor(($s.Count - 1) / 2)] }
foreach ($run in $runs) {
    if ($run.Script.Count -ne $Rounds) { Write-Output "RESULT: FAILED ($($run.Name): no time in the log)"; exit 1 }
    Write-Output ('{0}: script {1:0.000} ms per tick ({2:0.000} to {3:0.000}), whole game with the scene {4:0.00} ms; {5}' -f "$($run.Name), view $View", (Get-Median $run.Script),
        ($run.Script | Measure-Object -Minimum).Minimum, ($run.Script | Measure-Object -Maximum).Maximum, (Get-Median $run.Game), $run.Info)
}
Write-Output 'RESULT: OK'
