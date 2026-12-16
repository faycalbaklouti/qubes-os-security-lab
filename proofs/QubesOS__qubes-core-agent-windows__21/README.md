# QubesOS/qubes-core-agent-windows#21: end-to-end test in a real Windows qube

PR head tested: `c37142d9310e5473ce3d1d963b9fa8be015506cc` (base `02d51a15`, main). This is the version that follows the maintainer review on the PR: no extension list and no `ShellExecuteEx()`; the received file is opened with an explicit editor through `CreateProcessW()` (registry value `FileEditor`, read with `CfgReadString()`, default `<SystemDirectory>\notepad.exe`), plus the missing `\` in the temporary path.

## Environment
- Bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), dom0 kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53`. No KSM in dom0. dom0 boot_id `2b9452b8-8c8e-474c-81a2-e988c10e27da`.
- Windows qube `e2e-l7-win`: Windows 11 Enterprise Evaluation 10.0.26300.9457, stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1` (built from this PR's base). No `FileEditor` value set, so the PR uses the default editor.
- `release4.3` points to the commit tagged `v4.2.2`. Its file editor sources match `main` (see `release-check.txt`).
- Calling qube `e2e-l7-mgmt` (Fedora 44), `qvm-open-in-vm e2e-l7-win <file>` (qubes.OpenInVM, policy allow).
- PR build: `vm-file-editor.exe` built with the EWDK through qubes-builderv2's local Windows build script, installed over the stock file by a SYSTEM task, qube rebooted, hashes logged (`runs/l7b-seq-pr21.txt`); stock restored afterwards (`runs/l7b-seq-stockA.txt`).

| `vm-file-editor.exe` | sha256 |
|---|---|
| stock QWT 4.3.0-1 | `b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca` |
| this PR | `d10f72cdd047abd7061e9d0775a0c902928dddfaa76e375c916bc87a7650bd5b` |

## Test
`run-pr21.sh` sends two files from the Fedora qube: `payload.bat` (`whoami > C:\Users\Public\l7-payload-ran.txt` and `start calc.exe`) and `notes.txt` ("original line"). While each request is open it lists processes, marker files and the temporary file in the Windows qube and takes a full-screen capture of dom0 `:0`. For `notes.txt`, `pr21-edit.sh` then types "edited in Windows" into the editor window with real key events, presses Ctrl+S and Alt+F4, and the caller prints the file it got back.

| | stock QWT 4.3.0 | this PR |
|---|---|---|
| `payload.bat` | **executed**: Calculator starts, marker says `host\user` | opened as text in Notepad, nothing runs, no marker |
| temporary file for `notes.txt` | `%TEMP%\<guid>notes.txt`, next to the empty `<guid>` directory (editor title shows `<guid>notes`) | `%TEMP%\<guid>\notes.txt` |
| edit `notes.txt`, save, close | edit comes back to the caller | edit comes back to the caller (`original line` / `edited in Windows`, `qvm-open-in-vm` exit 0) |

Screenshots (full dom0 screen, PNG): `runs/pr21-before-stock-b/screen-payload.bat.png` (stock: Calculator), `runs/pr21-after-pr21b/screen-payload.bat.png` (PR: the script as text in Notepad), `runs/pr21-before-stock-b/screen-edited.png` and `runs/pr21-after-pr21b/screen-edited.png` (the edit before saving).

With this PR `qvm-open-in-vm` reports exit 255 for `payload.bat` because the test closes that Notepad window by killing the process (stock returns 0 because the batch file itself exits). For `notes.txt` the editor is closed normally and both versions return 0.

Regression: the normal edit round trip works with the default editor; qrexec and the seamless GUI work throughout (the test uses them).

## Not covered
- A custom `FileEditor` registry value (only the Notepad default was run live).
- Windows 10 and Server; a full QWT installer built from this branch (only `vm-file-editor.exe` was replaced).
- In the stock edit run the editor window title did not contain `notes.txt` (the stock temp name is `<guid>notes.txt`), so Ctrl+End missed and the text was typed at the start of the line; the round trip itself worked.

<!-- models: QubesOS/qubes-issues#11364 -->
## Models used for each step of QubesOS/qubes-issues#11364

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown |
| verification | Claude Opus 5.5 |
| text | Claude Opus 5.5 (body written by prose_writer.py, which reported model=claude-opus-5-5; facts list and restorations by this lane on Claude Opus 5.5); cut-only council rounds and reader test by GPT 6.3 Astra; earlier body text, replaced by this one: see RESUBMIT-ATTRIB/attribution.json |
| proof addition | Claude Opus 5.5 (release check run and README line); cut-only round on the README line by GPT 6.3 Astra |
<!-- /models: QubesOS/qubes-issues#11364 -->
