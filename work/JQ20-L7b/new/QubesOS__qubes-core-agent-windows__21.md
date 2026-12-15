In a Windows qube, `qubes.OpenInVM` (`vm-file-editor.exe`) saved the received file under the caller's filename and passed it to `ShellExecuteExW("open")`, which runs `.exe`, `.bat` and other program or script types instead of opening them for editing.

This PR contains two commits:

1. Add the missing `\` separator in `GetTempFilePath()`. Files were written next to the temporary UUID directory (`%TEMP%\<guid>notes.txt`) while the directory stayed empty.
2. Replace `ShellExecuteEx()` with `CreateProcessW()` on an explicit editor executable. It reads the `REG_SZ` value `FileEditor` with `CfgReadString()` (`HKLM\Software\Invisible Things Lab\Qubes Tools\vm-file-editor`, falling back to the root `Qubes Tools` key) and defaults to `<SystemDirectory>\notepad.exe`. It also replaces `:` (NTFS stream separator) and rejects empty or dot-only names.

### Tested

Tested end to end in a Windows 11 qube on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) running stock Qubes Windows Tools 4.3.0-1, with `vm-file-editor.exe` from this branch built with the EWDK and swapped in. No `FileEditor` value was set, so the branch used the Notepad default. A Fedora qube ran `qvm-open-in-vm <windows-qube>` on `payload.bat` (`whoami > C:\Users\Public\l7-payload-ran.txt` and `start calc.exe`) and on `notes.txt`.

| `qvm-open-in-vm` from a Fedora qube | QWT 4.3.0 (`main`) | This branch |
|---|---|---|
| `payload.bat` | executed: Calculator starts, marker written as `host\user` | opened as text in Notepad, nothing runs |
| `notes.txt` temp file | `%TEMP%\<guid>notes.txt` (next to the empty directory) | `%TEMP%\<guid>\notes.txt` |
| edit `notes.txt`, save, close | edit returned | edit returned |

QWT 4.3.0 after `qvm-open-in-vm <windows-qube> payload.bat`: Calculator started by the batch file.

![QWT 4.3.0: payload.bat is executed](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/runs/pr21-before-stock-b/screen-payload.bat.png)

This branch: the same file opens as text in Notepad.

![This branch: payload.bat opens in Notepad](https://github.com/faycalbaklouti/qubes-os-security-lab/raw/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/runs/pr21-after-pr21b/screen-payload.bat.png)

With this branch `qvm-open-in-vm` exits 255 for `payload.bat` only because the test closed that Notepad window by killing the process; `notes.txt` was closed normally and both versions return 0. In the stock run the editor title was `<guid>notes - Notepad`, so the test's window lookup failed (the `xdotool` errors in the log) and the edit was typed at the start of the line; the round trip itself worked.

Not covered: a custom `FileEditor` value in a live qube (only the Notepad default ran there; the harness check below covers it), Windows 10/Server, and a full QWT installer built from this branch.

Full traces, scripts, hashes and the edit-step screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0d5031a459726f832f57aa89424d7d95289a023d/proofs/QubesOS__qubes-core-agent-windows__21/README.md

<details><summary>Before: stock QWT 4.3.0-1</summary>

```text
win11: AUDIO process exists. Skipping.
1271734 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /us
=== pr21 before-stock-b 2026-12-12T14:24:52Z
msedge         pid=7636   started=14:23:51 title=''
msedge         pid=7704   started=14:23:51 title=''
msedge         pid=7888   started=14:23:51 title=''
msedge         pid=7896   started=14:23:51 title=''
msedge         pid=7988   started=14:23:51 title=''
cmd            pid=7596   started=14:24:52 title=''
killed test processes and removed markers
vm-file-editor.exe sha256: b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca
/bin/bash: line 1: printf: missing unicode digit for \U
total 8
-rw-------. 1 user user 15 Dec 12 14:24 notes.txt
-rw-r--r--. 1 user user 72 Dec 12 14:24 payload.bat
e91265a7082022199bafb192d424643a6dd9fd63adabdaf5f8cb12c3203667f5  t21/notes.txt
96f8b52d202827c3ec5afec4fc8b5524a4bf8cc64e79928d87edf50a6f6ee18c  t21/payload.bat
--- fedora: qvm-open-in-vm win11 payload.bat
--- win11 while the request is open
CalculatorApp  pid=3524   started=14:24:57 title=''
cmd            pid=8776   started=14:25:21 title=''
marker l7-payload-ran.txt: host\user
win11: AUDIO process exists. Skipping.
1271734 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /us
runs/pr21-before-stock-b/screen-payload.bat.png (1024, 768) colours(64x48): 505
CalculatorApp  pid=3524   started=14:24:57 title=''
cmd            pid=1752   started=14:25:47 title=''
marker l7-payload-ran.txt: host\user
killed test processes and removed markers
qvm-open-in-vm exit code: 0
content now:
@echo off
whoami > C:\Users\Public\l7-payload-ran.txt
start calc.exe
--- fedora: qvm-open-in-vm win11 notes.txt
--- win11 while the request is open
Notepad        pid=8412   started=14:25:49 title=''
Notepad        pid=5032   started=14:25:49 title='73f794bb-8b87-4efb-a716-6366f82fbf6bnotes - Notepad'
cmd            pid=8884   started=14:26:14 title=''
win11: AUDIO process exists. Skipping.
1271734 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /us
runs/pr21-before-stock-b/screen-notes.txt.png (1024, 768) colours(64x48): 709
There are no windows in the stack
Invalid window '%1'
Usage: getwindowname [window=%1]
If no window is given, %1 is used. See WINDOW STACK in xdotool(1)
editor window:  
There are no windows in the stack
Invalid window '%1'
Usage: windowactivate [options] [window=%1]
--sync    - only exit once the window is active (is visible + active)
If no window is given, %1 is used. See WINDOW STACK in xdotool(1)
You specified the wrong number of args.
Usage: key [options] <keysequence> [keysequence ...]
--clearmodifiers     - clear active keyboard modifiers during keystrokes
--delay DELAY        - Use DELAY milliseconds between keystrokes
--repeat TIMES       - How many times to repeat the key sequence
--repeat-delay DELAY - DELAY milliseconds between repetitions
--window WINDOW      - send keystrokes to a specific window
Each keysequence can be any number of modifiers and keys, separated by plus (+)
  For example: alt+r

