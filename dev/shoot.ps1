<#
Takes screenshots of the wagons in the real game, in a small minimized window, without
touching your normal saves, mods or settings. Everything it writes goes to .factorio-test\.

  .\dev\shoot.ps1                               every wagon, level track, 8 directions
  .\dev\shoot.ps1 -Elevated                     every wagon, 3 bridges and 4 ramps
  .\dev\shoot.ps1 -Wagon lab-wagon -Zoom 2      one wagon, larger
  .\dev\shoot.ps1 -Mod <folder> -Extra <folder> another copy of the mod, plus overlay mods
  .\dev\shoot.ps1 -SpaceAge -Wagon foundry-wagon   with Space Age and its wagons
  .\dev\shoot.ps1 -Working -Wagon lab-wagon      its machine works (-Night: in the dark)
  .\dev\shoot.ps1 -Frozen -Wagon lab-wagon       frozen on Aquilo
  .\dev\shoot.ps1 -Scene <folder> -Ticks 800    own scene mod instead of the standard one
#>
param(
    [string[]]$Wagon = @(),
    [switch]$Elevated,
    [switch]$SpaceAge,
    [switch]$Working,
    [switch]$Night,
    [switch]$Frozen,
    [double]$Zoom = 1,
    [string]$Mod,
    [string[]]$Extra = @(),
    [string]$Scene = "$PSScriptRoot\mobile-factory-trains-shots",
    [int]$Ticks = 200,
    [string]$FactorioExe = $env:FACTORIO_EXE,
    [int]$TimeoutSec = 400
)
$ErrorActionPreference = 'Stop'
$Wagon = @($Wagon -split ',' | Where-Object { $_ }) # powershell -File passes a,b as one string
$Extra = @($Extra -split ',' | Where-Object { $_ })
$root = Split-Path $PSScriptRoot -Parent
if ($Frozen) { $SpaceAge = $true; $Ticks = [Math]::Max($Ticks, 450) }
if (-not $FactorioExe) { $FactorioExe = 'D:\SteamLibrary\steamapps\common\Factorio\bin\x64\factorio.exe' }
if (-not (Test-Path $FactorioExe)) { throw "Factorio not found: $FactorioExe. Set FACTORIO_EXE or pass -FactorioExe." }
$data = (Resolve-Path (Join-Path (Split-Path $FactorioExe) '..\..\data')).Path -replace '\\', '/'
$prefix = ''
if ($Mod) { $modDir = Get-Item $Mod; $prefix = "$($modDir.Parent.Name)-" } # own run folder, so copies can run side by side
else { $modDir = Get-Item "$root\mobile-factory-trains" }
# The other mods next to the tested copy, or the ones of this repo
function Find-Mod($name) { $near = "$($modDir.Parent.FullName)\$name"; if (Test-Path $near) { $near } else { "$root\$name" } }
$graphics = Find-Mod 'mobile-factory-trains-graphics'
$recycler = @('mobile-factory-trains-recycler', 'mobile-factory-trains-recycler-graphics' | ForEach-Object { Find-Mod $_ })

if ($SpaceAge) { $recycler += 'mobile-factory-trains-space-age', 'mobile-factory-trains-space-age-graphics', 'mobile-factory-trains-frost-graphics' | ForEach-Object { Find-Mod $_ } }

$d = Join-Path $root ".factorio-test\${prefix}shots-$(if ($Elevated) { 'elevated' } else { 'level' })$(if ($SpaceAge) { '-space-age' })"
New-Item -ItemType Directory -Force "$d\mods" | Out-Null
Get-ChildItem "$d\mods" -Directory | ForEach-Object { $_.Delete() } # links of the last run
if (Test-Path "$d\script-output") { Get-ChildItem "$d\script-output" -Recurse -Filter *.png | Remove-Item }

