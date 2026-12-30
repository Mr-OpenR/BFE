New-Item -ItemType Directory "$box\pv", "$box\z" | Out-Null; Set-Content "$box\z\a.txt" 1; $d = "$box\z"
Start-App $box; Wait-For { (Title) -eq 'box - BFE' } | Out-Null
# Previews: one file per folder, so Select all picks it.
Send 29
Add-Type -AssemblyName System.IO.Compression.FileSystem
$bmp = New-Object Drawing.Bitmap 320, 200; $g = [Drawing.Graphics]::FromImage($bmp); $g.Clear([Drawing.Color]::SteelBlue); $g.FillEllipse([Drawing.Brushes]::Gold, 60, 30, 140, 140); $g.Dispose()
$make = [ordered]@{
    png = { param($p) $bmp.Save($p) }; jpg = { param($p) $bmp.Save($p, [Drawing.Imaging.ImageFormat]::Jpeg) }; gif = { param($p) $bmp.Save($p, [Drawing.Imaging.ImageFormat]::Gif) }
    bmp = { param($p) $bmp.Save($p, [Drawing.Imaging.ImageFormat]::Bmp) }; tiff = { param($p) $bmp.Save($p, [Drawing.Imaging.ImageFormat]::Tiff) }
    txt = { param($p) Set-Content $p "line one`r`nline two" }; json = { param($p) Set-Content $p '{ "answer": 42 }' }; csv = { param($p) Set-Content $p "a,b`r`n1,2" }; md = { param($p) Set-Content $p "# Title`r`ntext" }
    xml = { param($p) Set-Content $p '<a><b>1</b></a>' }; html = { param($p) Set-Content $p '<h1>Hello</h1><script>document.body.innerHTML="SCRIPT RAN"</script>' }
    svg = { param($p) Set-Content $p '<svg xmlns="http://www.w3.org/2000/svg" width="200" height="200"><circle cx="100" cy="100" r="80" fill="teal"/></svg>' }
    zip = { param($p) [IO.Compression.ZipFile]::CreateFromDirectory($d, $p) }
    pdf = { param($p) $o = '%PDF-1.4', '1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj', '2 0 obj<</Type/Pages/Kids[3 0 R]/Count 1>>endobj', '3 0 obj<</Type/Page/Parent 2 0 R/MediaBox[0 0 300 200]/Contents 4 0 R/Resources<</Font<</F1 5 0 R>>>>>>endobj', "4 0 obj<</Length 44>>stream`nBT /F1 24 Tf 40 100 Td (PDF preview) Tj ET`nendstream endobj", '5 0 obj<</Type/Font/Subtype/Type1/BaseFont/Helvetica>>endobj', 'trailer<</Root 1 0 R>>'; [IO.File]::WriteAllText($p, ($o -join "`n")) }
    bad = { param($p) [IO.File]::WriteAllBytes(($p -replace 'bad$', 'png'), [byte[]](1..64)) }
}
$make.web = { param($p) Set-Content ($p -replace 'web$', 'html') '<h1>Hello</h1>'; Set-Content ($p -replace 'web$', 'html') -Stream Zone.Identifier "[ZoneTransfer]`r`nZoneId=3" }
$make.wav = { param($p) Copy-Item "$env:windir\Media\Alarm01.wav" $p }
$make.docx = { param($p) Write-Zip $p @{ '[Content_Types].xml' = '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Override PartName="/d.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/></Types>'
    '_rels/.rels' = '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="a" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="d.xml"/></Relationships>'
    'd.xml' = '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body><w:p><w:r><w:t>Word preview works</w:t></w:r></w:p></w:body></w:document>' } }
$make.xlsx = { param($p) Write-Zip $p @{ '[Content_Types].xml' = '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types"><Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Override PartName="/b.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/><Override PartName="/s.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/></Types>'
    '_rels/.rels' = '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="a" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="b.xml"/></Relationships>'
    'b.xml' = '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="S" sheetId="1" r:id="s"/></sheets></workbook>'
    '_rels/b.xml.rels' = '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships"><Relationship Id="s" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="s.xml"/></Relationships>'
    's.xml' = '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"><sheetData><row r="1"><c r="A1" t="inlineStr"><is><t>Excel preview works</t></is></c></row></sheetData></worksheet>' } }
function Write-Zip([string]$p, [hashtable]$parts) { $z = [IO.Compression.ZipFile]::Open($p, 'Create'); foreach ($n in $parts.Keys) { $w = New-Object IO.StreamWriter ($z.CreateEntry($n).Open()); $w.Write($parts[$n]); $w.Close() }; $z.Dispose() }
if (Get-Command ffmpeg -ErrorAction SilentlyContinue) {
    foreach ($x in 'mp4', 'mkv', 'avi', 'mp3', 'webp') { $make[$x] = { param($p) $in = if ($p -like '*.mp3') { '-f', 'lavfi', '-i', 'sine=d=1' } elseif ($p -like '*.webp') { '-f', 'lavfi', '-i', 'testsrc=d=1:r=1', '-frames:v', '1' } else { '-f', 'lavfi', '-i', 'testsrc=d=2:r=10', '-pix_fmt', 'yuv420p' }; ffmpeg -v quiet -y @in $p } }
}
foreach ($k in $make.Keys) {
    $f = "$box\pv\$k"; New-Item -ItemType Directory $f | Out-Null; & $make[$k] "$f\sample.$k"
    Go $f; Select-All; Start-Sleep -Milliseconds $(if ($k -in 'docx', 'xlsx') { 6000 } else { 900 }); Shot "pv-$k"
    Check "previewing $k keeps the window alive" (!$proc.HasExited -and (Get-Status) -like '1 item*selected*')
}
Check 'exits cleanly' (Stop-App)
