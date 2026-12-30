# Drives a real BFE.exe with window messages and checks results on disk.
# Works only inside a new folder under %TEMP%, with BFE in portable mode.
param([Parameter(Mandatory)][string]$Exe, [string]$ShotDir = '', [string]$Only = '')
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Runtime.InteropServices; using System.Collections.Generic;
public static class Win {
  public delegate bool P(IntPtr h, IntPtr l);
  public struct R { public int L, T, Rt, B; }
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr h, P p, IntPtr l);
  [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, StringBuilder l, uint f, uint t, out IntPtr r);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr SendMessageTimeout(IntPtr h, uint m, IntPtr w, string l, uint f, uint t, out IntPtr r);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr h, int id);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr dc, uint f);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  public static string Class(IntPtr h) { var s = new StringBuilder(256); GetClassName(h, s, 256); return s.ToString(); }
  public static string Text(IntPtr h) { var s = new StringBuilder(2048); IntPtr r; SendMessageTimeout(h, 13, (IntPtr)2048, s, 2, 3000, out r); return s.ToString(); }
  public static bool Set(IntPtr h, string t) { IntPtr r; return SendMessageTimeout(h, 12, IntPtr.Zero, t, 2, 3000, out r) != IntPtr.Zero; }
  public static IntPtr Tool(uint pid) { IntPtr f = IntPtr.Zero; EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid && Class(h) == "BfeTool") { f = h; return false; } return true; }, IntPtr.Zero); return f; }
  public static IntPtr Ask(uint pid) { IntPtr f = IntPtr.Zero; EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid && Class(h) == "#32770") { f = h; return false; } return true; }, IntPtr.Zero); return f; }
  [DllImport("user32.dll", EntryPoint="SendMessageW")] public static extern IntPtr Send(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static IntPtr Top(uint pid) { IntPtr f = IntPtr.Zero; EnumWindows((h, l) => { uint p; GetWindowThreadProcessId(h, out p); if (p == pid && Class(h) == "BfeMain") { f = h; return false; } return true; }, IntPtr.Zero); return f; }
  public static List<IntPtr> Kids(IntPtr w, string cls) { var o = new List<IntPtr>(); EnumChildWindows(w, (h, l) => { if (Class(h) == cls) o.Add(h); return true; }, IntPtr.Zero); return o; }
}
"@
[Win]::SetProcessDPIAware() | Out-Null
$root = Join-Path $env:TEMP ('bfe-test-' + [guid]::NewGuid().ToString('N').Substring(0, 8))
$app = Join-Path $root 'app'; $box = Join-Path $root 'box'
New-Item -ItemType Directory $app, $box | Out-Null
Copy-Item -LiteralPath $Exe "$app\BFE.exe"; Set-Content "$app\portable" ''
$script:fails = 0; $script:proc = $null; $script:h = [IntPtr]::Zero
function Wait-For([scriptblock]$test, [int]$ms = 6000) {
    $end = (Get-Date).AddMilliseconds($ms)
    do { if (& $test) { return $true }; Start-Sleep -Milliseconds 60 } while ((Get-Date) -lt $end)
    $false
}
function Check([string]$name, [bool]$ok) { if ($ok) { "ok    $name" } else { $script:fails++; "FAIL  $name   [title=$([Win]::Text($script:h)) status=$(Get-Status)]" } }
function Get-Status { ([Win]::Kids($script:h, 'Static') | ForEach-Object { [Win]::Text($_) }) -join '~' }
function Start-App([string]$at) {
    $script:proc = if ($at) { Start-Process "$app\BFE.exe" "`"$at`"" -PassThru -RedirectStandardError "$root\err.txt" } else { Start-Process "$app\BFE.exe" -PassThru -RedirectStandardError "$root\err.txt" }
    $null = $script:proc.Handle # keeps ExitCode readable
    Wait-For { $script:h = [Win]::Top($script:proc.Id); $script:h -ne [IntPtr]::Zero } | Out-Null
}
# Every text in BFE's windows, message boxes included, to explain a failure.
function Get-Screen {
    Add-Type -AssemblyName UIAutomationClient, UIAutomationTypes
    $auto = [Windows.Automation.AutomationElement]; $mine = New-Object Windows.Automation.PropertyCondition $auto::ProcessIdProperty, $proc.Id
    $all = [Windows.Automation.Condition]::TrueCondition
    try { foreach ($w in $auto::RootElement.FindAll('Children', $mine)) { "      | [$($w.Current.ClassName)] $($w.Current.Name)"; foreach ($e in $w.FindAll('Descendants', $all)) { if ($e.Current.ClassName -match '^(Static|SysListView32|)$' -and $e.Current.Name) { "      |   $($e.Current.Name)" } } } } catch { "      | $_" }
    if (Test-Path "$root\err.txt") { Get-Content "$root\err.txt" -TotalCount 12 }
}
# Windows can hold on to a closed folder view for many seconds while other groups load the shell.
function Stop-App { [Win]::PostMessage($h, 0x10, 0, 0) | Out-Null; if (!$proc.WaitForExit(40000)) { Get-Screen | Select-Object -First 25 | Write-Host; $proc.Kill(); return $false }; if ($proc.ExitCode) { Write-Host ("      exit code {0:X8}" -f $proc.ExitCode); Get-Content "$root\err.txt" -TotalCount 12 | Write-Host }; $proc.ExitCode -eq 0 }
function Send([int]$id) { [Win]::PostMessage($h, 0x111, $id, 0) | Out-Null }
function Title { [Win]::Text($h) }
function Shot([string]$name, [IntPtr]$w = $h) {
    if (!$ShotDir) { return }
    $r = New-Object Win+R; [Win]::GetWindowRect($w, [ref]$r) | Out-Null
    $b = New-Object Drawing.Bitmap ($r.Rt - $r.L), ($r.B - $r.T); $g = [Drawing.Graphics]::FromImage($b)
    $d = $g.GetHdc(); [Win]::PrintWindow($w, $d, 2) | Out-Null; $g.ReleaseHdc($d); $b.Save("$ShotDir\$name.png")
}
# Tool windows: open one, fill its fields in order ($null keeps a default, an int picks a choice),
# press Start and wait for it to finish.
function Go([string]$p) { $e = [Win]::Kids($h, 'Edit')[0]; Send 11; Start-Sleep -Milliseconds 200; [Win]::Set($e, $p) | Out-Null; [Win]::PostMessage($e, 0x100, 0x0D, 0) | Out-Null; Wait-For { (Title) -eq "$(Split-Path $p -Leaf) - BFE" } | Out-Null; Start-Sleep -Milliseconds 250 }
function Open-Tool([int]$kind) { $script:tool = [IntPtr]::Zero; Send (80 + $kind); Wait-For { $script:tool = [Win]::Tool($proc.Id); $script:tool -ne [IntPtr]::Zero -and [Win]::IsWindowVisible($script:tool) } | Out-Null; Start-Sleep -Milliseconds 150 }
function Note { [Win]::Text(([Win]::Kids($tool, 'Static'))[-1]) }
function Start-Tool { [Win]::PostMessage($tool, 0x111, 1, 0) | Out-Null; Start-Sleep -Milliseconds 120; Wait-Tool }
function Wait-Tool { Wait-For { [Win]::Text([Win]::GetDlgItem($tool, 1)) -ne 'Cancel' } 120000 | Out-Null; Start-Sleep -Milliseconds 60 }
function Rows { [int][Win]::Send(([Win]::Kids($tool, 'SysListView32'))[0], 0x1004, 0, 0) }
function Fill([object[]]$values) {
    $all = @([Win]::Kids($tool, 'Edit')) + @([Win]::Kids($tool, 'ComboBox')) | Where-Object { $_ }
    $all = $all | Sort-Object { $r = New-Object Win+R; [Win]::GetWindowRect($_, [ref]$r) | Out-Null; $r.T }
    for ($i = 0; $i -lt $values.Count; $i++) { if ($null -eq $values[$i]) { continue }; if ($values[$i] -is [int]) { [Win]::Send($all[$i], 0x14E, $values[$i], 0) | Out-Null } else { [Win]::Set($all[$i], $values[$i]) | Out-Null } }
}
function Close-Tool { [Win]::PostMessage($tool, 0x10, 0, 0) | Out-Null; Wait-For { [Win]::Tool($proc.Id) -eq [IntPtr]::Zero } | Out-Null }
function Check-Note([string]$name, [string]$like) { $n = Note; if ($n -like $like) { "ok    $name" } else { $script:fails++; "FAIL  $name   [note=$n rows=$(Rows)]"; Get-Screen | Select-Object -First 25 } }
# A list that is still refreshing drops the selection, so it must hold for a moment.
function Select-All { foreach ($n in 1..5) { Send 24; if (Wait-For { (Get-Status) -like '*selected*' } 1500) { Start-Sleep -Milliseconds 300; if ((Get-Status) -like '*selected*') { return } } } }
$groups = Get-ChildItem "$PSScriptRoot\ui_*.ps1" | Where-Object { (!$Only -and $_.BaseName -ne 'ui_clip') -or $_.BaseName -eq "ui_$Only" }
try { foreach ($f in $groups) { "-- $($f.BaseName)"; . $f.FullName } }
catch { $script:fails++; "FAIL  $_ at $($_.InvocationInfo.PositionMessage)" }
finally {
    if ($proc -and !$proc.HasExited) { $proc.Kill(); $proc.WaitForExit() }
    if ((Test-Path "$root\err.txt") -and (Get-Item "$root\err.txt").Length) { 'stderr:'; Get-Content "$root\err.txt" }
    Start-Sleep -Milliseconds 300
    # Only the folder this run created.
    Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
"failures: $fails"; exit $fails
