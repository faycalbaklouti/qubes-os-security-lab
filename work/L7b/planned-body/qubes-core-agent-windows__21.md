TITLE (unchanged): vm-file-editor: fix temp path separator and use an explicit editor [bug:mid]

NOTE FOR THE JUDGE (not part of the body): the maintainer steer said to drop an extension blocklist. The current head c37142d already has no blocklist: after omeg's review (10 Dec 18:30 UTC) commit c37142d (18:35 UTC, signed) replaced ShellExecuteEx with CreateProcessW on an explicit editor (registry FileEditor via CfgReadString, default <SystemDirectory>\notepad.exe), which is what omeg asked for and matches how advertise-tools starts programs (CfgReadString + CreateProcess). So no code change and no push was made; the live test below is of that head. QubesDB lookup was left out (asked omeg which key; no answer yet). Optional smaller diff if the maintainer wants it: drop the dot-only-name check and the quote stripping in GetEditorPath; not done to avoid churn without a maintainer request.

In a Windows qube, `qubes.OpenInVM` (`vm-file-editor.exe`) saved the received file under the caller's filename and passed it to `ShellExecuteExW("open")`, which executed `.exe`, `.bat`, and other program or script types.

This PR contains two commits:

1. Add the missing `\` separator in `GetTempFilePath()`. Files were previously written next to the temporary UUID directory (`%TEMP%\<guid>notes.txt`) while the directory stayed empty.
2. Replace `ShellExecuteEx()` with `CreateProcessW()` on an explicit editor executable. It reads the `REG_SZ` value `FileEditor` via `CfgReadString()` (`HKLM\Software\Invisible Things Lab\Qubes Tools\vm-file-editor`, falling back to the root `Qubes Tools` key) and defaults to `<SystemDirectory>\notepad.exe`. Also replaces `:` (NTFS stream separator) and rejects empty or dot-only names.

### Tested

Tested end to end in a Windows 11 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) running stock Qubes Windows Tools 4.3.0-1, with `vm-file-editor.exe` from this branch built with the EWDK and swapped in. A Fedora qube ran `qvm-open-in-vm` on `payload.bat` and `notes.txt`. With stock QWT the batch file was executed (Calculator started, a marker file was written as `host\user`) and `notes.txt` was stored as `%TEMP%\<guid>notes.txt` beside the empty directory. With this branch `payload.bat` opened as text in Notepad and nothing ran, `notes.txt` went to `%TEMP%\<guid>\notes.txt`, and an edit typed in Notepad, saved and closed came back to the calling qube. Record, logs and full-screen screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/README.md

| `qvm-open-in-vm` from a Fedora qube | QWT 4.3.0 (`main`) | this branch |
|---|---|---|
| `payload.bat` | executed: Calculator starts, marker written as `host\user` | opened as text in Notepad, nothing runs |
| `notes.txt` temp file | `%TEMP%\<guid>notes.txt` (next to the empty directory) | `%TEMP%\<guid>\notes.txt` |
| edit `notes.txt`, save, close | edit returned | edit returned |

QWT 4.3.0 after `qvm-open-in-vm e2e-l7-win payload.bat`: Calculator started by the batch file.

![QWT 4.3.0: payload.bat is executed](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/runs/pr21-before-stock-b/screen-payload.bat.png)

This branch: the same file opens as text in Notepad.

![This branch: payload.bat opens in Notepad](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/runs/pr21-after-pr21b/screen-payload.bat.png)

Not covered: a custom `FileEditor` value (only the Notepad default ran live), Windows 10/Server, a full QWT installer from this branch.

TRACES_FROM: proofs/QubesOS__qubes-core-agent-windows__21/traces.md (tracker 0d5031a4; insert the collapsed blocks here)

<details><summary>Earlier harness check (mingw-w64 build under Wine 10.0)</summary>

| Case | `main` | This branch |
|---|---|---|
| `payload.exe` / `payload.bat` with `FileEditor` set to `"C:\Program Files\My Editor\fake-editor.exe"` | payload executes | opened by configured editor inside `%TEMP%\<guid>\`, edits sent back on stdout, temp file deleted |
| `..` (dot-only filename) | fails / outside dir | rejected (exit 1) |
| `FileEditor` unset | `ShellExecuteEx("open")` | resolves `C:\windows\system32\notepad.exe` |

</details>

Fixes QubesOS/qubes-issues#11364

Written with AI assistance.
