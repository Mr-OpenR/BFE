# Commands on one file: rename in place, Properties and permanent delete.
$b = "$box\b"; New-Item -ItemType Directory $b | Out-Null
Set-Content "$b\old name.txt" 'same'; Start-App $b; Wait-For { (Get-Status) -like '1 item*' } | Out-Null; Select-All; Send 18
$edit = [IntPtr]::Zero; Wait-For { $script:edit = [Win]::Kids($h, 'Edit') | Where-Object { [Win]::Text($_) -like 'old name*' } | Select-Object -First 1; $script:edit } | Out-Null
Check 'rename opens the name for typing' ([bool]$edit)
# The box leaves out the extension where Windows hides extensions.
if ($edit) { [Win]::Set($edit, ([Win]::Text($edit) -replace 'old', 'new')) | Out-Null; [Win]::PostMessage($edit, 0x100, 0x0D, 0) | Out-Null }
Check 'rename changes the file' (Wait-For { (Get-Content "$b\new name.txt" -ErrorAction SilentlyContinue) -eq 'same' -and !(Test-Path "$b\old name.txt") })
# Opened afresh: while a refresh runs, the list has no selection and Properties means the folder.
Go $box; Go $b; Wait-For { (Get-Status) -like '1 item *' } | Out-Null; Select-All; Send 21; Check 'Properties opens' (Wait-For { ($script:ask = [Win]::Ask($proc.Id)) -ne [IntPtr]::Zero -and [Win]::Text($script:ask) -like 'new name*' } 20000)
[Win]::PostMessage($ask, 0x10, 0, 0) | Out-Null; Wait-For { [Win]::Ask($proc.Id) -eq [IntPtr]::Zero } | Out-Null
Select-All; Send 20; Check 'permanent delete asks first' ((Wait-For { ($script:ask = [Win]::Ask($proc.Id)) -ne [IntPtr]::Zero } 20000) -and (Test-Path "$b\new name.txt"))
[Win]::PostMessage($ask, 0x10, 0, 0) | Out-Null; Start-Sleep -Milliseconds 700; Check 'cancelling keeps the file' (Test-Path "$b\new name.txt")
Check 'exits cleanly' (Stop-App)
