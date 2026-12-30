# Moves, archives and searches must not leave anything out without saying so.
$from = "$box\from"; $to = "$box\to"; $real = "$box\real"; New-Item -ItemType Directory $from, $to, $real | Out-Null; Set-Content "$real\kept.txt" 'kept'
$old = [datetime]'2020-02-03 04:05'
function New-Tree([string]$at) {
    New-Item -ItemType Directory "$at\hid\in", "$at\ro" | Out-Null; Set-Content "$at\hid\in\x.txt" 'x'; Set-Content "$at\a.txt" 'a'
    New-Item -ItemType Junction "$at\link" -Value $real | Out-Null
    (Get-Item "$at\ro").Attributes = 'Directory, ReadOnly'; $hid = Get-Item "$at\hid"; $hid.LastWriteTime = $old; $hid.CreationTime = $old; $hid.Attributes = 'Directory, Hidden'
}
function Test-Tree([string]$at) {
    if (!(Test-Path "$at\link") -or !(Test-Path "$at\ro")) { return $false }
    $hid = Get-Item "$at\hid" -Force
    (Get-Content "$at\a.txt", "$at\hid\in\x.txt") -join ',' -eq 'a,x' -and (Get-Item "$at\link").LinkType -eq 'Junction' -and (Get-Content "$at\link\kept.txt") -eq 'kept' -and
    ((Get-Item "$at\ro").Attributes -band 1) -and ($hid.Attributes -band 2) -and $hid.LastWriteTime -eq $old -and $hid.CreationTime -eq $old
}
New-Tree "$from\tree"; Set-Content "$from\loose.txt" 1
Start-App $from; Wait-For { (Get-Status) -like '2 items*' } | Out-Null; Select-All
Open-Tool 9; Fill @($to); Start-Tool; Check-Note 'a folder moves as a whole' '1 folder and 1 of 1 file moved'; Close-Tool
Check 'with its links, attributes and dates' ((Test-Tree "$to\tree") -and !(Get-ChildItem $from -Force))
# The folder exists there already, so its contents are merged one by one.
New-Tree "$from\tree"; New-Item -ItemType Directory "$box\merge\tree" | Out-Null
Send 4; Wait-For { (Get-Status) -like '1 item*' } | Out-Null; Select-All
Open-Tool 9; Fill @("$box\merge"); Start-Tool; Check-Note 'a folder merges into one that exists' '2 of 2 files moved'; Close-Tool
Check 'with its links, attributes and dates too' ((Test-Tree "$box\merge\tree") -and !(Get-ChildItem $from -Force))
Check 'and nothing behind the link was touched' ((Get-Content "$real\kept.txt") -eq 'kept')
# Another volume to Windows, so folders are made anew and the old ones removed.
$share = "\\localhost\$($box[0])`$$($box.Substring(2))"
if (Test-Path $share) {
    New-Item -ItemType Directory "$box\far" | Out-Null; New-Tree "$from\tree"; [IO.Directory]::Delete("$from\tree\link")
    Send 4; Wait-For { (Get-Status) -like '1 item*' } | Out-Null; Select-All
    Open-Tool 9; Fill @("$share\far"); Start-Tool; Check-Note 'a folder moves to another volume' '2 of 2 files moved'; Close-Tool
    $hid = Get-Item "$box\far\tree\hid" -Force
    Check 'with its attributes and dates' (((Get-Item "$box\far\tree\ro").Attributes -band 1) -and ($hid.Attributes -band 2) -and $hid.LastWriteTime -eq $old -and $hid.CreationTime -eq $old -and !(Get-ChildItem $from -Force))
} else { 'skip  no administrative share here, so a move to another volume was not tested' }
$letter = 'NMLKJIHG'.ToCharArray() | Where-Object { !(Test-Path "${_}:\") } | Select-Object -First 1; subst "${letter}:" $from
try {
    New-Item -ItemType Directory "$from\empty\inner" | Out-Null; Send 4; Wait-For { (Get-Status) -like '1 item*' } | Out-Null; Select-All
    Open-Tool 9; Fill @("${letter}:\"); Start-Tool; Close-Tool
    Check 'an empty folder survives a move onto itself' (Test-Path "$from\empty\inner")
} finally { subst "${letter}:" /d }

# A broken archive among good ones.
$z = "$box\zips"; New-Item -ItemType Directory $z | Out-Null; Add-Type -AssemblyName System.IO.Compression.FileSystem
[IO.File]::WriteAllText("$z\a-broken.zip", 'this is not an archive'); [IO.Compression.ZipFile]::CreateFromDirectory($real, "$z\b-good.zip")
Go $z; Wait-For { (Get-Status) -like '2 items*' } | Out-Null; Select-All
Open-Tool 7; Fill @("$box\unz", 2); Start-Tool; Check-Note 'a broken archive is counted when testing' '1 item tested, 1 problem'; Check 'and listed' ((Rows) -eq 1)
Fill @("$box\unz", 1); Start-Tool; Check-Note 'and when listing' '1 item, *1 problem'
Fill @("$box\unz", 0); Start-Tool; Check-Note 'and when extracting' "1 item extracted to $box\unz, 1 problem"; Close-Tool
Check 'the good one is extracted' ((Get-Content "$box\unz\b-good\kept.txt") -eq 'kept')

# $ is the end of a line, whichever way the file ends its lines.
$t = "$box\text"; New-Item -ItemType Directory $t | Out-Null; [IO.File]::WriteAllText("$t\win.txt", "one`r`nbeta 42`r`nend"); [IO.File]::WriteAllText("$t\unix.txt", "one`nbeta 42`nend")
Go $t; Open-Tool 3; Fill @($t, '.*', '42$'); Start-Tool; Check-Note '$ finds the end of a line in both kinds of text file' '2 found*'
# A file that is only in the cloud: reading it would download it.
Set-Content "$t\cloud.txt" 'beta 42'; Set-Content "$t\local.txt" 'beta 42'; [IO.File]::SetAttributes("$t\cloud.txt", 'Offline')
Fill @($t, '^cloud', '42'); Start-Tool; Check-Note 'searching text leaves cloud files alone' '0 found*'; Check 'and says so' ((Rows) -eq 1); Close-Tool
Open-Tool 1; Fill @($t); Start-Tool; Check-Note 'so does the search for duplicates' '0 sets*'; Close-Tool
Open-Tool 4; Fill @("$t\cloud.txt", "$t\local.txt"); Start-Tool; Check-Note 'and Compare' '*only in the cloud*'
New-Item -ItemType Directory "$box\text2" | Out-Null; Set-Content "$box\text2\cloud.txt" 'beta 42'; Fill @($t, "$box\text2"); Start-Tool; Check-Note 'also between folders' '0 files the same, 3 differences, 1 only in the cloud*'; Close-Tool
Go $box; Go $t; Wait-For { (Get-Status) -like '4 items*' } | Out-Null; Select-All; Open-Tool 0; Wait-Tool; Check-Note 'and the hashes' '3 files hashed'; Close-Tool

# Undo after a batch rename must not bring back an older deletion.
$u = "$box\undo"; New-Item -ItemType Directory $u | Out-Null; Set-Content "$u\gone.txt" 1; Go $u; Wait-For { (Get-Status) -like '1 item*' } | Out-Null
Select-All; Send 19; Wait-For { !(Test-Path "$u\gone.txt") } | Out-Null; Start-Sleep -Milliseconds 800; Set-Content "$u\old.txt" 2; Send 4; Wait-For { (Get-Status) -like '1 item*' } | Out-Null; Select-All
Open-Tool 5; Fill @('old', 'new', 1); Start-Tool; Check-Note 'a batch rename promises no undo' '1 file renamed'; Close-Tool
Send 22; Start-Sleep -Milliseconds 1500; Check 'undo leaves the older deletion alone' (!(Test-Path "$u\gone.txt"))
Check 'exits cleanly' (Stop-App)
