# User guide

## The window

- **Tabs** run along the top. Middle-click closes a tab. BFE reopens your tabs at the next start.
  A tab on the network, or on a drive that is not there, opens when you select it.
- **Address bar:** select a part of the path to go there, or press `Ctrl+L` and type a path, a network
  path such as `\\server\share`, or a name such as `shell:Downloads`.
- **Navigation pane:** Home, Quick access, OneDrive, This PC, drives, network and Recycle Bin.
- **File list:** Windows' own. Right-click for the usual menus. Click a column header to sort, right-click
  it to choose columns, and hold `Shift` while you click to sort by several.
- **Preview pane:** `Alt+P`. Files are previewed by the handlers installed in Windows, never run.
- **Status bar:** item count, selection, size and free space.

**View** holds layouts. **Tools** holds the windows below. **Bookmarks** keeps
folders you add with `Ctrl+B`. **More** holds everything else.

## Search

Press `Ctrl+F` and type. BFE searches the current folder and those below it, or everything on This PC if
you choose that in Settings. Searches accept Windows' search terms:

| Type | To find |
|---|---|
| `report` | names and indexed contents with "report" |
| `*.pdf` | a pattern |
| `ext:.jpg size:>5MB` | by extension and size |
| `kind:document datemodified:this week` | by kind and date |
| `invoice AND NOT draft` | combined words |

Bookmark a search to save it. **Open file location** shows a result in its folder. Windows only looks
inside files in indexed folders; elsewhere use **Find with a regular expression** (`Ctrl+Shift+F`).

## Tools

Select files first where a tool needs them. Every tool runs in its own window; you can keep working.
Hashes, duplicates, Compare and text searches list files that are only in the cloud, such as OneDrive's,
and do not download them.

| Tool | What it does |
|---|---|
| Copy to folder, Move to folder | Pause, resume, cancel, speed, time left, queue. A file appears under its real name only once it is complete. |
| Create archive | ZIP, 7z, TAR, and TAR with gzip, bzip2 or xz. ZIP can have a password. |
| Extract archive | Extract, list or test; all items or those matching a pattern |
| File hashes | MD5, SHA-256 and SHA-512 |
| Find duplicate files | Compares size, then SHA-256 |
| Folder sizes | Each subfolder's size and share |
| Compare | Two files line by line, or two folders by content |
| Batch rename | Regular expressions and numbering, with a preview |
| Tags, Create links, Change dates and attributes | For the selected files |
| Drives | Type, file system, space |
| Activity history | What BFE's tools did, kept on your PC |

## Undo

`Ctrl+Z` brings back files you just deleted, and `Ctrl+Y` deletes them again. For other actions BFE asks
Windows to undo them, which does not always work from inside BFE. A batch rename and `Shift+Delete` cannot be undone.

## Closing during a copy

BFE asks before it stops one of its own tasks. A copy that Windows runs, such as a paste, carries on
after the window closes.

## Shortcuts

| Keys | Action | Keys | Action |
|---|---|---|---|
| `Ctrl+T` / `Ctrl+W` | New / close tab | `Alt+Left` / `Alt+Right` | Back / forward |
| `Ctrl+Shift+T` | Reopen closed tab | `Alt+Up` | Up one level |
| `Ctrl+Tab`, `Ctrl+1`-`9` | Switch tab | `Ctrl+L` / `Ctrl+F` | Address / search |
| `Ctrl+Shift+K` | Duplicate tab | `Ctrl+Shift+F` | Regular expression search |
| `Ctrl+N` | New window | `Ctrl+F2` | Batch rename |
| `Ctrl+Shift+N` | New folder | `Ctrl+D` | Duplicate files |
| `F2` / `Delete` | Rename / delete | `Ctrl+Shift+C` | Copy as path |
| `Ctrl+H` | Hidden items | `Alt+P` | Preview pane |
| `F5` | Refresh | `Ctrl+,` | Settings |

Change them in **Settings > Keyboard shortcuts**. **Settings > Appearance** has the theme and spacing.
Settings can be exported and imported under **Advanced**.
