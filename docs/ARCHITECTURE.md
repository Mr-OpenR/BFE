# Architecture

BFE is one process and one Blood package, with no Rust, C or C++ code of its own. It hosts Windows'
shell objects and adds what they lack.

```
main window (app)  -- buttons, bars, theme (chrome), commands table (commands)
  |- tab (tabs)    -- one IExplorerBrowser each: list, icons, menus, drag and drop
  |- navigation    -- INameSpaceTreeControl
  |- preview pane  -- preview handlers in separate processes, or thumbnails (preview)
  |- tool window (tool) -- one worker thread each: jobs, transfer, archive, attrs
  `- settings window (prefs)
```

| File | Job |
|---|---|
| `os`, `mem`, `com` | Win32 imports, native memory and text, COM calls |
| `app`, `chrome`, `tabs`, `ops`, `commands` | The window and its commands |
| `search`, `preview`, `undo` | Search, preview pane, undo for deletions |
| `tool`, `jobs`, `transfer`, `archive`, `attrs`, `walk` | Tool windows and their work |
| `settings`, `prefs`, `system`, `setup` | Settings, registry entries, setup program |

## Decisions

- **Host the shell view, not a list of our own.** It is virtual, handles very large folders, and brings
  third-party menus, properties and drag and drop. The price is that BFE cannot restyle the rows.
- **Copy to and Move to are BFE's own.** Windows' copy engine cannot be paused by a program. These
  tools use `CopyFileExW`, write to `<name>.bfe-part`, then rename. A move to another drive deletes a
  source file only after its copy is complete.
- **Everything else on files goes through the shell** (`IFileOperation` or shell verbs), so conflicts,
  permissions and elevation behave as in Explorer.
- **State belongs to the window's thread.** It is held in Blood `std.hot` boxes. Worker threads get
  copies and report back with `PostMessage`.
- **Settings are one JSON file**, replaced atomically. A damaged file is kept as `settings.bad.json`.
  If the file cannot be read, BFE runs on defaults and does not overwrite it.
- **One process per settings folder.** A second start passes its folder to the first through
  `WM_COPYDATA`. **New window** starts a second process.
- **The process outlives its window** while Windows finishes a copy (`SHSetInstanceExplorer`).
