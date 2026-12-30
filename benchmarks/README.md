# Benchmarks

`bench.ps1` opens the same folder in BFE and in Windows Explorer and measures the time until

- **Window:** a window for that folder exists.
- **Listed:** the status bar shows the full number of items.

Times are in milliseconds, and the median of all runs. The folders hold empty files in one level.

| Files | Program | Runs | Window | Listed | Listed, fastest to slowest | BFE's private memory |
|---:|---|---:|---:|---:|---|---:|
| 10,000 | BFE | 5 | 293 | **438** | 422-475 | 21 MB |
| 10,000 | Explorer | 5 | 536 | **1131** | 1001-1228 | |
| 100,000 | BFE | 5 | 279 | **447** | 444-461 | 45 MB |
| 100,000 | Explorer | 5 | 624 | **1392** | 1374-1544 | |
| 1,000,000 | BFE | 2 | 569 | **1779, 1981** | | 271 MB |
| 1,000,000 | Explorer | 2 | 2110 | **4415, 4868** | | |

The million-file rows have two runs, so they show both results; their Window value is the slower run. They
come from an earlier build of 0.1.0 on the same day.

Measured on 30 December 2026: Intel Core i7-11700, 64 GB RAM, NVMe SSD, Windows 11 Pro build 26300,
Microsoft Defender on.

## What this does and does not show

- BFE starts a new process each time. Explorer opens a window in its running shell process, which should favour
  Explorer.
- Both programs list files with the same Windows code. The difference is in what else each window loads.
- One warm-up run per program is left out, so file system caches are warm.
- Explorer's memory is not compared, because one process holds the desktop, the taskbar and all windows.
- This is one PC and one task. It does not cover copying, searching, thumbnails, network folders or scrolling,
  and it does not show that BFE is faster in general.

## Run it

```powershell
powershell -ExecutionPolicy Bypass -File benchmarks\bench.ps1 -Exe dist\BFE.exe
powershell -ExecutionPolicy Bypass -File benchmarks\bench.ps1 -Exe dist\BFE.exe -Sizes 1000000 -Runs 2
```

The script creates its folders under `%TEMP%` and deletes them. The second command takes about ten minutes, most of it
creating files. Leave the PC alone meanwhile.
