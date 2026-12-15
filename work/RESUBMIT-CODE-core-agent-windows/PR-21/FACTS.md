# Facts for the PR text: QubesOS/qubes-core-agent-windows#21 (revision of 15 Dec 2026)

For the prose step (D1 fact list). Every fact is from the final series `ecc1f18233a1f679a5cd9a783b9d059ae7961aa4`, `510fc4d15dd9ada51455444c964079acd088a98e`, `176d2e22d2000a13a9aff1756abc3a4bdea3a2c3` (tree `ce0bf489f632c35748e087e0f7594f02e29ee4f4`), its council record and the proof page. Placement: V visible, F fold, P proof page only, X leave out. PROOF_URL is replaced by the publisher with the permalink of `proofs/QubesOS__qubes-core-agent-windows__21-handlers/README.md`.

## Title

`vm-file-editor: open files only with approved handlers [sec:mid]` (the subject of the main commit plus the tag the judge set on 14 Dec; the judge decides whether the posted title changes).

## Symptom (V)

- A qube allowed to call `qubes.OpenInVM` on a Windows qube can make that qube run a program it sends. In the live run with stock Qubes Windows Tools 4.3.0, `payload.bat` ran (it wrote a marker file as `host\user` and started Calculator), a copy of `calc.exe` sent as `tool.exe` ran, a file of a test type that Windows maps to `wscript.exe` ran as a script (it wrote its marker), and `x.bat.` with a trailing dot ran as the batch file (proof, stock table).

## Security grounds (V, first lines of the body, as the judge set them on 14 Dec)

- Attacker: a qube that the qrexec policy allows to call `qubes.OpenInVM` in the Windows qube; it controls the file's name and content.
- Boundary: the Windows qube. The caller is meant to get its file opened in a viewer or editor, and instead gets its program or script run there as the logged-on Windows user (an administrator: qubes made by `qvm-create-windows-qube` have UAC off).
- Precondition: a Windows qube with Qubes Windows Tools, and a policy that allows the call or a user who confirms the prompt.
- Shown: the stock run above, on Qubes OS 4.3.2 with stock Qubes Windows Tools 4.3.0.

## Cause (V, one sentence)

- vm-file-editor saved the received file under the caller's name and opened it with `ShellExecuteEx()` and the `open` verb, which runs programs and scripts. Separately, the temporary path lacked a separator, so the file was written next to its temporary directory (commit 1, which omeg called good on 10 Dec).

## The change, by omeg's six points of 14 Dec (V as a short list or two short paragraphs; the writer decides)

1. Approved handlers are stored in the Qubes registry config: `HKLM\Software\Invisible Things Lab\Qubes Tools\vm-file-editor\Handlers`, one `REG_MULTI_SZ` value per extension, holding the program and its fixed arguments, with `%1` where the file goes.
2. The list is built on the first run of vm-file-editor from the handlers Windows has for each file type (the user's default apps included). It leaves out the file types the first version of the PR blocked and those `AssocIsDangerous()` reports, script hosts and loaders by program name, programs that aren't `.exe` files or existing local absolute paths, and commands that need more than the file's path. The list is filled under `Handlers.new` and renamed when complete; one run at a time builds it.
3. Later runs only read the list, so file types and handlers Windows gets later aren't approved until the key is removed.
4. A file without an approved handler opens in the text editor: `FileEditor` in the registry config, or `<System32>\notepad.exe` (the previous version of the PR).
5. The handler runs with `CreateProcess()`, with the stored program as the application name.
6. The handler runs in a job object; after it exits, vm-file-editor waits until no process of the job is left, checking once a second (commit 3), then sends the file back if it changed.

## Why this design (V, one sentence; the rest is in the reply)

- It is the design omeg proposed on 14 Dec (https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649). Of his two options for building the list, it uses the first run: that also sees applications installed after Qubes Windows Tools, such as LibreOffice, and needs no installer change. The reply asks him which he prefers.

## Verification (V, one or two sentences plus the link; tables and traces in folds)

- Built with the EWDK through qubes-builderv2's local Windows build script: each commit in Release, the last one also in Debug, MSVC `/W4 /WX`, 0 warnings, 0 errors.
- Live: RESULTS_PENDING (filled in from the patched, UAC and stock-again runs).

## Limits (V: at most one; the rest P)

- With UAC on, vm-file-editor can't write the list to HKLM, so every file opens in the text editor (UAC_RESULT_PENDING).
- A handler whose command has another placeholder, such as `%u`, isn't approved, so that type opens in the text editor (the critic says Word registers `/o "%u"`; not checked, no Microsoft Office in the test qube).
- A handler that passes the file to an instance that is already running (Edge when it is open) exits at once, so vm-file-editor stops waiting, as it did before.
- A handler that keeps a background process running keeps the call open until that process exits.
- `%1` is replaced as it stands, as `ShellExecuteEx()` did, so a handler that registers an unquoted `%1` and splits its command line gets a path with spaces in two pieces if the user's profile path has a space.
- Not tested (P): Windows 10 and Windows Server; a full installer built from this branch.

## References (V, trailer)

- `Fixes QubesOS/qubes-issues#11364`
- omeg, 10 Dec: https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7596285880; 14 Dec: https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649 (X in the body; for the judge).

## Models used (V, the line before `Written with AI assistance.`)

From the lane and council records: finding: no model is recorded for it (`RESUBMIT-ATTRIB/attribution.json` lists none); verification: Claude Opus 5.5 (the earlier head in lane L7b, this series in this lane); patch: Claude Opus 5.5 (this series; the earlier head by Gemini 4 Carbon is replaced); review: GPT 6.3 Astra and Gemini 4 Neon (council rounds 1 to 3), Claude Opus 5.5 in round 1 (the author's own family, not counted as independent), REVIEW_PENDING for the shape round; text: Claude Opus 5.5 (commit messages, reply, this fact list) and the model of the prose step for the body.
