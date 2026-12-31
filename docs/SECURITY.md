# Security

## What BFE promises

- **No network use of its own.** It contains no networking code, update check or telemetry. Windows
  connects when you open a network location, and shell extensions you installed may do so too.
- **No elevation.** BFE runs as you. If a file operation needs administrator rights, Windows asks.
- **No own cryptography.** Hashes come from Windows CNG (`bcrypt.dll`). Blood's cryptography and TLS,
  which are not audited, are not used.

## Untrusted files

- **Preview:** handlers run out of process (`CLSCTX_LOCAL_SERVER`) and get a read-only stream. Web pages
  marked as coming from the internet, and SVG images, are shown as text. The handler for other web
  pages may load pictures the page links to. Nothing is opened or run.
- **Extraction:** BFE writes every file itself, after checking its name. Absolute paths, drive letters,
  `..`, streams, reserved device names and links are left out and reported. BFE will not
  write through a link below the destination. You choose what happens to existing files. Files from an
  archive that Windows marked as coming from the internet get that mark too.
- **Folder walking:** junctions and symbolic links are not followed, so a tool cannot leave the folder
  you chose or loop.
- **Moves:** a file is deleted at its old place only after its copy has been written to the disk, and
  never when both paths lead to the same file.
- **Starting programs:** BFE starts Windows' tools by their full path, and loads DLLs named in its import table
  from System32 only. A file of the same name in the current folder or in Downloads is not used.
  Opening or creating an archive never starts a program.
- **Names BFE cannot represent exactly** are listed but never changed.

## Limits

- Context-menu and icon extensions run inside BFE, as they run inside Explorer. A bad one can crash it.
- ZIP passwords use AES-256, but file names stay readable. Use a dedicated tool for secrets.
- Extraction stops when an archive has grown a thousandfold and past 1 GB. A smaller archive can still
  fill a nearly full disk, so check unknown ones with **List** first.
- The release files are not code-signed.
- Blood's Windows support is experimental, and BFE handles native memory directly.
- The activity history holds file paths. Turn it off or clear it in **Settings > Privacy and security**.
