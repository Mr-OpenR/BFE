# Unusual input that once went wrong, or could cost a file.
$src = "$box\src"; $at = "$box\@types\in"; New-Item -ItemType Directory $src, $at, "$box\types\in", "$box\left", "$box\two" | Out-Null
Set-Content "$src\only.txt" 'the only copy'; Set-Content "$src\lines.txt" "one`r`nTODO two`r`nthree"; Set-Content "$at\big.txt" ('x' * 5000)
$letter = 'ZYXWVUTSRQPO'.ToCharArray() | Where-Object { !(Test-Path "${_}:\") } | Select-Object -First 1; subst "${letter}:" $src
try {
    Start-App $src; Wait-For { (Get-Status) -like '2 items*' } | Out-Null; Select-All
    Open-Tool 9; Fill @("${letter}:\", 2); Start-Tool; Check-Note 'moving files onto themselves by another path' '0 of 2 files moved, 2 skipped'; Close-Tool
    Check 'the only copy is still there' ((Get-Content "$src\only.txt") -eq 'the only copy')
    Open-Tool 4; Fill @("${letter}:\", $src); Start-Tool; Check-Note 'a drive root compares with a folder' '2 files the same, 0 differences'
    Fill @($src, "${letter}:\"); Start-Tool; Check-Note 'and the other way round' '2 files the same, 0 differences'; Close-Tool
    Open-Tool 3; Fill @($src, '.*', '^TODO'); Start-Tool; Check-Note '^ finds the start of a line' '1 found*'; Close-Tool
    Go "$box\@types"; Open-Tool 2; Wait-Tool; Check-Note 'a folder name with @ is measured' '4.8* KB in 1 file*'; Close-Tool
} finally { subst "${letter}:" /d }
# The same folder through a network share: another volume to Windows, so a move is a copy and a delete.
$share = "\\localhost\$($box[0])`$$($box.Substring(2))"
if (Test-Path $share) {
    Go $src; Select-All; Open-Tool 9; Fill @("$share\src", 2); Start-Tool; Check-Note 'moving files onto themselves through a share' '0 of 2 files moved, 2 skipped'; Close-Tool
    Check 'both files are still there' (@(Get-ChildItem $src).Count -eq 2)
    New-Item -ItemType Directory "$box\ro", "$box\net" | Out-Null; Set-Content "$box\ro\locked.txt" 'read-only'; Set-ItemProperty "$box\ro\locked.txt" IsReadOnly $true
    Go "$box\ro"; Select-All; Open-Tool 9; Fill @("$share\net"); Start-Tool; Check-Note 'a read-only file moves to a share' '1 of 1 file moved'; Close-Tool
    $it = Get-Item "$box\net\locked.txt" -ErrorAction SilentlyContinue
    Check 'it arrives whole and read-only, and the original is gone' ($it -and $it.IsReadOnly -and (Get-Content $it.FullName) -eq 'read-only' -and !(Test-Path "$box\ro\locked.txt") -and @(Get-ChildItem "$box\net").Count -eq 1)
    if ($it) { $it.IsReadOnly = $false }
    Go "$share\net"; Check 'a network folder lists its files' (Wait-For { (Get-Status) -like '1 item*' }); Go $src
} else { 'skip  no administrative share here, so moves over a network were not tested' }
$rn = "$box\ren"; New-Item -ItemType Directory $rn | Out-Null; Set-Content "$rn\a b c.txt" 1
Go $rn; Select-All; Open-Tool 5; Fill @(' ', '_', 1); Start-Tool; Check 'one space can be replaced' (Test-Path "$rn\a_b_c.txt")
Fill @('', 'x', 1); Start-Tool; Check-Note 'an empty pattern is refused' 'Enter what to find'; Close-Tool
Add-Type -AssemblyName System.IO.Compression.FileSystem; New-Item -ItemType Directory "$box\z" | Out-Null; [IO.Compression.ZipFile]::CreateFromDirectory($src, "$box\z\s.zip")
Go "$box\z"; Select-All; Open-Tool 7; Fill @('', 0); Start-Tool; Check-Note 'extracting to nowhere is refused' 'Enter the full path*'; Close-Tool
# Back to a folder that has gone: the tab stays where it is, and so do new files.
Go "$box\left"; Go "$box\two"; Remove-Item "$box\left"; Send 1
if (Wait-For { ($script:ask = [Win]::Ask($proc.Id)) -ne [IntPtr]::Zero } 4000) { [Win]::PostMessage($ask, 0x10, 0, 0) | Out-Null; Start-Sleep -Milliseconds 500 }
Get-ChildItem $box -Filter *.bfe-part -Recurse | ForEach-Object { "left over: $_" }
Check 'a failed Back stays in the folder' ((Title) -eq 'two - BFE')
Send 13; Check 'and New folder lands in the folder shown' (Wait-For { Test-Path "$box\two\New folder" })
Check 'closes' (Stop-App)
Start-App $src; Check 'starting on a folder opens it' (Wait-For { (Title) -eq 'src - BFE' }); Check 'closes again' (Stop-App)
Check 'and keeps the earlier tabs' (@((Get-Content "$app\data\settings.json" -Raw | ConvertFrom-Json).tabs).Count -eq 2)
# Closing while Windows still shows its own message about a missing folder.
New-Item -ItemType Directory "$box\left" | Out-Null; Start-App $box; Wait-For { (Title) -eq 'box - BFE' } | Out-Null; Go "$box\left"; Go "$box\two"; Remove-Item "$box\left"; Send 1
Check 'Windows explains that a folder has gone' (Wait-For { [Win]::Ask($proc.Id) -ne [IntPtr]::Zero }); Check 'and BFE closes behind that message' (Stop-App)
