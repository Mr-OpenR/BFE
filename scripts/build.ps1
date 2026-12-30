# Builds BFE.exe. With -Package it also makes the setup program, portable ZIP and checksums in dist/.
param([switch]$Package, [string]$Out = "$PSScriptRoot\..\dist")
$ErrorActionPreference = 'Stop'
$repo = (Resolve-Path "$PSScriptRoot\..").Path
Set-Location $repo
. "$PSScriptRoot\toolchain.ps1"
New-Item -ItemType Directory -Force $Out | Out-Null
$Out = (Resolve-Path -LiteralPath $Out).Path; $exe = "$Out\BFE.exe"
blood build bfe.main -o $exe
if ($LASTEXITCODE) { throw 'The build failed.' }
# Tells Windows to load this program's DLLs from System32 only, never from the folder it is in,
# such as Downloads. It is what the linker's /DEPENDENTLOADFLAG:0x800 does; Blood does not pass that on.
$pe = [IO.File]::ReadAllBytes($exe); $head = [BitConverter]::ToInt32($pe, 60); $opt = $head + 24
$rva = [BitConverter]::ToInt32($pe, $opt + 112 + 10 * 8); $done = $false
for ($i = 0; $i -lt [BitConverter]::ToUInt16($pe, $head + 6); $i++) {
    $sec = $opt + [BitConverter]::ToUInt16($pe, $head + 20) + 40 * $i; $va = [BitConverter]::ToInt32($pe, $sec + 12)
    if ($rva -ge $va -and $rva -lt $va + [BitConverter]::ToInt32($pe, $sec + 16)) {
        $at = $rva - $va + [BitConverter]::ToInt32($pe, $sec + 20)
        if ([BitConverter]::ToInt32($pe, $at) -ge 80) { $pe[$at + 78] = 0; $pe[$at + 79] = 8; $done = $true }
    }
}
if (!$done) { throw 'BFE.exe has no load configuration to set the DLL search rule in.' }
[IO.File]::WriteAllBytes($exe, $pe)
# Licence texts travel inside the program: text, 8-digit length, marker. See src/setup.blood.
$text = [IO.File]::ReadAllBytes("$repo\LICENSE") + [Text.Encoding]::UTF8.GetBytes("`n`n") + [IO.File]::ReadAllBytes("$repo\THIRD-PARTY-NOTICES.md")
$fs = [IO.File]::Open($exe, 'Append'); $fs.Write($text, 0, $text.Length)
$tail = [Text.Encoding]::ASCII.GetBytes($text.Length.ToString('D8') + 'BFELICN1'); $fs.Write($tail, 0, $tail.Length); $fs.Close()
if (!$Package) { "built $exe"; return }
$version = [regex]::Match((Get-Content package.blood -Raw), 'version: "([^"]+)"').Groups[1].Value
foreach ($f in 'src\setup.blood', 'src\prefs.blood', 'CHANGELOG.md') { if ((Get-Content $f -Raw) -notmatch [regex]::Escape($version)) { throw "$f does not mention version $version." } }
Copy-Item $exe "$Out\MRS-File-Explorer-Setup.exe" -Force
# Emptied first: a BFE that was run from here has left its settings and history beside it.
if (Test-Path "$Out\stage\BFE") { Remove-Item -LiteralPath "$Out\stage\BFE" -Recurse -Force }
$stage = New-Item -ItemType Directory -Force "$Out\stage\BFE"
Copy-Item $exe "$stage\BFE.exe" -Force; [IO.File]::WriteAllBytes("$stage\LICENSES.txt", $text)
Set-Content "$stage\portable" 'This file makes BFE keep its settings in the data folder beside it.'
$zip = "$Out\MRS-File-Explorer-$version-portable.zip"
# Windows' own tar writes the "/" that the ZIP format asks for; Compress-Archive here writes "\".
& "$env:SystemRoot\System32\tar.exe" -a -cf $zip -C (Split-Path $stage) (Split-Path $stage -Leaf)
if ($LASTEXITCODE) { throw 'The portable ZIP could not be made.' }
$sums = Get-FileHash "$Out\MRS-File-Explorer-Setup.exe", $zip -Algorithm SHA256 | ForEach-Object { "$($_.Hash.ToLower())  $(Split-Path $_.Path -Leaf)`n" }
[IO.File]::WriteAllText("$Out\SHA256SUMS.txt", -join $sums) # "\n" line ends, for sha256sum
Get-Content "$Out\SHA256SUMS.txt"
