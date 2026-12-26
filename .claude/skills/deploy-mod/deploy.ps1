# Builds the zips of the mods and copies them into Factorio's mods folder.
# The graphics are packed and copied only when their files changed.
param([string]$ModsDir = "$env:APPDATA\Factorio\mods")
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..\..").Path
# A game with its own --mod-directory (tests, F5 in VS Code) does not use this folder
$games = Get-CimInstance Win32_Process -Filter "Name = 'factorio.exe'" | Where-Object { $_.CommandLine -notlike '*--mod-directory*' }
if ($games) { throw 'Factorio is running. Close the game first.' }
if (-not (Test-Path $ModsDir)) { throw "Mods folder not found: $ModsDir" }

$cli = Get-ChildItem "$env:USERPROFILE\.vscode\extensions\justarandomgeek.factoriomod-debug-*\dist\fmtk-cli.js" -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $cli) { throw 'Factorio Modding Tool Kit extension for VS Code not found.' }

$infos = @{}
$pairs = @('mobile-factory-trains-graphics', 'mobile-factory-trains'), @('mobile-factory-trains-recycler-graphics', 'mobile-factory-trains-recycler'),
    @('mobile-factory-trains-space-age-graphics', 'mobile-factory-trains-space-age')
$frost = 'mobile-factory-trains-frost-graphics' # for the main mod, which can do without, and the Space Age add-on, which needs it
foreach ($name in @($pairs | ForEach-Object { $_ }) + $frost) {
    $infos[$name] = Get-Content "$root\$name\info.json" -Raw | ConvertFrom-Json
    if ($infos[$name].name -ne $name) { throw "$name\info.json has the name $($infos[$name].name)." }
}

# Each mod must accept the version of its graphics, and each add-on that of the main mod
function Assert-Accepts($mod, $needed) {
    $rule = @($mod.dependencies | Where-Object { $_ -match "^$($needed.name) >= (\d+\.\d+\.\d+)$" })
    if ($rule.Count -ne 1) { throw "$($mod.name) needs exactly one dependency ""$($needed.name) >= x.y.z""." }
    $least = $rule[0] -replace '.*>= ', ''
    if ([version]$needed.version -lt [version]$least) { throw "$($mod.name) needs $($needed.name) $least or newer, this is $($needed.version)." }
}
foreach ($addon in 'mobile-factory-trains-recycler', 'mobile-factory-trains-space-age') { Assert-Accepts $infos[$addon] $infos['mobile-factory-trains'] }
Assert-Accepts $infos['mobile-factory-trains-space-age'] $infos[$frost]
Assert-Accepts $infos['mobile-factory-trains-space-age'] $infos['mobile-factory-trains-recycler']

# Published graphics must not change without a new version
foreach ($pair in $pairs) { Assert-Accepts $infos[$pair[1]] $infos[$pair[0]] }
foreach ($name in @($pairs | ForEach-Object { $_[0] }) + $frost) {
    $graphics = $infos[$name]
    $tag = "$($name -replace '^mobile-factory-trains-', '')-v$($graphics.version)"
    if (git -C $root tag --list $tag) {
        $changed = @(git -C $root diff --name-only $tag -- $graphics.name) + @(git -C $root ls-files --others --exclude-standard -- $graphics.name)
        if ($changed.Count) { throw "The graphics changed since the released $tag. Raise their version. First changed file: $($changed[0])" }
    }
}

# One hash of the names and contents of all files of a folder
function Get-ContentId($folder) {
    $lines = Get-ChildItem $folder -Recurse -File | Sort-Object FullName | ForEach-Object { $_.FullName.Substring($folder.Length) + ' ' + (Get-FileHash $_.FullName).Hash }
    $stream = [IO.MemoryStream]::new([Text.Encoding]::UTF8.GetBytes($lines -join "`n"))
    (Get-FileHash -InputStream $stream).Hash
}

function Install-Mod($info, [bool]$onlyChanged) {
    $folder = "$root\$($info.name)"
    $id = "$($info.name)_$($info.version)"
    $zip = "$root\$id.zip"
    $record = "$zip.content" # content of the folder when the zip was made, and the hash of the zip
    $content = if ($onlyChanged) { Get-ContentId $folder }
    if ($onlyChanged -and (Test-Path $zip) -and (Test-Path $record) -and (Get-Content $record -Raw) -eq "$content $((Get-FileHash $zip).Hash)") {
        Write-Output "Not changed, not packed again: $id.zip"
    } else {
        $started = Get-Date
        Push-Location $folder
        try { node $cli.FullName package --outdir .. | Select-Object -Last 1 } finally { Pop-Location }
        if ($LASTEXITCODE -ne 0 -or -not (Test-Path $zip) -or (Get-Item $zip).LastWriteTime -lt $started.AddSeconds(-2)) { throw "Packaging failed: $id" }
        if ($onlyChanged) { [IO.File]::WriteAllText($record, "$content $((Get-FileHash $zip).Hash)") }
    }

    $target = Join-Path $ModsDir "$id.zip"
    $hash = (Get-FileHash $zip).Hash
    if ((Test-Path $target) -and (Get-FileHash $target).Hash -eq $hash) { Write-Output "Already there: $target" }
    else {
        Copy-Item $zip $target -Force
        if ((Get-FileHash $target).Hash -ne $hash) { throw "Copy does not match: $target" }
        Write-Output "Copied: $target"
    }

    $list = "$ModsDir\mod-list.json"
    if (Test-Path $list) {
        $entry = (Get-Content $list -Raw | ConvertFrom-Json).mods | Where-Object name -eq $info.name
        if ($entry -and -not $entry.enabled) { Write-Output "NOTE: $($info.name) is disabled in mod-list.json. Enable it in the Mods menu." }
        if ($entry.version -and $entry.version -ne $info.version) { Write-Output "NOTE: mod-list.json pins version $($entry.version) of $($info.name). Pick $($info.version) in the Mods menu." }
    }
}

Install-Mod $infos[$frost] $true
foreach ($pair in $pairs) {
    Install-Mod $infos[$pair[0]] $true
    Install-Mod $infos[$pair[1]] $false
}
