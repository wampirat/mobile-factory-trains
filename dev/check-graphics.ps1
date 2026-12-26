# Checks that every PNG file in the descriptions of the graphics mod exists and has the size they say,
# and that no PNG file is left without a description. The headless smoke test does not load pictures.
param([string]$Graphics = "$(Split-Path $PSScriptRoot -Parent)\mobile-factory-trains-graphics")
$ErrorActionPreference = 'Stop'
$bad = @(); $count = 0

function Get-PngSize($path) {
    $stream = [IO.File]::OpenRead($path)
    try { $b = New-Object byte[] 24; $null = $stream.Read($b, 0, 24) } finally { $stream.Close() }
    if ($b[1] -ne 80 -or $b[2] -ne 78 -or $b[3] -ne 71) { return $null }
    , @((($b[16] * 16777216) + ($b[17] * 65536) + ($b[18] * 256) + $b[19]), (($b[20] * 16777216) + ($b[21] * 65536) + ($b[22] * 256) + $b[23]))
}

$pattern = '(?s)\bfiles? = (?<files>\{[^}]*\}|"[^"]*"), width = (?<w>\d+), height = (?<h>\d+)(?:, line_length = (?<cols>\d+), lines_per_file = (?<rows>\d+))?'
foreach ($folder in Get-ChildItem "$Graphics\graphics\entity" -Directory) {
    $used = @{}
    foreach ($lua in Get-ChildItem $folder.FullName -Filter *.lua) {
        $text = Get-Content $lua.FullName -Raw
        $found = [regex]::Matches($text, $pattern)
        if ($found.Count -ne [regex]::Matches($text, '\bfiles? = ').Count) { $bad += "$($folder.Name)\$($lua.Name): unknown format of a sheet" }
        foreach ($m in $found) {
            $w = [int]$m.Groups['w'].Value; $h = [int]$m.Groups['h'].Value
            foreach ($f in [regex]::Matches($m.Groups['files'].Value, '"([^"]+)"')) {
                $name = $f.Groups[1].Value; $used[$name] = $true; $count++
                $path = "$($folder.FullName)\$name"
                if (-not (Test-Path $path)) { $bad += "$($folder.Name)\${name}: missing"; continue }
                $size = Get-PngSize $path
                if (-not $size) { $bad += "$($folder.Name)\${name}: not a PNG file"; continue }
                $ok = ($size[0] % $w -eq 0) -and ($size[1] % $h -eq 0)
                if ($m.Groups['cols'].Success) { $ok = $ok -and $size[0] -eq $w * [int]$m.Groups['cols'].Value -and $size[1] -le $h * [int]$m.Groups['rows'].Value }
                if (-not $ok) { $bad += "$($folder.Name)\${name}: $($size[0])x$($size[1]) does not fit frames of ${w}x$h" }
            }
        }
    }
    foreach ($png in Get-ChildItem $folder.FullName -Filter *.png) { if (-not $used[$png.Name]) { $bad += "$($folder.Name)\$($png.Name): not in any description" } }
    # The frost mod has no icons at all
    if ((Test-Path "$Graphics\graphics\icons") -and -not (Test-Path "$Graphics\graphics\icons\$($folder.Name)-machine.png")) { $bad += "$($folder.Name): no icon" }
}
$bad
if ($bad.Count -or -not $count) { Write-Output "GRAPHICS: FAILED ($($bad.Count) problems, $count files checked)"; exit 1 }
Write-Output "GRAPHICS: OK, $count files"
exit 0
