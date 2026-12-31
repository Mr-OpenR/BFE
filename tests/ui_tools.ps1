$uni = -join [char[]](0x0645, 0x0644, 0x0641)
$src = "$box\src"; $dst = "$box\dst"
New-Item -ItemType Directory $src, $dst, "$src\sub", "$src\sub\deep", "$src\empty" | Out-Null
$big = New-Object byte[] 3000000; (New-Object Random 7).NextBytes($big)
[IO.File]::WriteAllBytes("$src\big.bin", $big); [IO.File]::WriteAllBytes("$src\sub\copy.bin", $big)
Set-Content "$src\one.txt" "alpha`r`nbeta 42`r`ngamma"; Set-Content "$src\sub\deep\$uni.txt" 'hello'
function Same-Tree([string]$a, [string]$b) {
    $l = { param($r) Get-ChildItem -LiteralPath $r -Recurse | ForEach-Object { $_.FullName.Substring($r.Length) + ':' + $(if ($_.PSIsContainer) { 'd' } else { (Get-FileHash -LiteralPath $_.FullName).Hash }) } | Sort-Object }
    ((& $l $a) -join '|') -eq ((& $l $b) -join '|')
}
Start-App $src; Wait-For { (Get-Status) -like '4 items*' } | Out-Null
Select-All
Open-Tool 0; Wait-Tool; Check-Note 'hashes' '2 files hashed'; Check 'hash rows' ((Rows) -eq 8); Shot 'hash' $tool; Close-Tool
Open-Tool 1; Start-Tool; Check-Note 'duplicates' '1 set of duplicates*'; Close-Tool
Open-Tool 2; Wait-Tool; Check-Note 'folder sizes' '*in 4 files'; Shot 'sizes' $tool; Close-Tool
Open-Tool 3; Fill @($null, '^o.*\.txt$', 'beta \d+'); Start-Tool; Check-Note 'regex search in names and text' '1 found*'; Shot 'find' $tool
Fill @($null, '(', ''); Start-Tool; Check-Note 'a bad pattern is explained' '*not valid*'; Close-Tool
Open-Tool 10; Wait-Tool; Check-Note 'drives' '* drives'; Shot 'drives' $tool; Close-Tool
Open-Tool 8; Fill @($dst); Start-Tool; Check-Note 'copy' '4 of 4 files copied'; Shot 'copy' $tool
Check 'copied tree is identical' (Same-Tree $src $dst)
Fill @($null, 1); Start-Tool; Check-Note 'copy again skips' '0 of 4 files copied, 4 skipped'
Fill @($null, 0); Start-Tool; Check 'copy again renames' (Test-Path "$dst\one (2).txt")
Set-Content "$dst\one.txt" 'old'; Fill @($null, 2); Start-Tool; Check 'copy again replaces' ((Get-Content "$dst\one.txt")[1] -eq 'beta 42')
Check 'no temporary files are left' (!(Get-ChildItem $dst -Recurse -Filter *.bfe-part))
Fill @("$src\sub"); Start-Tool; Check-Note 'a folder cannot go inside itself' '*inside itself'; Close-Tool
$cannot = @() # Older versions of Windows have no bzip2 or xz.
foreach ($ext in 'zip', '7z', 'tar', 'tar.gz', 'tar.bz2', 'tar.xz') {
    $arc = "$box\$uni.$ext"
    Open-Tool 6; Fill @($arc); Start-Tool; $made = Note; Close-Tool
    if ($ext -in 'tar.bz2', 'tar.xz' -and $made -eq 'No archive was created: this version of Windows cannot create this type of archive') { $cannot += $ext; Check "$ext is refused and leaves nothing" (!(Get-ChildItem $box -Filter "*.$ext*")); continue }
    Check "create $ext ($made)" (Test-Path -LiteralPath $arc)
}
Open-Tool 6; Fill @("$box\locked.zip", 'secret'); Start-Tool; Check-Note 'create encrypted zip' 'Created*'; Close-Tool
New-Item -ItemType Directory "$box\arcs" | Out-Null; Move-Item "$box\$uni.*", "$box\locked.zip" "$box\arcs"
Add-Type -AssemblyName System.IO.Compression
$fs = [IO.File]::Create("$box\evil.zip"); $z = New-Object IO.Compression.ZipArchive $fs, 'Create'
foreach ($n in '../escape.txt', 'C:/abs.txt', '/root.txt', 'ok.txt', 'a:stream', 'con.txt', 'sub/../../up.txt') { $w = New-Object IO.StreamWriter $z.CreateEntry($n).Open(); $w.Write('x'); $w.Dispose() }
$z.Dispose(); $fs.Dispose()
foreach ($ext in 'zip', '7z', 'tar', 'tar.gz', 'tar.bz2', 'tar.xz', 'locked') {
    if ($ext -in $cannot) { continue }
    $d1 = "$box\one-$ext"; New-Item -ItemType Directory $d1 | Out-Null
    if ($ext -eq 'locked') { Move-Item "$box\arcs\locked.zip" $d1 } else { Move-Item -LiteralPath "$box\arcs\$uni.$ext" $d1 }
    Go $d1; Select-All; Open-Tool 7
    if ($ext -eq 'locked') { Fill @("$box\bad", 0, $null, 'wrong'); Start-Tool; Check 'a wrong password extracts no file data' (!(Get-ChildItem "$box\bad" -Recurse -File -ErrorAction SilentlyContinue)) }
    Fill @("$box\out-$ext", 0, $null, 'secret'); Start-Tool; $n = Note
    Check "extract $ext ($n)" (Same-Tree $src "$box\out-$ext")
    Fill @($null, 2); Start-Tool; Check-Note "test $ext" '*items tested, no problems'
    if ($ext -eq 'zip') { Set-Content (Get-ChildItem $d1 -File | Select-Object -First 1).FullName -Stream Zone.Identifier "[ZoneTransfer]`r`nZoneId=3"
        Fill @("$box\out-marked", 0); Start-Tool; $m = @(Get-ChildItem "$box\out-marked" -Recurse -File); Check 'files from an internet archive keep the mark' ($m.Count -gt 0 -and !($m | Where-Object { !((Get-Content $_.FullName -Stream Zone.Identifier -ErrorAction SilentlyContinue) -match 'ZoneId=3') }))
        Fill @($null, 1, '*.txt'); Start-Tool; Check-Note 'list only matching items' '2 items*'; Shot 'unpack' $tool }
    Close-Tool
}
New-Item -ItemType Directory "$box\evil" | Out-Null; Move-Item "$box\evil.zip" "$box\evil"
Go "$box\evil"; Select-All; Open-Tool 7; Fill @("$box\out-evil\in"); Start-Tool; Check-Note 'unsafe names are left out' '1 item extracted*6 problems'; Close-Tool
Check 'nothing escapes the destination' ((Get-ChildItem "$box\out-evil" -Recurse -File).Name -eq 'ok.txt' -and !(Test-Path "$box\escape.txt") -and !(Test-Path "$box\out-evil\up.txt"))
# Programs named like the ones libarchive runs for formats it lacks, in the first folder Windows searches. None may run.
Add-Type 'public static class Fake { public static void Main() { System.IO.File.WriteAllText(System.Reflection.Assembly.GetExecutingAssembly().Location + ".ran", ""); } }' -OutputAssembly "$app\lzop.exe" -OutputType ConsoleApplication
Copy-Item "$app\lzop.exe" "$app\bzip2.exe"; Copy-Item "$app\lzop.exe" "$app\xz.exe"
& "$app\lzop.exe" | Out-Null; Check 'the planted program works' (Test-Path "$app\lzop.exe.ran"); Remove-Item "$app\*.ran"
New-Item -ItemType Directory "$box\planted" | Out-Null
$starts = @{ 'a.tar.bz2' = 0x42, 0x5A, 0x68, 0x39, 0x31, 0x41, 0x59, 0x26, 0x53, 0x59; 'a.tar.xz' = 0xFD, 0x37, 0x7A, 0x58, 0x5A, 0; 'a.tar.lzo' = 0x89, 0x4C, 0x5A, 0x4F, 0, 0x0D, 0x0A, 0x1A, 0x0A }
foreach ($n in $starts.Keys) { [IO.File]::WriteAllBytes("$box\planted\$n", [byte[]]($starts[$n] + @(0) * 600)) }
Go "$box\planted"; Select-All; Open-Tool 7; Fill @("$box\out-planted", 0); Start-Tool; Check-Note 'damaged and unsupported archives are refused' '0 items extracted*3 problems'; Close-Tool
Check 'no outside program is run for an archive' (!(Test-Path "$app\*.ran"))
Go "$box\out-zip"; Select-All
Open-Tool 4; Fill @($src, "$box\out-7z"); Start-Tool; Check-Note 'equal folders compare equal' '4 files the same, 0 differences'
Set-Content "$box\out-7z\one.txt" "alpha`r`nbeta 43`r`ngamma"; Set-Content "$box\out-7z\new.txt" 'n'; Start-Tool; Check-Note 'folder differences' '3 files the same, 2 differences'
Fill @("$src\one.txt", "$box\out-7z\one.txt"); Start-Tool; Check-Note 'file differences' '*2 changed lines'; Shot 'compare' $tool; Close-Tool
Open-Tool 9; $mv = "$box\moved"; New-Item -ItemType Directory $mv | Out-Null; Fill @($mv); Start-Tool; Check-Note 'move' '2 folders and 2 of 2 files moved'; Close-Tool
Check 'moved tree is complete and the source empty' ((Same-Tree $src $mv) -and !(Get-ChildItem "$box\out-zip"))
$rn = "$box\ren"; New-Item -ItemType Directory $rn | Out-Null; 1..3 | ForEach-Object { Set-Content "$rn\IMG $_.jpg" $_ }
Go $rn; Select-All; Open-Tool 5; Fill @('IMG (\d)', 'photo-${1}'); Start-Tool; Check-Note 'rename preview changes nothing' '3 files would*'
Check 'files keep their names in a preview' (Test-Path "$rn\IMG 1.jpg"); Shot 'rename' $tool
Fill @('.+', 'same', 1); Start-Tool; Check-Note 'colliding names are refused' '*nothing was renamed'
Fill @('IMG (\d)', 'photo-${1}', 1); Start-Tool; Check-Note 'batch rename' '3 files renamed*'; Close-Tool
Check 'renamed on disk' ((Get-ChildItem $rn).Name -join ',' -eq 'photo-1.jpg,photo-2.jpg,photo-3.jpg')
Open-Tool 11; Wait-Tool; Check-Note 'activity history' '* operations, newest first'; Shot 'log' $tool; Close-Tool
Check 'still running' (!$proc.HasExited)
Check 'exits cleanly' (Stop-App)
