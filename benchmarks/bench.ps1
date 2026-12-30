# Times BFE and Windows Explorer opening the same folders, from process start until the status bar
# shows the full item count. Runs alternate, after one unrecorded warm-up of each.
# Opens and closes Explorer windows of its own; leaves other windows alone.
param([Parameter(Mandatory)][string]$Exe, [int[]]$Sizes = @(10000, 100000), [int]$Runs = 5, [int]$LimitMs = 60000)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
$root = Join-Path $env:TEMP ('bfe-bench-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory "$root\app" | Out-Null; Copy-Item $Exe "$root\app\BFE.exe"; Set-Content "$root\app\portable" ''
$auto = [Windows.Automation.AutomationElement]; $kids = [Windows.Automation.TreeScope]::Children; $all = [Windows.Automation.TreeScope]::Descendants
function Find-Window([string]$leaf, [string]$class) {
    $byClass = New-Object Windows.Automation.PropertyCondition $auto::ClassNameProperty, $class
    foreach ($w in $auto::RootElement.FindAll($kids, $byClass)) { if ($w.Current.Name -like "$leaf*") { return $w } }
}
# Both programs show the count as text: "10,000 items" or "10000 items". BFE's is a plain
# Static control, which this client sees as a pane, so it is found by class.
$isText = New-Object Windows.Automation.PropertyCondition $auto::ControlTypeProperty, ([Windows.Automation.ControlType]::Text)
$isStatic = New-Object Windows.Automation.PropertyCondition $auto::ClassNameProperty, 'Static'
function Has-Count($w, [string]$which, [int]$n) {
    $found = if ($which -eq 'BFE') { $w.FindAll($kids, $isStatic) } else { $w.FindAll($all, $isText) }
    foreach ($t in $found) { if (($t.Current.Name -replace '[^\w ]', '') -match "^\s*$n items") { return $true } }
    $false
}
function Measure-Open([string]$which, [int]$n) {
    $dir = "$root\n$n"; $class = if ($which -eq 'BFE') { 'BfeMain' } else { 'CabinetWClass' }
    $clock = [Diagnostics.Stopwatch]::StartNew(); $p = $null
    if ($which -eq 'BFE') { $p = Start-Process "$root\app\BFE.exe" "--window `"$dir`"" -PassThru } else { Start-Process explorer.exe "`"$dir`"" }
    $w = $null; $ms = -1
    while ($clock.ElapsedMilliseconds -lt $LimitMs) {
        if (!$w) { $w = Find-Window "n$n" $class; if ($w) { $shown = $clock.ElapsedMilliseconds } }
        if ($w -and $(try { Has-Count $w $which $n } catch { $false })) { $ms = $clock.ElapsedMilliseconds; break }
        Start-Sleep -Milliseconds 15
    }
    $mem = if ($p) { $p.Refresh(); [math]::Round($p.PrivateMemorySize64 / 1MB) }
    if ($w) { $w.GetCurrentPattern([Windows.Automation.WindowPattern]::Pattern).Close() }
    if ($p -and !$p.WaitForExit(8000)) { $p.Kill() }
    Start-Sleep -Milliseconds 400
    [pscustomobject]@{ App = $which; Items = $n; Window = $shown; Listed = $ms; PrivateMB = $mem }
}
try {
    foreach ($n in $Sizes) {
        $d = New-Item -ItemType Directory "$root\n$n"
        for ($i = 0; $i -lt $n; $i++) { [IO.File]::Create("$($d.FullName)\file$i.txt").Dispose() }
    }
    $rows = foreach ($n in $Sizes) { foreach ($r in 0..$Runs) { foreach ($a in 'BFE', 'Explorer') { $m = Measure-Open $a $n; if ($r) { $m } } } }
    $rows | Group-Object App, Items | ForEach-Object {
        $l = @($_.Group.Listed | Sort-Object); $s = @($_.Group.Window | Sort-Object)
        [pscustomobject]@{ App = $_.Group[0].App; Items = $_.Group[0].Items; Runs = $l.Count; WindowMs = $s[[int][math]::Floor($s.Count / 2)]; ListedMs = $l[[int][math]::Floor($l.Count / 2)]; Fastest = $l[0]; Slowest = $l[-1]; PrivateMB = ($_.Group.PrivateMB | Measure-Object -Maximum).Maximum }
    } | Format-Table -AutoSize | Out-String -Width 160
} finally {
    foreach ($n in $Sizes) { $w = Find-Window "n$n" 'CabinetWClass'; if ($w) { $w.GetCurrentPattern([Windows.Automation.WindowPattern]::Pattern).Close(); Start-Sleep 1 } }
    Remove-Item -LiteralPath $root -Recurse -Force }
