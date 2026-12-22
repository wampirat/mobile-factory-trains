# Links this mod into .factorio-dev\mods, so F5 in VS Code starts Factorio with this mod only.
# Your mods in %APPDATA%\Factorio\mods stay as they are. Edit mod-list.json there to add Space Age.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$mods = Join-Path $root '.factorio-dev\mods'
New-Item -ItemType Directory -Force $mods | Out-Null
$mod = Get-ChildItem $root -Directory -Filter 'mobile-factory-trains_*' | Select-Object -First 1
Get-ChildItem $mods -Directory -Filter 'mobile-factory-trains_*' | Where-Object Name -ne $mod.Name | ForEach-Object { $_.Delete() }
if (-not (Test-Path "$mods\$($mod.Name)")) { New-Item -ItemType Junction -Path "$mods\$($mod.Name)" -Target $mod.FullName | Out-Null }
if (-not (Test-Path "$mods\mod-list.json")) {
    $list = @(@{name = 'base'; enabled = $true }, @{name = 'mobile-factory-trains'; enabled = $true })
    foreach ($m in 'elevated-rails', 'quality', 'recycler', 'space-age') { $list += @{name = $m; enabled = $false } }
    [IO.File]::WriteAllText("$mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
}
Write-Output "Ready: $mods"
