# qubes-core-agent-windows#21: received files open in an editor instead of running (live test in a Windows qube)

A compromised qube can run commands in another qube that has stock Qubes Windows Tools, by sending it a batch file to open. It needs a policy that lets it call `qubes.OpenInVM` on that qube. The default policy asks the user first, and the prompt doesn't show the file name. Only Windows qubes with the optional Qubes Windows Tools are affected. This was shown in a real Windows 11 qube on bare-metal Qubes OS 4.3.2, with a test policy that allowed the call without a prompt.

`payload.bat`, sent with `qvm-open-in-vm`, ran and started Calculator. With head `c37142d9` of [the pull request](https://github.com/QubesOS/qubes-core-agent-windows/pull/21), the file opened as text in Notepad, and the batch file did not run. The temporary path got its missing separator, and an edit still came back to the caller.

[QubesOS/qubes-core-agent-windows#21](https://github.com/QubesOS/qubes-core-agent-windows/pull/21) is open on 18 December 2026, still at the head tested here. Its description and [QubesOS/qubes-issues#11364](https://github.com/QubesOS/qubes-issues/issues/11364) link this page. On 14 December 2026 the maintainer [proposed](https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649) a different design, which this page did not test. Documents would open with the handlers of the system, taken from an approved list, and other files in a default text editor, for which the current version can be used. On 16 December 2026 the PR author [replied](https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7762764878) that a prototype couldn't save that list with UAC on, and asked which of two ways to store it the maintainer prefers. There was no answer by 18 December 2026.

## Result

| | stock QWT 4.3.0 | this PR |
|---|---|---|
| `payload.bat` | **executed**: Calculator starts, marker written | opened as text in Notepad; the batch file did not run, no marker |
| temporary file for `notes.txt` | next to the empty `<GUID>` directory | inside the `<GUID>` directory |
| edit `notes.txt`, save, close (regression) | edit comes back to the caller | edit comes back to the caller |

On stock the marker file says `host\user`. The stock temporary file is `%TEMP%\<GUID>notes.txt`, and the editor title shows `<GUID>notes`. With the PR the file is `%TEMP%\<GUID>\notes.txt`. The caller got back `original line` / `edited in Windows`, and `qvm-open-in-vm` exited 0.

Raw logs: [`runs/pr21-before-stock-b/run.log`](runs/pr21-before-stock-b/run.log) for stock and [`runs/pr21-after-pr21b/run.log`](runs/pr21-after-pr21b/run.log) for the PR. [`traces.md`](traces.md) groups the same traces by run in folded blocks.

Stock, full dom0 screen: `payload.bat` ran and started Calculator.

![dom0 screen with stock tools: a Calculator window of the Windows qube](runs/pr21-before-stock-b/screen-payload.bat.png)

With the PR, full dom0 screen: the script is shown as text in Notepad.

![dom0 screen with the PR: payload.bat open as text in a Notepad window of the Windows qube](runs/pr21-after-pr21b/screen-payload.bat.png)

The window titles show the names of the test qubes. The Windows qube's name ends in `-win`. The notifications at the top right of the stock capture belong to other test qubes on the same host.

The edit before saving is in two more full-screen captures: [stock](runs/pr21-before-stock-b/screen-edited.png) and [with the PR](runs/pr21-after-pr21b/screen-edited.png).

## What was tested

Tested PR head: `c37142d9310e5473ce3d1d963b9fa8be015506cc` (base `02d51a15`, main). This version follows the maintainer's review of 10 December 2026:

- no extension list and no `ShellExecuteEx()`
- the received file is opened with an explicit editor through `CreateProcessW()`
- the editor comes from the registry value `FileEditor`, read with `CfgReadString()`, and defaults to `notepad.exe` in the Windows system directory
- the missing `\` in the temporary path is added

[`run-pr21.sh`](run-pr21.sh) sends two files from the Fedora qube. `payload.bat` contains `whoami > C:\Users\Public\l7-payload-ran.txt` and `start calc.exe`. `notes.txt` contains "original line". While each request is open, the script lists processes, marker files and the temporary file in the Windows qube and takes a full-screen capture of dom0 `:0`.

For `notes.txt`, [`pr21-edit.sh`](pr21-edit.sh) then types "edited in Windows" into the editor window with real key events and presses Ctrl+S and Alt+F4. The caller prints the file it got back.

With this PR `qvm-open-in-vm` reports exit 255 for `payload.bat`, because the test closes that Notepad window by killing the process. Stock returns 0 because the batch file itself exits. For `notes.txt` the editor is closed normally and both versions return 0.

qrexec and seamless GUI mode worked throughout the test.

## Builds and install

`vm-file-editor.exe` was built with the EWDK through the local Windows build script of qubes-builderv2. A SYSTEM task installed it over the stock file, the qube was rebooted and the hashes were logged ([`runs/l7b-seq-pr21.txt`](runs/l7b-seq-pr21.txt)). Stock was restored afterwards ([`runs/l7b-seq-stockA.txt`](runs/l7b-seq-stockA.txt)).

sha256 of `vm-file-editor.exe`:

- stock QWT 4.3.0-1: `b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca`
- this PR: `d10f72cdd047abd7061e9d0775a0c902928dddfaa76e375c916bc87a7650bd5b`

## Environment

- dom0: bare-metal Qubes OS 4.3.2, Xen 4.19.6 (`xen-hypervisor-4.19.6-7.fc41`), kernel 6.18.64-1.qubes.fc41, `qubes-core-dom0-4.3.53`. The boot_id is `2b9452b8-8c8e-474c-81a2-e988c10e27da`. There is no KSM in dom0, and the test measures pass or fail, not a timing or memory figure.
- Windows qube: Windows 11 Enterprise Evaluation 10.0.26300.9457 with the stock Qubes Windows Tools `qubes-windows-tools-4.3.0-1`, built from the base of this PR. No `FileEditor` value is set, so the PR uses the default editor.
- `release4.3` points to the commit tagged `v4.2.2`. Its file editor sources match `main` ([`release-check.txt`](release-check.txt)).
- Calling qube: Fedora 44. It runs `qvm-open-in-vm <WINDOWS_QUBE> <FILE>`, which is qubes.OpenInVM, with the policy set to allow. In the logs the two names end in `-mgmt` and `-win`.

## Not covered

- A custom `FileEditor` registry value. Only the Notepad default was run live.
- Windows 10 and Server.
- A full QWT installer built from this branch. Only `vm-file-editor.exe` was replaced.

In the stock edit run the editor window title did not contain `notes.txt`, because the stock temporary name is `<GUID>notes.txt`. So Ctrl+End missed and the text was typed at the start of the line. The round trip itself worked.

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

Models used: tests by Claude Opus 5.5, page text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.

Written with AI assistance.
