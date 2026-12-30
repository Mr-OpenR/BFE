# The clipboard commands. Run through private.ps1.
Add-Type -AssemblyName System.Windows.Forms
Add-Type 'using System; using System.Text; using System.Runtime.InteropServices; public static class Station { [DllImport("user32")] static extern IntPtr GetProcessWindowStation(); [DllImport("user32", CharSet = CharSet.Unicode)] static extern bool GetUserObjectInformationW(IntPtr h, int i, StringBuilder s, int n, out int need); public static string Name() { var b = new StringBuilder(64); int n; GetUserObjectInformationW(GetProcessWindowStation(), 2, b, 128, out n); return b.ToString(); } }'
if ([Station]::Name() -eq 'WinSta0') { throw 'This group overwrites the clipboard. Start it with tests\private.ps1.' }
$a = "$box\a"; $b = "$box\b"; $c = "$box\c"; New-Item -ItemType Directory $a, $b, $c, "$a\sub" | Out-Null
Set-Content -LiteralPath "$a\one.txt" 'first'; Set-Content -LiteralPath "$a\sub\two.txt" 'second'
Start-App $a; Wait-For { (Get-Status) -like '2 items*' } | Out-Null; Select-All
Send 27; Check 'copy as path' (Wait-For { [Windows.Forms.Clipboard]::GetText() -match '\\a\\one\.txt' -and [Windows.Forms.Clipboard]::GetText() -match '\\a\\sub' })
Send 16; Check 'copy puts the files on the clipboard' (Wait-For { [Windows.Forms.Clipboard]::GetFileDropList().Count -eq 2 })
Go $b; Send 17; Check 'paste copies a file and a folder' (Wait-For { (Get-Content "$b\one.txt", "$b\sub\two.txt" -ErrorAction SilentlyContinue) -join ',' -eq 'first,second' } 15000)
Check 'and leaves the originals' ((Test-Path "$a\one.txt") -and (Test-Path "$a\sub\two.txt"))
Send 4; Wait-For { (Get-Status) -like '2 items*' } | Out-Null; Select-All; Send 15; Wait-For { [Windows.Forms.Clipboard]::GetDataObject().GetDataPresent('Preferred DropEffect') } | Out-Null
Start-Sleep -Milliseconds 400; Go $c; Send 17; Check 'cut and paste moves them' (Wait-For { (Test-Path "$c\one.txt") -and (Test-Path "$c\sub\two.txt") -and !(Get-ChildItem $b) } 15000)
Check 'exits cleanly' (Stop-App)
