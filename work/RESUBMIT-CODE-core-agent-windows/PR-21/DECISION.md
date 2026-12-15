# QubesOS/qubes-core-agent-windows#21: decision

Decision: **rewrite, to the design omeg asked for on 14 Dec.** The posted commits were written by Gemini 4 Carbon and implement omeg's 10 Dec request (every file in an explicit editor), which he replaced on 14 Dec with a list of approved OS handlers. Claude Opus 5.5 (the writer while Claude Fable 5.2 access is constrained) writes the three commits again. One point omeg left open goes to him as a question in the reply.

## State of the PR when read (15 Dec 2026, snapshot 09:56 UTC, unchanged since 14 Dec 21:05)

- Open, title `vm-file-editor: fix temp path separator and use an explicit editor [sec:mid]`, branch `fix/vm-file-editor-no-programs`, two commits on `main` `02d51a15`: `3705af15` (temporary path separator, with a `Co-authored-by` tool trailer) and `c37142d9` (explicit editor), +110 -26.
- omeg, 10 Dec 18:30 UTC: no extension blocklist and no `ShellExecute`; open files in an explicit editor, Notepad by default, configurable. We pushed that.
- omeg, 14 Dec 17:14 UTC (https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649): keep opening documents with the OS handlers so PDF and DOCX work, guarded against the blocklist going out of date: store approved handler associations (executable and fixed arguments) in the Qubes registry config; build the list at QWT setup or on the first run of vm-file-editor from the OS handlers, blocking dangerous handlers there; keep it unchanged until a QWT update or the user changes it; open files without an approved handler in the text editor (the current PR code); run handlers with `CreateProcess`; support a handler that starts children and exits. We haven't answered yet.
- Fixes QubesOS/qubes-issues#11364.
- Attribution: patch and text by Gemini 4 Carbon (10 Dec), verification by Claude Opus 5.5 (L7b).

## Owner note (code skill C1.2)

1. Owner: `wmain()` in `vm-file-editor.c`, the only place that starts the program for a received file.
2. Existing helpers: `CfgReadString()` and `CfgReadMultiString()` (registry config, HKLM, root-key fallback), `win_perror()`/`win_perror2()`, the posted text-editor code (FileEditor, Notepad default). qubes-windows-utils has no string writer.
3. Siblings: qrexec-agent reads its Autostart list with `CfgReadMultiString()`; no job objects anywhere in QWT.
4. Places this patch changes: `GetTempFilePath()` (one format string), `wmain()`, five new functions (`IsInList()`, `IsDangerousHandler()`, `ApproveSystemHandlers()`, `BuildCommandLine()`, `GetEditorCommandLine()`), and `vm-file-editor.vcxproj` (`shlwapi.lib`).

## What is written, by omeg's points

| omeg, 14 Dec | in the revision |
|---|---|
| approved associations in the Qubes registry config, executable and fixed arguments | `HKLM\...\Qubes Tools\vm-file-editor\Handlers`, one `REG_MULTI_SZ` per extension: the program, then its arguments with `%1` for the file |
| built at QWT setup or on the first run from the OS handlers, dangerous ones blocked there | first run: every extension under `HKEY_CLASSES_ROOT`, the user's `open` command from `AssocQueryString()`; refused: the first version's type list, `AssocIsDangerous()`, shells, script hosts and loaders by program name, programs that aren't existing absolute local files (which covers `"%1"`), and commands with placeholders other than the file; filled under `Handlers.new` and renamed when complete |
| unchanged until a QWT update or the user changes it | vm-file-editor never writes an existing list |
| no approved handler: the default text editor (current PR code) | `FileEditor`, else `<System32>\notepad.exe` |
| run handlers with `CreateProcess` | `CreateProcess()` with the program as `lpApplicationName` |
| a handler that starts children and exits | third commit: a job object; after the launcher exits, vm-file-editor waits until no process of the job is left |

The first commit stays a one-line fix of the temporary path (omeg: "the temp path fix is good"); the buffer already had room for the separator, so the posted `+ 1` is gone.

## Open point for omeg (reply)

omeg allowed either place for building the list. The revision builds it on the first run, which sees the user's own default apps and needs no installer change. It needs write access to HKLM: qubes made by qvm-create-windows-qube have UAC off and the user can write it (measured on the test qube); with UAC on, nothing is stored and every file opens in the text editor. Whether he prefers the installer, and whether a QWT update should rebuild the list, are the questions in `reply.txt`.

## Size

`git diff --shortstat 02d51a15`: posted head 2 files, 110 insertions, 26 deletions; revision 2 files, 283 insertions, 23 deletions (commits `ecc1f18` +1 -1, `510fc4d` +247 -24, `176d2e2` +38 -1; tree `ce0bf489`). It grows because omeg asked for a larger design; the comment wasn't about size or duplication (C6.4 doesn't apply). The posted filename changes (`:` replaced, dot-only names refused) are dropped: with the list, no such name reaches a handler that runs the file (round-1 RESPONSES.md).

## Records

- Plan, council: `PLAN.md`; `COUNCIL/RESUBMIT-CODE-core-agent-windows-21/` (round 1 plan, answered in its RESPONSES.md).
- Proof of the posted head: tracker `proofs/QubesOS__qubes-core-agent-windows__21/` at `0d5031a4`.

## After council round 2 (15 Dec)

GPT 6.3 Astra and Gemini 4 Neon found defects in the new code, all fixed where the state lives (round-2/RESPONSES.md): one first run at a time (a session mutex), a stale `Handlers.new` deleted before building, the list published only after a complete enumeration with every value written; the program taken from `AssocQueryString(ASSOCSTR_EXECUTABLE)` and used only when the command starts with it, instead of `PathGetArgs()`; directories and programs that aren't .exe files refused, and ten more programs refused; the reader sized to the writer and limited to the `Handlers` key; the launcher's handle closed before the job is polled, and a failed job query fails the call. The program table at the top of this file still holds; the list is built in `ApproveSystemHandlers()` and read in `GetEditorCommandLine()`.

Final series: `ecc1f18233a1f679a5cd9a783b9d059ae7961aa4`, `510fc4d15dd9ada51455444c964079acd088a98e`, `176d2e22d2000a13a9aff1756abc3a4bdea3a2c3`, tree `ce0bf489f632c35748e087e0f7594f02e29ee4f4`. Each commit builds with the EWDK (Release, 0 warnings); the last one also in Debug.
