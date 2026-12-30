New-Item -ItemType Directory "$box\a" | Out-Null; Set-Content "$box\a.txt" 1
Start-App $box; Wait-For { (Title) -eq 'box - BFE' } | Out-Null
function Saved { Get-Content "$app\data\settings.json" -Raw | ConvertFrom-Json }
Add-Type @"
using System; using System.Runtime.InteropServices;
public static class Find { [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string t); [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
 public static IntPtr Of(uint pid, string cls) { IntPtr w = IntPtr.Zero; while ((w = FindWindowEx(IntPtr.Zero, w, cls, null)) != IntPtr.Zero) { uint p; GetWindowThreadProcessId(w, out p); if (p == pid) return w; } return w; } }
"@
Send 36; Wait-For { ($script:pw = [Find]::Of($proc.Id, 'BfePrefs')) -ne [IntPtr]::Zero } | Out-Null; Start-Sleep -Milliseconds 300
function Page([int]$n) { [Win]::Send([Win]::GetDlgItem($pw, 100), 0x186, $n, 0) | Out-Null; [Win]::Send($pw, 0x111, (1 -shl 16) + 100, 0) | Out-Null }
function Control([string]$text) { [Win]::Kids($pw, 'Button') | Where-Object { [Win]::Text($_) -eq $text } | Select-Object -First 1 }
function Press([string]$text) { [Win]::Send((Control $text), 0xF5, 0, 0) | Out-Null; Start-Sleep -Milliseconds 150 }
function Pick([int]$n, [int]$i) { $c = [Win]::Kids($pw, 'ComboBox')[$n]; [Win]::Send($c, 0x14E, $i, 0) | Out-Null; $id = 200..260 | Where-Object { [Win]::GetDlgItem($pw, $_) -eq $c }; [Win]::Send($pw, 0x111, (1 -shl 16) + $id, 0) | Out-Null; Start-Sleep -Milliseconds 200 }
foreach ($p in 0..16) { Page $p; Shot "prefs-$p" $pw }
Check 'all 17 pages open' ([Win]::Send([Win]::GetDlgItem($pw, 100), 0x18B, 0, 0) -eq 17 -and !$proc.HasExited)
Page 1; Pick 0 2; Check 'dark theme is saved' ((Saved).theme -eq 'dark'); Start-Sleep -Milliseconds 700; Shot 'dark'; Shot 'dark-prefs' $pw
Press 'Compact spacing'; Check 'compact spacing' ((Saved).compact); Press 'Show the status bar'; Check 'status bar off' (!(Saved).show_status); Shot 'dark-compact'
Press 'Show the status bar'; Press 'Compact spacing'
Select-All; Open-Tool 8; Shot 'dark-tool' $tool; Close-Tool
Page 1; Pick 0 1
Page 7; Pick 0 1; Select-All; Open-Tool 8; $c = [Win]::Kids($tool, 'ComboBox')[0]; Check 'the conflict default reaches Copy to' ([Win]::Send($c, 0x147, 0, 0) -eq 1); Close-Tool
Check 'conflict default is saved' ((Saved).conflict -eq 'Skip')
Page 9; Pick 0 1; Check 'archive format is saved' ((Saved).archive -eq '7z')
Page 11; $combo = [Win]::GetDlgItem($pw, 101); $names = [int][Win]::Send($combo, 0x146, 0, 0)
Check 'every command can get a shortcut' ($names -ge 60)
[Win]::Send($combo, 0x14E, 12, 0) | Out-Null; [Win]::Send($pw, 0x111, (1 -shl 16) + 101, 0) | Out-Null; [Win]::Send([Win]::GetDlgItem($pw, 103), 0xF5, 0, 0) | Out-Null
Check 'a command joins the toolbar' ((Saved).toolbar -contains 12); Shot 'toolbar'
[Win]::Send([Win]::GetDlgItem($pw, 103), 0xF5, 0, 0) | Out-Null; Check 'and leaves it' ((Saved).toolbar -notcontains 12)
Page 2; Press 'Open new tabs in the current folder'; Send 6; Check 'new tabs open in the current folder' (Wait-For { [Win]::Text([Win]::GetDlgItem($h, 1001)) -eq 'box' })
# A second window: settings changes reach it, and it leaves the saved session alone.
$p2 = Start-Process "$app\BFE.exe" "--window `"$box\a`"" -PassThru; $null = $p2.Handle
Check 'a second window opens' (Wait-For { $script:h2 = [Win]::Top($p2.Id); $script:h2 -ne [IntPtr]::Zero -and [Win]::Text($script:h2) -eq 'a - BFE' })
[Win]::PostMessage($h2, 0x111, 30, 0) | Out-Null; Start-Sleep -Milliseconds 600
[Win]::PostMessage($h2, 0x10, 0, 0) | Out-Null; $closed = $p2.WaitForExit(40000); if (!$closed) { $p2.Kill() }
Check 'the second window closes cleanly' ($closed -and $p2.ExitCode -eq 0)
[Win]::PostMessage($pw, 0x10, 0, 0) | Out-Null
Check 'closing works after settings' (Stop-App)
$s = Saved; Check 'both windows kept each other''s changes' ($s.bookmarks.Count -eq 1 -and $s.conflict -eq 'Skip' -and $s.tabs.Count -eq 2 -and $s.placement.Count -eq 11)
# Damaged settings are set aside, never lost.
Set-Content "$app\data\settings.json" '{ broken'; Start-App $box; Wait-For { (Title) -eq 'box - BFE' } | Out-Null
Check 'a damaged settings file is kept aside' ((Get-Content "$app\data\settings.bad.json") -eq '{ broken'); Check 'exits cleanly' (Stop-App)
# Registry: BFE's own keys only, removed again even if a check fails.
$dir = 'HKCU:\Software\Classes\Directory\shell'
try {
    Start-App $box; Send 36; Wait-For { ($script:pw = [Find]::Of($proc.Id, 'BfePrefs')) -ne [IntPtr]::Zero } | Out-Null; Start-Sleep -Milliseconds 300
    Press 'Start BFE when I sign in to Windows'; Check 'sign-in entry added' ((Get-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Run).BFE -eq "`"$app\BFE.exe`"")
    Press 'Start BFE when I sign in to Windows'; Check 'sign-in entry removed' (!(Get-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Run).BFE)
    $k = Get-Item $dir -ErrorAction SilentlyContinue; $before = if ($k) { $k.GetValue('') }
    Press 'Open folders in BFE by default'; Check 'default action set' ((Get-Item $dir).GetValue('') -eq 'BFE' -and (Get-Item "$dir\BFE\command").GetValue('') -eq "`"$app\BFE.exe`" `"%1`"")
    Press 'Open folders in BFE by default'; Check 'default action restored' ((Get-Item $dir).GetValue('') -eq $before)
    Page 10; Press 'Add "Open in BFE" to folder menus in Windows'; Check 'menu entry removed' (!(Test-Path "$dir\BFE"))
    Stop-App | Out-Null
} finally {
    foreach ($k in $dir, 'HKCU:\Software\Classes\Drive\shell') {
        if ((Test-Path $k) -and (Get-Item $k).GetValue('') -eq 'BFE') { Remove-ItemProperty $k '(default)' }
        if (Test-Path "$k\BFE") { Remove-Item "$k\BFE" -Recurse }
    }
    if (Test-Path 'HKCU:\Software\Classes\Directory\Background\shell\BFE') { Remove-Item 'HKCU:\Software\Classes\Directory\Background\shell\BFE' -Recurse }
}
