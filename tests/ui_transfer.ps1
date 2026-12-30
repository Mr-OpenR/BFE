# Pause, resume, cancel, concurrent copies and moves to another drive.
$src = "$box\src"; $dst = "$box\dst"; New-Item -ItemType Directory $src, $dst, "$box\two", "$box\far" | Out-Null
$size = 3GB; $fs = [IO.File]::Create("$src\big.bin"); $fs.SetLength($size); $fs.Position = $size - 5; $fs.Write([Text.Encoding]::ASCII.GetBytes('tail!'), 0, 5); $fs.Close()
Set-Content "$src\small.txt" 'small'
function Done { (Get-ChildItem $dst -Filter *.bfe-part | ForEach-Object { $f = [IO.File]::Open($_.FullName, 'Open', 'Read', 'ReadWrite,Delete'); $f.Length; $f.Close() }) }
Start-App $src; Wait-For { (Title) -eq 'src - BFE' } | Out-Null; Select-All
Open-Tool 8; Fill @($dst); [Win]::PostMessage($tool, 0x111, 1, 0) | Out-Null
Check 'a big copy writes to a temporary name' (Wait-For { Test-Path "$dst\*.bfe-part" })
[Win]::PostMessage($tool, 0x111, 3, 0) | Out-Null; Start-Sleep -Milliseconds 700
$a = Note; Start-Sleep -Milliseconds 900; $b = Note; Check 'pause stops progress' ($a -eq $b -and $a -ne ''); "      paused at: $a"
Check 'the window still answers while paused' ((Title) -eq 'src - BFE'); Shot 'paused' $tool
[Win]::PostMessage($tool, 0x111, 3, 0) | Out-Null; Wait-Tool; Check-Note 'resume finishes' '2 of 2 files copied*'
$r = [IO.File]::OpenRead("$dst\big.bin"); $r.Position = $size - 5; $buf = New-Object byte[] 5; $r.Read($buf, 0, 5) | Out-Null
Check 'the copy is whole' ($r.Length -eq $size -and [Text.Encoding]::ASCII.GetString($buf) -eq 'tail!'); $r.Close(); Close-Tool
Remove-Item "$dst\*"
Open-Tool 8; Fill @($dst); [Win]::PostMessage($tool, 0x111, 1, 0) | Out-Null; Wait-For { Test-Path "$dst\*.bfe-part" } | Out-Null
[Win]::PostMessage($tool, 0x111, 1, 0) | Out-Null; Wait-Tool; Check-Note 'cancel is reported' 'Stopped*'
Check 'cancel leaves no partial file and keeps the source' (!(Test-Path "$dst\big.bin") -and !(Test-Path "$dst\*.bfe-part") -and (Get-Item "$src\big.bin").Length -eq $size); Close-Tool
# A second drive letter for the test folder makes BFE copy and delete instead of renaming.
$letter = 'ZYXWVUTSRQPO'.ToCharArray() | Where-Object { !(Test-Path "${_}:\") } | Select-Object -First 1; subst "${letter}:" "$box\far"
try {
    Remove-Item "$src\big.bin"; 1..200 | ForEach-Object { Set-Content "$src\f$_.txt" $_ }; New-Item -ItemType Directory "$src\in\ner" | Out-Null; Set-Content "$src\in\ner\x.txt" 'x'
    Send 4; Check 'refresh shows changes made by other programs' (Wait-For { (Get-Status) -like '202 items*' }); Select-All
    Open-Tool 8; Fill @("$box\two"); Start-Tool; Check-Note 'copy many files' '202 of 202 files copied'; Close-Tool
    Open-Tool 9; Fill @("${letter}:\"); Start-Tool; Check-Note 'move to another drive' '1 folder and 201 of 201 files moved'; Close-Tool
    Check 'the moved tree arrived and the source is empty' ((Get-ChildItem "$box\far" -Recurse -File).Count -eq 202 -and !(Get-ChildItem $src) -and (Get-Content "$box\far\in\ner\x.txt") -eq 'x')
} finally { subst "${letter}:" /d }
# The destination drive is gone before the copy starts.
Go "$box\two"; Select-All; Open-Tool 8; Fill @("${letter}:\"); Start-Tool; Check-Note 'a missing drive is explained' '*destination*'; Close-Tool
Check 'exits cleanly' (Stop-App)
