New-Item -ItemType Directory "$box\pv\jpg", "$box\pv\txt" | Out-Null; Set-Content "$box\pv\txt\sample.txt" 'text'
$bmp = New-Object Drawing.Bitmap 32, 32; $bmp.Save("$box\pv\jpg\sample.jpg", [Drawing.Imaging.ImageFormat]::Jpeg); $bmp.Dispose()
Start-App $box; Wait-For { (Title) -eq 'box - BFE' } | Out-Null
# Tags, dates and links
Go "$box\pv\jpg"; Select-All
Open-Tool 12; Fill @('red; blue'); Start-Tool; Check-Note 'tag a photo' '1 of 1 file changed'; Fill @('', 3); Start-Tool; Check-Note 'show tags' '1 file'; Shot 'tags' $tool; Close-Tool
$sh = New-Object -ComObject Shell.Application; $it = $sh.NameSpace("$box\pv\jpg").ParseName('sample.jpg')
Check 'Windows itself sees the tags' (Wait-For { ($it.ExtendedProperty('System.Keywords') -join ',') -eq 'red,blue' })
Go "$box\pv\txt"; Select-All
Open-Tool 12; Fill @('red'); Start-Tool; Check-Note 'a file that cannot hold tags is reported' '0 of 1*'; Close-Tool
Open-Tool 14; Fill @('2020-02-03 04:05', '', 1); Start-Tool; Check-Note 'dates and attributes' '1 of 1 changed'
$i = Get-Item "$box\pv\txt\sample.txt"; Check 'the date and read-only flag are set' ($i.LastWriteTime -eq [datetime]'2020-02-03 04:05' -and $i.IsReadOnly)
Fill @('nonsense', '', 2); Start-Tool; Check-Note 'a bad date is refused' 'Write dates*'; Fill @('', '', 2); Start-Tool; Close-Tool
$ln = "$box\links"; New-Item -ItemType Directory $ln | Out-Null
Open-Tool 13; Fill @($ln, 2); Start-Tool; Check-Note 'hard link' '1 of 1 links created'; Close-Tool
Go "$box\pv"; Select-All; Open-Tool 13; Fill @($ln, 1); Start-Tool; Check-Note 'junctions' '2 of 2 links created'; Close-Tool
Check 'a junction leads to its target' ((Get-Item "$ln\jpg").LinkType -eq 'Junction' -and (Test-Path "$ln\jpg\sample.jpg"))
# A walk must not follow links.
Go $box
Open-Tool 2; Fill @($ln); Start-Tool; Check-Note 'folder sizes do not follow junctions' '6 bytes in *'; Close-Tool
Get-ChildItem $ln -Directory | ForEach-Object { [IO.Directory]::Delete($_.FullName) }
Check 'exits cleanly' (Stop-App)
