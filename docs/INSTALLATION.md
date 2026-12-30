# Installation

BFE needs 64-bit Windows 10 or 11 on an Intel or AMD processor. Nothing else has to be installed.

## Setup program

Run `MRS-File-Explorer-Setup.exe`, choose the options and select **Install**. BFE goes to
`%LOCALAPPDATA%\Programs\BFE`, for your account only.

| Option | Default |
|---|---|
| Add a desktop shortcut | Off |
| Add "Open in BFE" to folder menus | On |
| Start BFE when I sign in | Off |
| Open folders in BFE by default | Off |

You can change the last three later in **Settings**. "By default" means that double-clicking a folder,
for example on the desktop, opens BFE. Turning it off, or uninstalling, restores what was there before.
`Win+E` and the taskbar's Explorer button always open Windows Explorer.

The files are not signed with a certificate, so SmartScreen may warn you. Compare the file with
`SHA256SUMS.txt`:

```powershell
Get-FileHash .\MRS-File-Explorer-Setup.exe
```

## Upgrade

Run the new setup program. It closes BFE, replaces the program in one step, and keeps your settings and
choices. If a copy is still running, BFE asks before it closes, and setup waits up to 15 seconds.

## Uninstall

Use **Windows Settings > Apps > Installed apps > BFE File Explorer**. It removes the program, shortcuts
and registry entries, and asks whether to delete your settings too. A running program cannot delete
itself, so BFE.exe is moved to your temporary folder as `bfe-removed-<number>.exe`; you can delete it.

## Portable edition

Unpack the ZIP anywhere you can write and run `BFE.exe`. The file named `portable` beside it makes BFE
keep settings in the `data` folder there. It writes to the registry only if you turn on a Windows
integration option in Settings; turn that off again before you delete the folder.

## Silent use

```powershell
.\MRS-File-Explorer-Setup.exe --silent desktop=1 menus=1 startup=0 default=0
& "$env:LOCALAPPDATA\Programs\BFE\BFE.exe" --uninstall --silent
```

An option you leave out keeps its current value. Add `--remove-settings` to the second command to
delete the settings as well. The exit code is 0 on success.

There is no MSI. Building one needs WiX or a similar tool, and the silent setup covers scripted installs.