Any letter or key symbol such as Shift_L, Return, Dollar, a, space are valid,
including those not currently available on your keyboard.

If no window is given, and there are windows in the stack, %1 is used. Otherwise
the currently-focused window is used
runs/pr21-before-stock-b/screen-edited.png (1024, 768) colours(64x48): 560
cmd            pid=4464   started=14:26:48 title=''
killed test processes and removed markers
qvm-open-in-vm exit code: 0
content now:
edited in Windowsoriginal line
```

</details>

<details><summary>After: vm-file-editor.exe from this branch (edit round trip included)</summary>

```text
win11: AUDIO process exists. Skipping.
1263631 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /us
=== pr21 after-pr21b 2026-12-12T14:20:00Z
cmd            pid=4244   started=14:20:01 title=''
killed test processes and removed markers
vm-file-editor.exe sha256: d10f72cdd047abd7061e9d0775a0c902928dddfaa76e375c916bc87a7650bd5b
/bin/bash: line 1: printf: missing unicode digit for \U
total 8
-rw-r--r--. 1 user user 15 Dec 12 14:20 notes.txt
-rw-r--r--. 1 user user 72 Dec 12 14:20 payload.bat
e91265a7082022199bafb192d424643a6dd9fd63adabdaf5f8cb12c3203667f5  t21/notes.txt
96f8b52d202827c3ec5afec4fc8b5524a4bf8cc64e79928d87edf50a6f6ee18c  t21/payload.bat
--- fedora: qvm-open-in-vm win11 payload.bat
--- win11 while the request is open
notepad        pid=3576   started=14:20:04 title='payload.bat - Notepad'
cmd            pid=7172   started=14:20:29 title=''
temp file: C:\Users\user\AppData\Local\Temp\6be5cbc9-75fe-4842-a91d-2a9a01315264\payload.bat
win11: AUDIO process exists. Skipping.
1263631 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /us
runs/pr21-after-pr21b/screen-payload.bat.png (1024, 768) colours(64x48): 506
notepad        pid=3576   started=14:20:04 title='payload.bat - Notepad'
cmd            pid=6828   started=14:20:55 title=''
killed test processes and removed markers
qvm-open-in-vm exit code: 255
content now:
@echo off
whoami > C:\Users\Public\l7-payload-ran.txt
start calc.exe
--- fedora: qvm-open-in-vm win11 notes.txt
--- win11 while the request is open
notepad        pid=1304   started=14:20:56 title='notes.txt - Notepad'
cmd            pid=5948   started=14:21:21 title=''
temp file: C:\Users\user\AppData\Local\Temp\0f89e9e5-d188-4b68-959c-16deba5d8ba2\notes.txt
win11: AUDIO process exists. Skipping.
1263631 /usr/bin/qubes-guid -N win11 -c 0xcc0000 -i /us
runs/pr21-after-pr21b/screen-notes.txt.png (1024, 768) colours(64x48): 706
editor window: 58720653 notes.txt - Notepad
runs/pr21-after-pr21b/screen-edited.png (1024, 768) colours(64x48): 703
cmd            pid=2156   started=14:22:00 title=''
killed test processes and removed markers
qvm-open-in-vm exit code: 0
content now:
original line
edited in Windows
```

</details>

<details><summary>Earlier harness check (mingw-w64 build under Wine 10.0)</summary>

| Case | `main` | This branch |
|---|---|---|
| `payload.exe` / `payload.bat` with `FileEditor` set to `"C:\Program Files\My Editor\fake-editor.exe"` | payload executes | opened by the configured editor inside `%TEMP%\<guid>\`, edits sent back on stdout, temp file deleted |
| `..` (dot-only filename) | fails / outside dir | rejected (exit 1) |
| `FileEditor` unset | `ShellExecuteEx("open")` | resolves `C:\windows\system32\notepad.exe` |

</details>

Fixes QubesOS/qubes-issues#11364

Written with AI assistance.
