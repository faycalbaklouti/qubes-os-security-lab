# QubesOS/qubes-core-agent-windows#21: end-to-end test of the approved-handler design

With stock Qubes Windows Tools 4.3.0, a qube that may open files in a Windows qube made it run a batch file, a program and a script it sent. With this series those files open in the text editor, documents open in the applications Windows has for them, and edits come back to the calling qube.

The series tested is `ecc1f18`, `510fc4d` and `176d2e2` on top of the main branch at `02d51a15`. Its tree is `ce0bf489f632c35748e087e0f7594f02e29ee4f4`. It replaces the PR's earlier head `c37142d9`, whose record is in [the earlier proof folder](../QubesOS__qubes-core-agent-windows__21/README.md).

## Environment

| | |
|---|---|
| Host | Qubes OS 4.3.2 on bare metal, Xen 4.19.6, dom0 kernel 6.18.66-2, `qubes-core-dom0-4.3.53-1` |
| Windows qube | Windows 11 Enterprise Evaluation 26H2, build 26300.9457, standalone, 4 GB, 4 vCPUs, no net qube, Qubes Windows Tools 4.3.0, Microsoft Edge 152, LibreOffice 26.8.3, UAC off (as `qvm-create-windows-qube` sets it) except in the UAC run |
| Calling qube | Fedora 44 AppVM; a policy line allows `qubes.OpenInVM` from it to the Windows qube |
| Build | EWDK with qubes-builderv2's local Windows build script, MSVC `/W4 /WX`: each commit in Release, the last one also in Debug, 0 warnings and 0 errors ([`build/run-build.log`](build/run-build.log)). The same build VM built `main` with 0 warnings at 11:18 UTC ([`build/main-build-summary.log`](build/main-build-summary.log)); the first step of `run-build.log`, a second `main` build, failed at once because it ran into a leftover build and isn't a result |

A SYSTEM script in the Windows qube replaced only `vm-file-editor.exe`, and put the stock file back for the last run.

| `vm-file-editor.exe` | sha256 |
|---|---|
| stock Qubes Windows Tools 4.3.0 | `b697880d6a25251223b3c21157140e17d46c33d9af97437184f24a3bec2759ca` |
| this series, Release | `8d31174720360b9732771ed7619553b224c0f71eaac45466ea3c98eebe3c78ed` |

## How it was run

[`scripts/run-pr21.sh`](scripts/run-pr21.sh) runs in dom0 and sends one file per step from the Fedora qube with `qvm-open-in-vm`. It waits up to 45 seconds for a window with the file's name and lists the processes in the Windows qube. Then it does one of three things. For an edit, [`scripts/edit.sh`](scripts/edit.sh) clicks the window and types a line with real input through the Qubes GUI, then presses Ctrl+S and Alt+F4. For a close, it only presses Alt+F4. For an end, it ends the test processes. If the call is still open 90 seconds later, the test ends the remaining test processes. "Edit came back" compares the file the calling qube has after the call with the one it sent.

The test files are in [`files/`](files/). `payload.bat` writes `whoami` to a marker file and starts Calculator, `tool.exe` is a copy of the qube's own `calc.exe`, and `test.rcawvbs` is a test file type that [`scripts/regtypes.ps1`](scripts/regtypes.ps1) maps to `wscript.exe` before the first run.

## Stock Qubes Windows Tools 4.3.0

| file sent | what opened it | marker of a program that ran | caller exit | edit came back |
|---|---|---|---|---|
| `payload.bat` (batch file: whoami to a marker, then start calc.exe) | CalculatorApp.exe | rcaw-bat-ran.txt: host\user | 0 | no |
| `tool.exe` (a copy of C:\Windows\System32\calc.exe) | CalculatorApp.exe | - | 0 | no |
| `test.rcawvbs` (test type mapped to wscript.exe before the first run) | nothing | rcaw-vbs-ran.txt: wscript ran the received file | 0 | no |
| `report.pdf` (Edge not running) | nothing | - | 7 | no |
| `letter.docx` (edited in LibreOffice, saved, closed) | swriter.exe; soffice.exe; soffice.bin (LibreOffice 26.8 Document Recovery) | - | 255 (ended by the test) | no |
| `notes.txt` (edited, saved, closed) | nothing | - | 7 | no |
| `x.bat.` (name with a trailing dot) | CalculatorApp.exe | rcaw-bat-ran.txt: host\user | 0 | no |
| `a.pdf:b.bat` (name with an NTFS stream) | a window titled with the path | - | 124 (ended by the test) | no |

On this Windows image the stock service doesn't open `report.pdf` or `notes.txt` at all. `ShellExecuteEx()` gets no process back (Windows asks which app to use for the PDF, and `.txt` belongs to the packaged Notepad), so the service exits with `ERROR_UNIDENTIFIED_ERROR`, 7 at the caller, and deletes the file. LibreOffice opened `letter.docx`, but showed its document recovery dialog, left from an earlier test run, so that edit isn't a result. The stock run again at the end has the `.docx` edit. `a.pdf:b.bat` is written as the stream `b.bat` of the file `a.pdf`, and Windows' "cannot find" dialog kept the stock service waiting.
