# Installs, upgrades and removes BFE for the current user, then checks that nothing is left.
# Refuses to run where BFE is already installed. Files go to a temporary profile folder; the
# Start menu shortcut and registry entries are the real ones, and are removed again.
param([Parameter(Mandatory)][string]$Setup, [string]$Zip = '')
$ErrorActionPreference = 'Stop'; $script:fails = 0
function Check([string]$name, [bool]$ok) { if ($ok) { "ok    $name" } else { $script:fails++; "FAIL  $name"; if (Test-Path "$root\err.txt") { Get-Content "$root\err.txt" -TotalCount 12 } } }
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\BFE'; $cls = 'HKCU:\Software\Classes'
$start = "$([Environment]::GetFolderPath('Programs'))\BFE.lnk"; $desk = "$([Environment]::GetFolderPath('Desktop'))\BFE.lnk"
if ((Test-Path $key) -or (Test-Path $start) -or (Test-Path $desk)) { throw 'BFE is already installed or has shortcuts here.' }
$root = Join-Path $env:TEMP ('bfe-inst-' + [guid]::NewGuid().ToString('N').Substring(0, 8)); New-Item -ItemType Directory "$root\Local", "$root\Roaming", "$root\Temp" | Out-Null
$was = $env:LOCALAPPDATA, $env:APPDATA, $env:TEMP
$env:LOCALAPPDATA = "$root\Local"; $env:APPDATA = "$root\Roaming"; $env:TEMP = "$root\Temp"
$dir = "$root\Local\Programs\BFE"
# What opens a folder by default, or nothing. A new Windows account does not have this key.
function Get-Action { $k = Get-Item "$cls\Directory\shell" -ErrorAction SilentlyContinue; if ($k) { $k.GetValue('') } }
function Run([string]$exe, [string]$arguments) { $p = Start-Process $exe $arguments -PassThru; $null = $p.Handle; if (!$p.WaitForExit(40000)) { $p.Kill(); return 'timeout' }; $p.ExitCode }
function Open-Bfe([string]$exe) { $p = Start-Process $exe -PassThru -RedirectStandardError "$root\err.txt"; $null = $p.Handle; $end = (Get-Date).AddSeconds(8); while ((Get-Date) -lt $end) { $p.Refresh(); if ($p.MainWindowHandle -ne 0) { break }; Start-Sleep -Milliseconds 100 }; Start-Sleep -Milliseconds 700; $p }
try {
    $before = Get-Action
    Check 'silent install' ((Run $Setup '--silent desktop=1 startup=1') -eq 0)
    Check 'program and licences in place' ((Test-Path "$dir\BFE.exe") -and (Get-Content "$dir\LICENSES.txt" -Raw) -match 'MIT License')
    Check 'shortcuts' ((Test-Path $start) -and (Test-Path $desk) -and (New-Object -ComObject WScript.Shell).CreateShortcut($start).TargetPath -eq "$dir\BFE.exe")
    $u = Get-ItemProperty $key; Check 'listed in Installed apps' ($u.DisplayName -eq 'BFE File Explorer' -and $u.InstallLocation -eq $dir -and $u.EstimatedSize -gt 500)
    Check 'folder menu added' ((Get-Item "$cls\Directory\shell\BFE\command").GetValue('') -eq "`"$dir\BFE.exe`" `"%1`"")
    Check 'default action untouched' ((Get-Action) -eq $before)
    $p = Open-Bfe "$dir\BFE.exe"; Check 'installed program starts' ($p.MainWindowHandle -ne 0)
    # Upgrade while it is running, with settings already there.
    Check 'upgrade closes BFE and succeeds' ((Run $Setup '--silent') -eq 0 -and $p.WaitForExit(1000))
    Check "the closed copy ended normally ($($p.ExitCode))" ($p.ExitCode -eq 0)
    Check 'upgrade keeps the chosen options' ((Test-Path $desk) -and !(Test-Path "$dir\BFE.exe.new"))
    Check 'upgrade keeps settings' (Test-Path "$root\Roaming\BFE\settings.json")
    Check 'opening folders by default can be chosen' ((Run $Setup '--silent default=1') -eq 0 -and (Get-Item "$cls\Directory\shell").GetValue('') -eq 'BFE')
    Check 'silent uninstall' ((Run "$dir\BFE.exe" '--uninstall --silent') -eq 0)
    Check 'program folder, shortcuts and entries are gone' (!(Test-Path $dir) -and !(Test-Path $start) -and !(Test-Path $desk) -and !(Test-Path $key))
    Check 'folder menus are as before' (!(Test-Path "$cls\Directory\shell\BFE") -and !(Test-Path "$cls\Drive\shell\BFE") -and !(Test-Path "$cls\Directory\Background\shell\BFE") -and (Get-Action) -eq $before)
    Check 'sign-in entry is gone' (!(Get-ItemProperty HKCU:\Software\Microsoft\Windows\CurrentVersion\Run).BFE)
    Check 'settings are kept unless asked' (Test-Path "$root\Roaming\BFE\settings.json")
    Check 'reinstall, then remove with settings' ((Run $Setup '--silent') -eq 0 -and (Run "$dir\BFE.exe" '--uninstall --silent --remove-settings') -eq 0 -and !(Test-Path "$root\Roaming\BFE"))
    if ($Zip) {
        Expand-Archive $Zip "$root\zip"; $p = Open-Bfe "$root\zip\BFE\BFE.exe"; $p.CloseMainWindow() | Out-Null; Check 'portable edition starts and closes' ($p.WaitForExit(15000) -and $p.ExitCode -eq 0)
        Check 'portable edition keeps its settings beside it' ((Test-Path "$root\zip\BFE\data\settings.json") -and !(Test-Path "$root\Roaming\BFE") -and !(Test-Path $key))
        Check 'portable edition refuses to uninstall' ((Run "$root\zip\BFE\BFE.exe" '--uninstall --silent') -eq 1 -and (Test-Path "$root\zip\BFE\BFE.exe"))
    }
} finally {
    $env:LOCALAPPDATA, $env:APPDATA, $env:TEMP = $was
    Get-Process BFE, MRS-File-Explorer-Setup -ErrorAction SilentlyContinue | Where-Object { $_.Path -like "$root*" } | Stop-Process -Force
    Start-Sleep -Milliseconds 300; Remove-Item -LiteralPath $root -Recurse -Force -ErrorAction SilentlyContinue
}
"failures: $fails"; exit $fails
