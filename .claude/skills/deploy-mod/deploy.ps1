# Builds the mod zip and copies it into Factorio's mods folder.
param([string]$ModsDir = "$env:APPDATA\Factorio\mods")
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..\..").Path
if (Get-Process factorio -ErrorAction SilentlyContinue) { throw 'Factorio is running. Close the game first.' }
if (-not (Test-Path $ModsDir)) { throw "Mods folder not found: $ModsDir" }

$mod = @(Get-ChildItem $root -Directory -Filter 'mobile-factory-trains_*')
if ($mod.Count -ne 1) { throw "Expected one mobile-factory-trains_* folder, found $($mod.Count)." }
$info = Get-Content "$($mod[0].FullName)\info.json" -Raw | ConvertFrom-Json
$id = "$($info.name)_$($info.version)"
if ($mod[0].Name -ne $id) { throw "Folder $($mod[0].Name) does not match info.json ($id)." }

$cli = Get-ChildItem "$env:USERPROFILE\.vscode\extensions\justarandomgeek.factoriomod-debug-*\dist\fmtk-cli.js" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $cli) { throw 'Factorio Modding Tool Kit extension for VS Code not found.' }
$zip = "$root\$id.zip"
$started = Get-Date
Push-Location $mod[0].FullName
try { node $cli.FullName package --outdir .. | Select-Object -Last 1 } finally { Pop-Location }
if ($LASTEXITCODE -ne 0 -or (Get-Item $zip).LastWriteTime -lt $started.AddSeconds(-2)) { throw 'Packaging failed.' }

$target = Join-Path $ModsDir "$id.zip"
Copy-Item $zip $target -Force
if ((Get-FileHash $zip).Hash -ne (Get-FileHash $target).Hash) { throw "Copy does not match: $target" }
Write-Output "Copied: $target"

$list = "$ModsDir\mod-list.json"
if (Test-Path $list) {
    $entry = (Get-Content $list -Raw | ConvertFrom-Json).mods | Where-Object name -eq $info.name
    if ($entry -and -not $entry.enabled) { Write-Output 'NOTE: the mod is disabled in mod-list.json. Enable it in the Mods menu.' }
    if ($entry.version -and $entry.version -ne $info.version) { Write-Output "NOTE: mod-list.json pins version $($entry.version). Pick $($info.version) in the Mods menu." }
}
