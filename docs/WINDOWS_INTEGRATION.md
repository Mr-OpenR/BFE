# Windows integration

BFE calls Windows directly from Blood. There is no interop library: `src/os.blood` declares each
function, and `src/com.blood` calls COM methods by their slot in the interface's table.

## Shell and COM interfaces

| Interface | Used for | File |
|---|---|---|
| `IExplorerBrowser`, `IExplorerBrowserEvents` | The file view in each tab | `tabs` |
| `IShellView`, `IFolderView2` | Views, sorting, grouping, selection | `tabs`, `ops`, `preview` |
| `IInputObject`, `IOleWindow` | Keyboard input for the view | `app` |
| `INameSpaceTreeControl` and its events | Navigation pane | `chrome` |
| `IContextMenu`, `IShellItem`, `IShellItemArray` | Commands on selected items | `ops` |
| `IFileOperation` | Duplicate, undo of deletions | `ops`, `undo` |
| `IEnumShellItems` | Reading the Recycle Bin | `undo` |
| `IQueryParser`, `ISearchFolderItemFactory` | Search | `search` |
| `IPreviewHandler`, `IShellItemImageFactory` | Preview pane | `preview` |
| `IPropertyStore` | Tags | `attrs` |
| `IFileOpenDialog`, `IFileSaveDialog` | Choosing folders and settings files | `system`, `tool` |
| `IShellLinkW`, `IPersistFile` | Shortcuts | `setup` |

## Other parts of Windows

| Part | Used for |
|---|---|
| `archiveint.dll` (libarchive, part of Windows) | Archives. Loaded from System32 only. |
| CNG (`bcrypt.dll`) | Hashes |
| `CopyFileExW`, `MoveFileExW`, `FlushFileBuffers` | Copy to, Move to |
| `GetFileInformationByHandle` | Telling whether two paths are the same file |
| `FSCTL_SET_REPARSE_POINT`, `CreateSymbolicLinkW`, `CreateHardLinkW` | Links |
| `SHSetInstanceExplorer`, `SHCreateThreadRef`, `SHCreateThread` | Letting copies finish after the window closes |
| `uxtheme.dll` ordinals 104, 135 and 136 | Dark menus and scroll bars |

The three `uxtheme` ordinals are not documented. Many programs rely on them, but a Windows update could
change them. BFE looks them up at run time; without them, some parts stay light in the dark theme.

## Registry

All entries are under `HKEY_CURRENT_USER` and are removed when you turn the option off or uninstall.

| Key | Written by |
|---|---|
| `Software\Microsoft\Windows\CurrentVersion\Uninstall\BFE` | Setup |
| `Software\Microsoft\Windows\CurrentVersion\Run`, value `BFE` | Start at sign-in |
| `Software\Classes\Directory\shell\BFE`, `Drive\shell\BFE`, `Directory\Background\shell\BFE` | "Open in BFE" |
| Default value of `Software\Classes\Directory\shell` and `Drive\shell` | Open folders by default. The old value is kept in `BFE.Previous`. |

Hidden items, extensions, check boxes and thumbnails are Windows' own folder options. Changing them in
BFE changes them in Explorer too.
