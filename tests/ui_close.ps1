# Closing BFE while work is running: its own tasks ask first, Windows' copies are finished.
$src = "$box\src"; $dst = "$box\dst"; New-Item -ItemType Directory $src, $dst | Out-Null
$size = 6GB; $fs = [IO.File]::Create("$src\big.bin"); $fs.SetLength($size); $fs.Position = $size - 5; $fs.Write([Text.Encoding]::ASCII.GetBytes('tail!'), 0, 5); $fs.Close()
function Test-Tail([string]$p) { $f = [IO.File]::Open($p, 'Open', 'Read', 'ReadWrite,Delete'); $f.Position = [math]::Max([long]0, $f.Length - 5); $b = New-Object byte[] 5; $f.Read($b, 0, 5) | Out-Null; $n = $f.Length; $f.Close(); $n -eq $size -and [Text.Encoding]::ASCII.GetString($b) -eq 'tail!' }
function Wait-Ask { Wait-For { $script:ask = [Win]::Ask($proc.Id); $script:ask -ne [IntPtr]::Zero } }
Start-App $src; Wait-For { (Title) -eq 'src - BFE' } | Out-Null; Wait-For { (Get-Status) -like '1 item*' } | Out-Null; Select-All
Open-Tool 8; Fill @($dst); [Win]::PostMessage($tool, 0x111, 1, 0) | Out-Null; Wait-For { Test-Path "$dst\*.bfe-part" } | Out-Null
[Win]::PostMessage($h, 0x10, 0, 0) | Out-Null
Check 'closing asks while a task runs' (Wait-Ask)
[Win]::PostMessage($ask, 0x111, 7, 0) | Out-Null; Wait-Tool; Check-Note 'No keeps the task running to its end' '1 of 1 file copied*'
Check 'that copy is whole' (Test-Tail "$dst\big.bin"); Close-Tool; Remove-Item "$dst\*"
Open-Tool 8; Fill @($dst); [Win]::PostMessage($tool, 0x111, 1, 0) | Out-Null; Wait-For { Test-Path "$dst\*.bfe-part" } | Out-Null
[Win]::PostMessage($h, 0x10, 0, 0) | Out-Null; Wait-Ask | Out-Null; [Win]::PostMessage($ask, 0x111, 6, 0) | Out-Null
Check 'Yes stops the task and closes' ($proc.WaitForExit(8000) -and $proc.ExitCode -eq 0)
Check 'no partial file is left and the source is whole' (!(Get-ChildItem $dst) -and (Test-Tail "$src\big.bin"))
Start-App $src; Wait-For { (Title) -eq 'src - BFE' } | Out-Null; Wait-For { (Get-Status) -like '1 item*' } | Out-Null; Select-All
Send 26; Check 'Duplicate starts' (Wait-For { @(Get-ChildItem $src).Count -eq 2 })
$early = try { !(Test-Tail (Get-ChildItem $src | Where-Object Name -ne 'big.bin').FullName) } catch { $true } # Windows locks the file while it copies
[Win]::PostMessage($h, 0x10, 0, 0) | Out-Null; $shut = Wait-For { [Win]::Top($proc.Id) -eq [IntPtr]::Zero }
Check "the window closes at once (copy still running: $early)" $shut
Check 'the process ends when Windows has finished the copy' ($proc.WaitForExit(40000) -and $proc.ExitCode -eq 0)
$copy = @(Get-ChildItem $src | Where-Object Name -ne 'big.bin'); Check 'the copy made by Windows is whole' ($copy.Count -eq 1 -and (Test-Tail $copy[0].FullName))
Start-App $box; Wait-For { (Title) -eq 'box - BFE' } | Out-Null; $clock = [Diagnostics.Stopwatch]::StartNew()
Check 'with nothing running it closes promptly' ((Stop-App) -and $clock.ElapsedMilliseconds -lt 4000)
# A start right after closing must open a window, not talk to the one on its way out.
$opened = 0; Start-App $box
foreach ($n in 1..8) { Wait-For { (Title) -eq 'box - BFE' } | Out-Null; $was = $proc; [Win]::PostMessage($h, 0x10, 0, 0) | Out-Null; Start-Sleep -Milliseconds (15 * $n); Start-App $box; if (Wait-For { [Win]::IsWindowVisible($h) -and !$proc.HasExited -and (Title) -eq 'box - BFE' }) { $opened++ }; $was.WaitForExit(40000) | Out-Null }
Check "starting again while closing opens a window ($opened of 8)" ($opened -eq 8 -and (Stop-App))
