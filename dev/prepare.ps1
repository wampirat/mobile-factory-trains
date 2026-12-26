# Links the mods of this repo into .factorio-dev\mods, so F5 in VS Code starts Factorio with them only.
# Your mods in %APPDATA%\Factorio\mods stay as they are. Edit mod-list.json there to add Space Age and its wagons.
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$mods = Join-Path $root '.factorio-dev\mods'
$names = 'mobile-factory-trains', 'mobile-factory-trains-graphics', 'mobile-factory-trains-recycler', 'mobile-factory-trains-recycler-graphics',
    'mobile-factory-trains-space-age', 'mobile-factory-trains-space-age-graphics', 'mobile-factory-trains-frost-graphics'
New-Item -ItemType Directory -Force $mods | Out-Null
Get-ChildItem $mods -Directory -Filter 'mobile-factory-trains*' | ForEach-Object { $_.Delete() } # links of the last run
foreach ($name in $names) { New-Item -ItemType Junction -Path "$mods\$name" -Target "$root\$name" | Out-Null }
if (Test-Path "$mods\mod-list.json") { $list = @((Get-Content "$mods\mod-list.json" -Raw | ConvertFrom-Json).mods) }
else {
    $list = @([pscustomobject]@{name = 'base'; enabled = $true })
    foreach ($m in 'elevated-rails', 'quality', 'recycler', 'space-age') { $list += [pscustomobject]@{name = $m; enabled = ($m -eq 'recycler') } }
}
foreach ($name in $names) { if ($list.name -notcontains $name) { $list += [pscustomobject]@{name = $name; enabled = ($name -notlike '*space-age*') } } }
[IO.File]::WriteAllText("$mods\mod-list.json", (@{mods = $list } | ConvertTo-Json -Depth 4))
Write-Output "Ready: $mods"
