# Runs the UI test groups, each on its own copy of BFE in its own temporary folder. Groups run at the
# same time, except that the two that copy gigabytes wait for the rest and run one by one.
param([string]$Exe = "$PSScriptRoot\..\dist\BFE.exe", [string[]]$Groups)
$ErrorActionPreference = 'Stop'
$tests = (Resolve-Path "$PSScriptRoot\..\tests").Path; $exe = (Resolve-Path $Exe).Path
if (!$Groups) { $Groups = Get-ChildItem "$tests\ui_*.ps1" | ForEach-Object { $_.BaseName -replace '^ui_' } }
$Groups = @($Groups -split ',' | Where-Object { $_ })
foreach ($g in $Groups) { if (!(Test-Path "$tests\ui_$g.ps1")) { throw "There is no test group '$g'." } }
$logs = Join-Path $env:TEMP ('bfe-logs-' + [guid]::NewGuid().ToString('N').Substring(0, 8)); New-Item -ItemType Directory $logs | Out-Null
$bad = 0
function Invoke-Groups([string[]]$names) {
    $runs = foreach ($g in $names) {
        $start = if ($g -eq 'clip') { 'private.ps1' } else { 'ui.ps1' } # its own clipboard
        $p = Start-Process powershell.exe "-NoProfile -ExecutionPolicy Bypass -File `"$tests\$start`" -Exe `"$exe`" -Only $g" -PassThru -WindowStyle Hidden -RedirectStandardOutput "$logs\$g.txt" -RedirectStandardError "$logs\$g.err"
        $null = $p.Handle; [pscustomobject]@{ Name = $g; Process = $p }
    }
    foreach ($r in $runs) {
        if (!$r.Process.WaitForExit(600000)) { $r.Process.Kill(); $r.Process.WaitForExit(); 'TIMED OUT' }
        "== $($r.Name)"; Get-Content "$logs\$($r.Name).txt", "$logs\$($r.Name).err"
        if ($r.Process.ExitCode -ne 0) { $script:bad++ }
    }
}
$heavy = 'transfer', 'close'
Invoke-Groups ($Groups | Where-Object { $_ -notin $heavy })
foreach ($g in $Groups | Where-Object { $_ -in $heavy }) { Invoke-Groups $g }
Remove-Item -LiteralPath $logs -Recurse -Force
"groups failed: $bad"; exit $bad