# The scene is copied, because its options are written into it
$sceneName = (Get-Content "$Scene\info.json" -Raw | ConvertFrom-Json).name
$copy = "$d\scene\$sceneName"
if (Test-Path $copy) { Remove-Item $copy -Recurse -Force }
New-Item -ItemType Directory -Force "$d\scene" | Out-Null
Copy-Item $Scene $copy -Recurse
Copy-Item "$PSScriptRoot\feed.lua" $copy
$names = ($Wagon | ForEach-Object { "[`"$_`"] = true" }) -join ', '
$zoomText = $Zoom.ToString([Globalization.CultureInfo]::InvariantCulture)
[IO.File]::WriteAllText("$copy\options.lua", "return {zoom = $zoomText, elevated = $("$Elevated".ToLower()), working = $("$Working".ToLower()), night = $("$Night".ToLower()), frozen = $("$Frozen".ToLower()), wagons = $(if ($names) { "{$names}" } else { 'nil' })}`n")

$enabled = @('base')
foreach ($src in @($modDir.FullName, $graphics) + $recycler + $Extra + $copy) {
    $src = (Resolve-Path $src).Path
    New-Item -ItemType Junction -Path "$d\mods\$(Split-Path $src -Leaf)" -Target $src | Out-Null
    $enabled += (Get-Content "$src\info.json" -Raw | ConvertFrom-Json).name
}
$list = @($enabled | ForEach-Object { @{name = $_; enabled = $true } }) + @{name = 'elevated-rails'; enabled = [bool]($Elevated -or $SpaceAge) }
$list += foreach ($m in 'quality', 'recycler', 'space-age') { @{name = $m; enabled = ($m -eq 'recycler' -or $SpaceAge) } }
[IO.File]::WriteAllText("$d\mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
[IO.File]::WriteAllText("$d\config.ini", "[path]`nread-data=$data`nwrite-data=$($d -replace '\\', '/')`n[graphics]`nfull-screen=false`n[other]`ncache-prototype-data=true`n")

$env:SteamAppId = '427520' # without it the game restarts itself through Steam and drops these arguments
$common = "--config `"$d\config.ini`" --mod-directory `"$d\mods`" --disable-audio"
$log = "$d\factorio-current.log"
$failed = $null
$shots = @()
foreach ($step in "--create `"$d\shots.zip`"", "--benchmark-graphics `"$d\shots.zip`" --benchmark-ticks $Ticks --window-size 800x600") {
    if (Test-Path $log) { Remove-Item $log }
    $p = Start-Process $FactorioExe -PassThru -WindowStyle Minimized -ArgumentList "$common $step" -RedirectStandardOutput "$d\out.log" -RedirectStandardError "$d\err.log"
    $null = $p.Handle # keeps ExitCode readable
    $end = (Get-Date).AddSeconds($TimeoutSec)
    $closed = $false
    while (-not $p.WaitForExit(1000)) {
        # The window can stay open after the last tick: close it once the scene has logged that it is done
        $done = (Test-Path $log) -and (Select-String -Path $log -Pattern 'SHOT DONE' -Quiet)
        if ($done -and -not $p.WaitForExit(15000)) { $p.Kill(); $p.WaitForExit(); $closed = $true }
        elseif (-not $done -and (Get-Date) -gt $end) { $p.Kill(); $p.WaitForExit(); $failed = 'timeout' }
    }
    if (-not $failed -and -not $closed -and $p.ExitCode -ne 0) { $failed = "exit code $($p.ExitCode)" }
    # The scene is built in the first step and photographed in the second, so both logs count
    if (Test-Path $log) { $shots += @(Get-Content $log | Select-String 'SHOT .*' | ForEach-Object { $_.Matches[0].Value }) }
    if ($failed) { break }
}

$lines = @(if (Test-Path $log) { Get-Content $log })
$shots
if (-not $failed -and -not ($shots -contains 'SHOT DONE')) { $failed = 'the scene did not log SHOT DONE' }
if (-not $failed -and @($shots | Where-Object { $_ -like 'SHOT FAIL*' }).Count) { $failed = 'SHOT FAIL lines above' }
$pictures = @(if (Test-Path "$d\script-output") { Get-ChildItem "$d\script-output" -Recurse -Filter *.png })
if (-not $failed -and -not $pictures.Count) { $failed = 'no pictures were written' }
$pictures | ForEach-Object FullName
if ($failed) { Write-Output "RESULT: FAILED ($failed) - last lines of ${log}:"; $lines | Select-Object -Last 25; exit 1 }
Write-Output "RESULT: OK, $($pictures.Count) pictures"
