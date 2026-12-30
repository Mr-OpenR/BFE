$uni = -join [char[]](0x0645, 0x0644, 0x0641, 0x20, 0x65E5, 0x672C)
New-Item -ItemType Directory "$box\alpha", "$box\alpha\deep", "$box\$uni" | Out-Null
1..5 | ForEach-Object { Set-Content "$box\file$_.txt" "text $_" }
Set-Content "$box\notes.json" '{"a": 1}'
Start-App $box
Check 'opens the folder it is given' (Wait-For { (Title) -eq 'box - BFE' })
Check 'closing saves and exits cleanly' (Stop-App)
Check 'settings file is valid JSON with the open tab' ((Get-Content "$app\data\settings.json" -Raw | ConvertFrom-Json).tabs[0] -eq $box)
Start-App ''
Check 'restores the session' (Wait-For { (Title) -eq 'box - BFE' })
Check 'status shows the item count' (Wait-For { (Get-Status) -like '8 items*' })
Go "$box\alpha"
Check 'address bar navigates' (Wait-For { (Title) -eq 'alpha - BFE' })
Send 1; Check 'back' (Wait-For { (Title) -eq 'box - BFE' })
Send 2; Check 'forward' (Wait-For { (Title) -eq 'alpha - BFE' })
Send 3; Check 'up' (Wait-For { (Title) -eq 'box - BFE' })
Go "$box\$uni"; Check 'Unicode folder opens' (Wait-For { (Title) -eq "$uni - BFE" })
Go "$box\missing"; Check 'a missing path is reported, not opened' (Wait-For { (Get-Status) -like 'Cannot find*' })
Go $box
Send 13; Check 'new folder' (Wait-For { Test-Path "$box\New folder" })
Start-Sleep -Milliseconds 700; Send 4; Start-Sleep -Milliseconds 400
Send 14; Check 'new text file' (Wait-For { Test-Path "$box\New text document.txt" })
Start-Sleep -Milliseconds 700
Send 6; Check 'new tab' (Wait-For { [Win]::GetDlgItem($h, 1001) -ne 0 })
Send 1000; Check 'switch tab' (Wait-For { (Title) -eq 'box - BFE' })
Send 8; Check 'duplicate tab' (Wait-For { [Win]::GetDlgItem($h, 1002) -ne 0 })
Send 7; Check 'close tab' (Wait-For { [Win]::GetDlgItem($h, 1002) -eq 0 })
Send 33; Check 'reopen closed tab' (Wait-For { [Win]::GetDlgItem($h, 1002) -ne 0 })
Send 7; Send 1000; Start-Sleep -Milliseconds 400
foreach ($v in 60..67) { Send $v; Start-Sleep -Milliseconds 120; Shot "view$v" }
Check 'view modes keep the window alive' (!$proc.HasExited)
Send 65
Select-All; Check 'select all' (Wait-For { (Get-Status) -match '^(\d+) items\D+(\d+) selected' -and $Matches[1] -eq $Matches[2] })
Shot 'selected'
Send 25; Check 'invert selection' (Wait-For { (Get-Status) -notlike '*selected*' })
Send 29; Start-Sleep -Milliseconds 400
Check 'still running' (!$proc.HasExited)
Shot 'end'
Check 'exits cleanly' (Stop-App)
