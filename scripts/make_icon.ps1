# Draws assets/bfe.ico from scratch: an original folder mark, one PNG image per size.
Add-Type -AssemblyName System.Drawing
$out = Join-Path $PSScriptRoot '..\assets\bfe.ico'
$sizes = 16, 20, 24, 32, 48, 64, 256
$pngs = foreach ($s in $sizes) {
    $b = New-Object Drawing.Bitmap $s, $s
    $g = [Drawing.Graphics]::FromImage($b)
    $g.SmoothingMode = 'AntiAlias'
    $g.ScaleTransform($s / 64, $s / 64)
    $back = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 20, 108, 148))
    $front = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 56, 178, 214))
    $slip = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(255, 245, 250, 252))
    $g.FillPolygon($back, [Drawing.PointF[]]@('4,12', '24,12', '30,18', '60,18', '60,54', '4,54' | ForEach-Object { $x, $y = $_ -split ','; New-Object Drawing.PointF $x, $y }))
    $g.FillRectangle($slip, 11, 22, 42, 20)
    $g.FillPolygon($front, [Drawing.PointF[]]@('4,30', '26,30', '31,25', '60,25', '60,56', '4,56' | ForEach-Object { $x, $y = $_ -split ','; New-Object Drawing.PointF $x, $y }))
    $g.Dispose()
    $m = New-Object IO.MemoryStream
    $b.Save($m, [Drawing.Imaging.ImageFormat]::Png)
    , $m.ToArray()
}
$f = New-Object IO.MemoryStream
$w = New-Object IO.BinaryWriter $f
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]$sizes.Count)
$at = 6 + 16 * $sizes.Count
for ($i = 0; $i -lt $sizes.Count; $i++) {
    $d = [byte]($sizes[$i] % 256)
    $w.Write($d); $w.Write($d); $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]32)
    $w.Write([uint32]$pngs[$i].Length); $w.Write([uint32]$at)
    $at += $pngs[$i].Length
}
foreach ($p in $pngs) { $w.Write($p) }
[IO.File]::WriteAllBytes([IO.Path]::GetFullPath($out), $f.ToArray())
