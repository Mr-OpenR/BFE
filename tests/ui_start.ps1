# Starting with saved settings that once kept BFE from opening.
New-Item -ItemType Directory "$app\data", "$box\far" | Out-Null; $saved = "$app\data\settings.json"
function Tabs { @((Get-Content $saved -Raw | ConvertFrom-Json).tabs) -join '|' }
# 192.0.2.1 is reserved for documentation, so nothing ever answers there.
$away = '\\192.0.2.1\share'
@{ tabs = @($away, $box); active_tab = 0 } | ConvertTo-Json | Set-Content $saved -Encoding ascii
$clock = [Diagnostics.Stopwatch]::StartNew(); Start-App
Check 'a server that is away does not hold up the window' ((Wait-For { [Win]::IsWindowVisible($h) } 90000) -and $clock.ElapsedMilliseconds -lt 15000)
Check 'the first tab on this PC is shown' (Wait-For { (Title) -eq 'box - BFE' })
Check 'the network tab is there to click' ([Win]::Text([Win]::GetDlgItem($h, 1000)) -eq 'share')
foreach ($n in 1..3) { Send 70; Start-Sleep -Milliseconds 900 }; Check 'changing the theme leaves it alone' (!$proc.HasExited -and (Title) -eq 'box - BFE')
Check 'closes' (Stop-App); Check 'and keeps both tabs' ((Tabs) -eq "$away|$box")
Start-App; Wait-For { (Title) -eq 'box - BFE' } | Out-Null; Send 2000; Start-Sleep -Milliseconds 500
Check 'closes again' (Stop-App); Check 'a network tab can be closed for good' ((Tabs) -eq $box)
$share = "\\localhost\$($box[0])`$$($box.Substring(2))\far"
if (Test-Path $share) {
    @{ tabs = @($box, $share); active_tab = 0 } | ConvertTo-Json | Set-Content $saved -Encoding ascii
    Start-App; Wait-For { (Title) -eq 'box - BFE' } | Out-Null; Send 1001; Check 'clicking a network tab opens it' (Wait-For { (Title) -eq 'far - BFE' -and (Get-Status) -like '0 items*' } 15000)
    Send 13; Check 'and it works' (Wait-For { Test-Path "$box\far\New folder" }); Start-Sleep -Milliseconds 700; Check 'closes once more' (Stop-App)
} else { 'skip  no administrative share here, so opening a network tab was not tested' }
'{"tree_width":10000000000000000000,"preview_width":10000000000000000000,"preview_limit_mb":18446744073709551615,"show_preview":true}' | Set-Content $saved -Encoding ascii
Set-Content "$box\far\x.txt" 'x'; Start-App "$box\far"; Check 'absurd numbers in the settings do not stop BFE' (Wait-For { (Title) -eq 'far - BFE' }); Select-All; Start-Sleep -Milliseconds 700
Check 'exits cleanly' (Stop-App)
