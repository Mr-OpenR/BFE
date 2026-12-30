# Development

## Tools

- **Blood 0.0.27** for Windows: <https://github.com/anomalyco/blood/releases/tag/v0.0.27>. Check the
  SHA-256 in `.github/workflows/build.yml`.
- **Visual Studio Build Tools 2022** with "Desktop development with C++" and a Windows 10 or 11 SDK.
- **Clang 16 or newer** with `lld-link`, from LLVM or Visual Studio.

`scripts/toolchain.ps1` finds these. Python 3 is needed only for `scripts/sync_symbols.py`.

## Commands

```powershell
scripts\build.ps1             # dist\BFE.exe
scripts\build.ps1 -Package    # also setup, portable ZIP and checksums
scripts\check.ps1             # type check, lint, unit tests
scripts\test.ps1              # interface tests; -Groups core,tools for some
tests\install.ps1 -Setup dist\MRS-File-Explorer-Setup.exe -Zip dist\MRS-File-Explorer-0.1.0-portable.zip
benchmarks\bench.ps1 -Exe dist\BFE.exe
```

After you add an import to `src/os.blood`, run `python scripts\sync_symbols.py`.

## Tests

- `src/logic_tests.blood` covers rules that need no window.
- `tests/ui_*.ps1` drive the real program with window messages and check the result on disk. Each run
  works in a new folder under `%TEMP%`. Windows open and close while they run. They need about 15 GB free.
- The `clip` group runs through `tests/private.ps1`, in a window station with a clipboard of its own, so your
  clipboard is not touched.
- Tests that delete leave small files in the Recycle Bin, because that is what they test.
- `tests/install.ps1` and the `prefs` group change your own registry entries and put them back. The
  first refuses to run if BFE is installed.

## Blood notes

- Every integer, handle and pointer crosses as `u64`. Mask 32-bit results with `lo()`.
- A `std.hot` box traps when another thread uses it. Workers may use `tell`, `alert`, `set_text` and
  `PostMessage` only.
- Builds target plain x86-64 (`BLOOD_CPU`), because Blood's default needs AVX2.

## Release

1. Change the version in `package.blood`, `src/setup.blood`, `src/prefs.blood` and `CHANGELOG.md`.
   `build.ps1 -Package` checks that they agree.
2. Run every command above.
3. Tag `v<version>`. CI builds and uploads the files; it does not publish a release.
