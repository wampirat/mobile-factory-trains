# Full-quality render of both smelting wagons into final/. Waits until no other wagon render runs on this PC.
$ErrorActionPreference = 'Stop'
Set-Location $PSScriptRoot
Copy-Item render.exe heat-render.exe -Force  # own name, and safe from a rebuild meanwhile
$quiet = 0
while ($quiet -lt 3) {
    if (Get-Process | Where-Object { $_.Name -match '^(r\d+|render\d*|.*-render|render-.*)$' }) { $quiet = 0 } else { $quiet++ }
    Start-Sleep 20
}
"started $(Get-Date -Format HH:mm:ss)"
foreach ($n in 'furnace', 'burner') {
    $jobs = @("$n-wagon ../final/icon-$n 3 6 40 icon", "$n-wagon ../final/$n 3 6 all body", "$n-wagon ../final/$n 3 6 all fire", "$n-wagon ../final/$n 3 6 all ore", "$n-wagon ../final/$n 3 6 all pour", "$n-wagon ../final/$n/slope 3 6 all slope")
    if ($n -eq 'furnace') { $jobs += "$n-wagon ../final/$n 3 6 all motion" }
    foreach ($a in $jobs) {
        $p = Start-Process .\heat-render.exe -ArgumentList $a -PassThru -NoNewWindow; $null = $p.Handle; $p.PriorityClass = 'BelowNormal'; $p.WaitForExit()
        if ($p.ExitCode) { "FAILED $a"; exit 1 }
    }
    "$n done $(Get-Date -Format HH:mm:ss)"
}
