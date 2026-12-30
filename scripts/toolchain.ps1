# Finds the compiler, linker libraries and Windows SDK. Run with "." from the project folder.
$want = [regex]::Match((Get-Content package.blood -Raw), 'toolchain: "([^"]+)"').Groups[1].Value
if (!(Get-Command blood -ErrorAction SilentlyContinue)) { throw "Blood $want is not installed. See docs/DEVELOPMENT.md." }
# Clang can pick a Visual Studio that has no C++ libraries, so point it at one that does.
$msvc = Get-ChildItem "$env:ProgramFiles\Microsoft Visual Studio\*\*\VC\Tools\MSVC\*", "${env:ProgramFiles(x86)}\Microsoft Visual Studio\*\*\VC\Tools\MSVC\*" -Directory -ErrorAction SilentlyContinue |
    Where-Object { (Test-Path "$($_.FullName)\lib\x64\msvcrt.lib") -and (Test-Path "$($_.FullName)\lib\x64\vcruntime.lib") } | Sort-Object { [version]$_.Name } | Select-Object -Last 1
$kit = "${env:ProgramFiles(x86)}\Windows Kits\10"
$sdk = Get-ChildItem "$kit\Lib\10.*" -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path "$($_.FullName)\um\x64\user32.lib" } | Sort-Object { [version]$_.Name } | Select-Object -Last 1
if (!$msvc -or !$sdk) { throw 'Install the "Desktop development with C++" workload of Visual Studio Build Tools (MSVC x64 and a Windows SDK).' }
$env:VCToolsInstallDir = "$($msvc.FullName)\"
$env:LIB = "$($msvc.FullName)\lib\x64;$($sdk.FullName)\ucrt\x64;$($sdk.FullName)\um\x64"
$env:INCLUDE = "$($msvc.FullName)\include;" + (('ucrt', 'um', 'shared' | ForEach-Object { "$kit\Include\$($sdk.Name)\$_" }) -join ';')
# Blood targets AVX2 processors by default; this runs on every 64-bit Windows 10 and 11 PC.
$env:BLOOD_CPU = 'x86-64'
