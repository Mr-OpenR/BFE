# Long paths, denied folders, locked files, damaged archives and two transfers at once.
$from = "$box\from"; $to = "$box\to"; $two = "$box\two"; New-Item -ItemType Directory $from, $to, $two, "$box\zip" | Out-Null
$deep = "\\?\$from"; 1..8 | ForEach-Object { $deep += '\' + ("level$_" * 7) }; [IO.Directory]::CreateDirectory($deep) | Out-Null
[IO.File]::WriteAllText("$deep\end.txt", 'reached'); $tail = $deep.Substring("\\?\$from".Length) + '\end.txt'
Start-App $from; Wait-For { (Get-Status) -like '1 item*' } | Out-Null; Select-All
Open-Tool 8; Fill @($to); Start-Tool; Check-Note "copies a path of $($deep.Length) characters" '1 of 1 file copied'; Close-Tool
Check 'the deep file is whole' ([IO.File]::Exists("\\?\$to$tail") -and [IO.File]::ReadAllText("\\?\$to$tail") -eq 'reached')
Open-Tool 3; Fill @($from, '^end', ''); Start-Tool; Check-Note 'regex search reaches it' '1 found*'; Close-Tool
Go $two; [IO.Directory]::Delete("\\?\$from", $true); [IO.Directory]::Delete("\\?\$to", $true); New-Item -ItemType Directory $from, $to | Out-Null

# One locked file must not stop the others.
Set-Content "$from\a.txt" 'a'; Set-Content "$from\b.txt" 'b'; $lock = [IO.File]::Open("$from\a.txt", 'Open', 'Read', 'None')
Go $from; Send 4; Wait-For { (Get-Status) -like '2 items*' } | Out-Null; Select-All
Open-Tool 9; Fill @($to); Start-Tool; Check-Note 'a locked file is reported' '1 of 2 files moved, 1 failed'; Close-Tool; $lock.Close()
Check 'the locked file stays and the other one moved' ((Get-Content "$from\a.txt") -eq 'a' -and (Get-Content "$to\b.txt") -eq 'b' -and @(Get-ChildItem $to).Count -eq 1)

# A folder this user may not read.
$shut = "$box\shut"; New-Item -ItemType Directory "$shut\in" | Out-Null; Set-Content "$shut\in\x.txt" 1; $me = "*$([Security.Principal.WindowsIdentity]::GetCurrent().User.Value)"
icacls "$shut\in" /deny "${me}:(RD)" | Out-Null
try {
    Go $shut; Select-All; Open-Tool 2; Fill @($shut); Start-Tool; Check-Note 'a denied folder is counted, not hidden' '*1 folder*'; Close-Tool
    Open-Tool 8; Fill @($to); Start-Tool; Check-Note 'copying a denied folder reports it' '*failed*'; Close-Tool
} finally { icacls "$shut\in" /remove:d $me | Out-Null }

# A damaged archive.
$r = New-Object Random 1; $noise = New-Object byte[] 200000; $r.NextBytes($noise); [IO.File]::WriteAllBytes("$from\noise.bin", $noise)
Add-Type -AssemblyName System.IO.Compression.FileSystem; [IO.Compression.ZipFile]::CreateFromDirectory($from, "$box\zip\bad.zip")
$z = [IO.File]::ReadAllBytes("$box\zip\bad.zip"); for ($i = 90000; $i -lt 90100; $i++) { $z[$i] = $z[$i] -bxor 255 }; [IO.File]::WriteAllBytes("$box\zip\bad.zip", $z)
Go "$box\zip"; Select-All; Open-Tool 7; Fill @("$box\unzipped", 2); Start-Tool; Check-Note 'Test finds the damage' '1 item tested, 1 problem'
Fill @("$box\unzipped", 0); Start-Tool; Check 'a damaged file is not left behind' (!(Test-Path "$box\unzipped\noise.bin") -and !(Get-ChildItem "$box\unzipped" -Recurse -Filter *.bfe-part)); Close-Tool

# Every other archive format: written by BFE, then read back by it.
New-Item -ItemType Directory "$box\fmt", "$box\made" | Out-Null; foreach ($x in '7z', 'tar', 'tar.gz', 'tar.bz2', 'tar.xz') {
    Go $from; Select-All; Open-Tool 6; Fill @("$box\made\x.$x"); Start-Tool; $made = Note; Close-Tool
    if ($x -in 'tar.bz2', 'tar.xz' -and $made -eq 'No archive was created: this version of Windows cannot create this type of archive') { continue } # ui_tools checks this
    New-Item -ItemType Directory "$box\fmt\$x" | Out-Null; Move-Item "$box\made\x.$x" "$box\fmt\$x"
    Go "$box\fmt\$x"; Select-All; Open-Tool 7; Fill @("$box\out\$x", 0); Start-Tool; Close-Tool
    Check "$x comes back whole" ((Get-FileHash "$box\out\$x\noise.bin" -ErrorAction SilentlyContinue).Hash -eq (Get-FileHash "$from\noise.bin").Hash -and (Get-Content "$box\out\$x\a.txt" -ErrorAction SilentlyContinue) -eq 'a')
}

# Two copies at the same time, each from its own window of the same program.
$fs = [IO.File]::Create("$from\big.bin"); $fs.SetLength(1GB); $fs.Close(); New-Item -ItemType Directory "$box\t1", "$box\t2" | Out-Null
Go $from; Send 4; Wait-For { (Get-Status) -like '3 items*' } | Out-Null; Select-All
Open-Tool 8; Fill @("$box\t1"); $first = $tool; [Win]::PostMessage($first, 0x111, 1, 0) | Out-Null
Send 88; Wait-For { $script:tool = [Win]::Tool($proc.Id); $tool -ne $first -and [Win]::IsWindowVisible($tool) } | Out-Null; Start-Sleep -Milliseconds 100
Fill @("$box\t2"); Start-Tool; Check-Note 'a second transfer runs beside the first' '3 of 3 files copied'
$tool = $first; Wait-Tool; Check-Note 'and the first one finishes too' '3 of 3 files copied'
Check 'both copies are complete' ((Get-Item "$box\t1\big.bin").Length -eq 1GB -and (Get-Item "$box\t2\big.bin").Length -eq 1GB)
while (($t = [Win]::Tool($proc.Id)) -ne [IntPtr]::Zero) { [Win]::PostMessage($t, 0x10, 0, 0) | Out-Null; Start-Sleep -Milliseconds 100 }
Check 'exits cleanly' (Stop-App)
