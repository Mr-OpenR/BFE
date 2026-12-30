# Deleting uses the real Recycle Bin, for one file of this test, and Undo takes it back out.
$d = "$box\ops"; New-Item -ItemType Directory $d | Out-Null
Set-Content "$d\gone.txt" 'keep me'
Start-App $d; Wait-For { (Get-Status) -like '1 item*' } | Out-Null
Select-All; Send 26; Check 'duplicate makes a copy' (Wait-For { (Get-ChildItem $d).Count -eq 2 })
Get-ChildItem $d | Where-Object Name -ne 'gone.txt' | Remove-Item
Wait-For { (Get-Status) -like '1 item*' } | Out-Null
Select-All; Send 19; Check 'delete' (Wait-For { !(Test-Path "$d\gone.txt") })
Start-Sleep -Milliseconds 800; Send 22; Check 'undo brings the file back' (Wait-For { (Get-Content "$d\gone.txt" -ErrorAction SilentlyContinue) -eq 'keep me' })
Go $box; Send 45; Start-Sleep -Milliseconds 400; [Win]::PostMessage($h, 0x100, 0x1B, 0) | Out-Null; Start-Sleep -Milliseconds 200; Check 'recent locations menu opens and closes' (!$proc.HasExited)
Send 6; Wait-For { [Win]::GetDlgItem($h, 1001) -ne 0 } | Out-Null; Start-Sleep -Milliseconds 300
Send 38; Check 'move tab left' (Wait-For { [Win]::Text([Win]::GetDlgItem($h, 1000)) -eq 'This PC' }); Send 7; Start-Sleep -Milliseconds 300
Check 'a second start reuses the window' (& { $p = Start-Process "$app\BFE.exe" "`"$d`"" -PassThru; $null = $p.Handle; $p.WaitForExit(6000) -and $p.ExitCode -eq 0 -and (Wait-For { (Title) -eq 'ops - BFE' }) })
$edit = [Win]::Kids($h, 'Edit')[1]
Go $box; [Win]::Set($edit, 'name:gone') | Out-Null; [Win]::PostMessage($edit, 0x100, 0x0D, 0) | Out-Null
Check 'search finds a file below the folder' (Wait-For { (Title) -like '*earch*' -and (Get-Status) -like '1 item*' } 15000); Shot 'search'
Select-All; Send 35; Check 'open file location' (Wait-For { (Title) -eq 'ops - BFE' }); Check 'the found file is selected' (Wait-For { (Get-Status) -like '*1 selected*' })
Send 30; Start-Sleep -Milliseconds 300; Check 'bookmark is saved' ((Get-Content "$app\data\settings.json" -Raw | ConvertFrom-Json).bookmarks[0].target -eq $d)
Go $d; Select-All; Send 19; Wait-For { !(Test-Path "$d\gone.txt") } | Out-Null; Start-Sleep -Milliseconds 800; Send 22; Wait-For { Test-Path "$d\gone.txt" } | Out-Null
Start-Sleep -Milliseconds 500; Send 23; Check 'redo deletes it again' (Wait-For { !(Test-Path "$d\gone.txt") })
Start-Sleep -Milliseconds 500; Send 22; Check 'undo after redo' (Wait-For { Test-Path "$d\gone.txt" })
Check 'exits cleanly' (Stop-App)
