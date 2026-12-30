# Feature matrix

BFE 0.1.0 does not claim to match Windows Explorer completely. Everything here was tested on one PC with
Windows 11 Pro (build 26300). **Windows 10, a freshly installed PC, a second monitor, other scaling
settings and touch have not been tested.**

**Status**

- **Complete:** works, and was tested here.
- **Partial:** works with the limit given, or has not been tested.
- **Planned:** missing, with a way to add it at the end of this page.
- **Unsupported:** missing, and no plan.

**Tested**

- **Auto:** a script in `tests/` checks the result.
- **Seen:** checked by eye in the running program.
- **No:** not tested. Where the method is "Windows' file list", Windows' own code does the work.

"Windows' file list" means the shell view Explorer also uses, hosted through `IExplorerBrowser`.

## Files and folders

| Feature | Status | Method | Tested | Known limits |
|---|---|---|---|---|
| New folder, new text file | Complete | `IFileOperation` | Auto | Other file types: right-click > New |
| Open files and folders | Partial | Windows' file list | Folders auto, files no | |
| Rename in place | Complete | Windows' file list | Auto | |
| Cut, copy, paste | Complete | Shell verbs | Auto | |
| Copy to, Move to with pause | Complete | `CopyFileExW`, `MoveFileExW` | Auto | A copy gives folders new dates and no attributes, and leaves out folder links, which are listed. A move to another drive leaves out folder links too. Moving two items with the same name with "Replace" keeps only the last. |
| Delete to the Recycle Bin | Complete | Shell verb | Auto | |
| Permanent delete | Complete | Shell verb | Auto: asks first, and cancelling keeps the file | The final deletion itself was not automated |
| Restore from the Recycle Bin | Partial | Undo in BFE; Recycle Bin folder in Windows' file list | Undo auto, folder no | |
| Undo, redo | Partial | `IFileOperation` for deletions, else Windows' undo | Deletions auto | Undo of other actions often does nothing. A batch rename cannot be undone. |
| Drag and drop | Partial | Windows' file list | No | Dropping on a tab is not supported |
| Select all, invert, several files | Complete | Windows' file list | Auto | |
| Duplicate | Complete | `IFileOperation` | Auto | |
| Properties, permissions, security | Partial | Windows' Properties dialog | Opens: auto | Changing permissions was not tested |
| Hidden files, extensions | Partial | Windows' folder options | No | The setting is shared with Explorer |
| Read-only, hidden, dates | Complete | `SetFileAttributesW`, `SetFileTime` | Auto | |
| Junctions, hard links | Complete | Reparse point, `CreateHardLinkW` | Auto | |
| Symbolic links | Partial | `CreateSymbolicLinkW` | No | Windows needs Developer Mode or administrator rights |
| Conflicts: replace, skip, rename | Complete | BFE in its tools, Windows' dialog for paste | BFE's auto | Only Windows' dialog can compare the two files |
| Long paths, Unicode names | Complete in tools | `\\?\` paths | Auto, 406 characters | The file list itself stops where Windows' does |

## Navigation

| Feature | Status | Method | Tested | Known limits |
|---|---|---|---|---|
| Tabs: new, close, reopen, duplicate, move, history | Complete | One `IExplorerBrowser` each | Auto | Tabs cannot be dragged |
| Back, forward, up, address bar | Complete | Own history of ID lists | Auto | |
| Breadcrumbs | Complete | Toolbar of ID lists | Seen | |
| Navigation pane | Complete | `INameSpaceTreeControl` | Seen | |
| Home, Quick access, This PC, known folders, Recycle Bin | Complete | Shell folders | Seen | |
| OneDrive, Network | Partial | Shell folders | No | |
| Network paths | Partial | Shell and Win32 | Auto, on this PC's own share | No other computer was used |
| Removable drives | Partial | Shell notifications | A vanished drive letter: auto | No USB drive was unplugged |
| Bookmarks, session restore, start folder | Complete | Settings file | Auto | Tabs on the network or on an absent drive open when selected |

## Views

| Feature | Status | Method | Tested | Known limits |
|---|---|---|---|---|
| Extra large to small icons, list, details, tiles, content | Complete | `IFolderView2` | Auto and seen | |
| Columns, widths, order, extra metadata | Partial | Windows' file list | No | |
| Sort and group | Partial | Windows' file list | No | Several sort columns: Shift+click |
| Layout remembered per folder | Partial | Windows' view settings | No | |

## Search

| Feature | Status | Method | Tested | Known limits |
|---|---|---|---|---|
| Names, below the folder or all of This PC | Complete | Windows Search with its own fallback | Auto in a folder | Slow where Windows has no index |
| Type, size, date, wildcards, AND/OR/NOT | Partial | `IQueryParser` | Name filter auto, others no | |
| Contents | Partial | Windows' index | No | Indexed folders only. Regular expressions read any text file. |
| Regular expressions, names and contents | Complete | Blood's `regex` package | Auto | Text files in UTF-8 |
| History, saved searches | Complete | Settings, bookmarks | Seen | |
| Open file location | Complete | Shell | Auto | |

## Preview and thumbnails

A preview needs a handler for that type in Windows. Office previews came from the Office installed on this PC.

| Feature | Status | Tested | Known limits |
|---|---|---|---|
| PDF, DOCX, XLSX | Complete | Seen | |
| DOC, XLS, PPT, PPTX | Partial | No | Same handlers as above |
| TXT, CSV, Markdown, JSON, XML | Complete | Seen | Markdown is shown as text |
| HTML | Complete | Seen | Scripts do not run. Pages from the internet are shown as text. |
| JPG, PNG, GIF, BMP, TIFF, WebP | Complete | Seen | GIFs do not move |
| SVG | Partial | Seen | Shown as text |
| MP4, MKV, AVI | Complete | Seen | A still picture and details; no playback |
| MP3, WAV | Complete | Seen | Icon and details; no playback |
| ZIP and other archives | Partial | Seen | The pane shows an icon. **Extract archive > List** shows the contents. |
| Damaged files | Complete | Auto | |
| Thumbnail cache | Complete | Seen | Windows' own cache |
| Preview size limit | Complete | Seen | |
| Preview cache | Unsupported | | Each preview is made again |

## Context menus

| Feature | Status | Method | Tested | Known limits |
|---|---|---|---|---|
| Native menu with installed extensions | Complete | `IContextMenu` | Seen | Windows shows the classic menu, not the short Windows 11 one |
| Open with, Send to, Share, Pin to Quick access | Partial | Windows' menu entries | No | |
| Copy as path | Complete | BFE | Auto | |
| "Open in BFE" in Explorer | Complete | Registry verb | Auto | In Windows 11 it is under **Show more options** |

## Drives

| Feature | Status | Method | Tested | Known limits |
|---|---|---|---|---|
| Letter, label, type, file system, used, free, total | Complete | Win32 volume functions | Auto | |
| Space use by folder | Complete | Folder sizes tool | Auto | A table with bars, no treemap |
| Drive properties, eject, format | Partial | Windows' right-click menu | No | BFE has no format or partition command. Windows asks first. |

## Archives

| Feature | Status | Method | Tested | Known limits |
|---|---|---|---|---|
| Create ZIP, 7z, TAR, gzip, bzip2, xz | Complete | Windows' libarchive | Auto | bzip2 and xz only where Windows' libarchive includes them. Otherwise BFE says so. |
| Extract, list, test | Complete | Windows' libarchive | Auto | Only compression built into Windows' libarchive. BFE never runs another program for the rest. |
| Extract chosen files | Complete | Pattern | Auto | |
| ZIP passwords | Complete | AES-256 in Windows' libarchive | Auto | File names stay readable. No 7z passwords. |
| Browse ZIP as a folder | Partial | Windows' file list | No | |
| Refuse unsafe names, links and archive bombs | Complete | BFE | Names auto | Free space is not checked beforehand |

## Transfers

| Feature | Status | Method | Tested | Known limits |
|---|---|---|---|---|
| Pause, resume, cancel, speed, time left | Complete | `CopyFileExW` | Auto | After a cancel, a file starts again from its beginning |
| Several at once, queue | Complete | One thread each, a mutex for the queue | Two at once: auto | |
| Retry | Complete | Four tries for passing errors | A locked file: auto | |
| Error list and log | Complete | Result list, activity history | Auto | |
| Checked copies | Partial | Compare tool | Auto | Not done by the transfer itself |

## Tools and settings

| Feature | Status | Tested | Known limits |
|---|---|---|---|
| MD5, SHA-256, SHA-512 | Complete | Auto | |
| Duplicates, batch rename, compare files and folders | Complete | Auto | |
| Tags | Complete | Auto | Only file types whose format can hold them, such as JPG |
| Activity history | Complete | Auto | |
| Shortcuts, toolbar | Complete | Auto | |
| 17 settings pages, import, export | Complete | Pages auto | |
| Portable edition | Complete | Auto | |

## Appearance and access

| Feature | Status | Tested | Known limits |
|---|---|---|---|
| Light, dark and system theme, compact spacing | Complete | Auto and seen | Open tool windows keep their old colours. Windows' own dialogs may be light. |
| High DPI | Partial | One setting seen | |
| Several monitors | Partial | No | |
| Keyboard use | Partial | Shortcuts auto | |
| Screen readers | Partial | Names visible to UI Automation: auto | Not tried with a screen reader |
| Notifications | Partial | No | The taskbar button flashes. There are no pop-up notifications. |
| Animations | Unsupported | | |

## Installation

| Feature | Status | Tested | Known limits |
|---|---|---|---|
| Setup, upgrade while running, uninstall | Complete | Auto | For one user. Not code-signed, so Windows SmartScreen may warn. |
| Start menu, desktop shortcut, start at sign-in | Complete | Auto | |
| Open folders with BFE by default | Complete | Registry values auto | `Win+E`, the desktop and programs that call Explorer directly still open Explorer |
| MSI | Planned | | |
| Windows 10 | Partial | No | |

## Plans for what is missing

- **SVG pictures:** draw them with Direct2D's `ID2D1DeviceContext5`, part of Windows 10 1703 and later.
- **MSI:** needs the WiX tools and one component list. The current setup program already works per user
  without them.
- **Undo for more actions:** run renames and moves through `IFileOperation` in BFE and record each
  result, as is done for deletions.
- **Pop-up notifications:** `Shell_NotifyIconW`, when a transfer ends in the background.
- **Code signing:** needs a certificate in the publisher's name.
- **Untested items:** test on Windows 10, on a clean virtual machine, with a second monitor and with a USB drive
  before calling a release stable.
