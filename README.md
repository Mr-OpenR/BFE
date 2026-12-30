# BFE

BFE is a file explorer for 64-bit Windows 10 and 11, written in [Blood](https://github.com/anomalyco/blood).
It has tabs, search, previews, archives, a transfer window and file tools in one 1.8 MB program.

The file list, menus, icons and file operations are Windows' own, hosted in BFE's window. So your
context-menu extensions, permissions, UAC prompts, Recycle Bin and network places work as they do in
Windows Explorer. BFE does not replace the Windows shell: Explorer stays installed and stays one
click away.

BFE sends no telemetry and makes no network connections of its own.

## Install

- **Setup:** run `MRS-File-Explorer-Setup.exe`. It installs for you only and needs no administrator rights.
- **Portable:** unpack `MRS-File-Explorer-<version>-portable.zip` and run `BFE.exe`. Settings stay in its folder.

See [Installation](docs/INSTALLATION.md) for upgrades, removal and silent installs.

## Documents

| | |
|---|---|
| [User guide](docs/USER_GUIDE.md) | Everything BFE does, and its shortcuts |
| [Feature matrix](docs/COMPATIBILITY.md) | What works, how it was tested, and what is missing |
| [Benchmarks](benchmarks/README.md) | Measured against Windows Explorer |
| [Architecture](docs/ARCHITECTURE.md) | How the code is laid out |
| [Windows integration](docs/WINDOWS_INTEGRATION.md) | Every Windows interface in use |
| [Security](docs/SECURITY.md) | How untrusted files are handled |
| [Development](docs/DEVELOPMENT.md) | Building, testing and releasing |

## Status

Version 0.1.0 has been tested on one Windows 11 PC. Blood itself is a pre-release language with
experimental Windows support. Read the [feature matrix](docs/COMPATIBILITY.md) before you rely on BFE.

## Licence

[MIT](LICENSE), copyright (c) 2026 Muhammad Rehan Saghir. See [third-party notices](THIRD-PARTY-NOTICES.md).
