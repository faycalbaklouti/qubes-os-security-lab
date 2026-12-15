# Plan: QubesOS/qubes-core-agent-windows#21 (vm-file-editor), revision of 15 Dec 2026

Plan and code by Claude Opus 5.5 (the writer while Claude Fable 5.2 access is constrained).

## Problem

In a Windows qube, `qubes.OpenInVM` (`vm-file-editor.exe`) saves the received file under the caller's
name and opens it with `ShellExecuteEx("open")`, which runs `.bat`, `.exe` and other program types. The
posted head (`c37142d9`, written by Gemini 4 Carbon) opens every file in an explicit editor (Notepad by
default), as omeg asked on 10 Dec. On 14 Dec omeg asked for another design, quoted in full:
"Store approved handler associations in the Qubes registry config (executable and potential fixed
arguments). Initialize that list either during QWT setup or on the first run of `vm-file-editor` using the
OS-configured handlers. Blocking potentially dangerous handlers happens here. The list stays immutable
until a QWT update (or a user) changes it. Files without an approved handler are opened in a default text
editor (we can use the current PR version for that). Running handlers should be done via `CreateProcess`
to remove any higher-level logic from it. We should support a scenario where the immediate OS handler
spawns a child or children and exits itself." Commit 1 (missing `\` in the temporary path) stays; he
called it good. Both commits are written again because Gemini wrote them.

## Owner and existing code

- Owner: `wmain()` in `vm-file-editor.c`, the only place that starts the program for a received file.
- Registry config: `CfgReadString()` / `CfgReadMultiString()` (qubes-windows-utils `config.c`) read
  `HKLM\Software\Invisible Things Lab\Qubes Tools\<module>` with a fallback to the root key. There is no
  writer for strings; `CfgEnsureKeyExists()` notes writes need an administrator.
- qrexec-agent starts the service with the logged-on user's token (`exec.c`, `WTSQueryUserToken`).
- No job objects anywhere in QWT today. The first version of this PR had the extension blocklist plus
  `AssocIsDangerous()` that omeg refers to.
- Places this patch will change: `wmain()`; new code for building the list, looking up and starting the
  handler; `vm-file-editor.vcxproj` (`shlwapi.lib`).

## Design, point by point

1. List: key `...\Qubes Tools\vm-file-editor\Handlers`, one `REG_MULTI_SZ` value per extension (`.pdf`):
   the handler's executable, then the arguments of the OS command, verbatim. At run time `%1`, `%L`, `%V`
   become the received file's path and `%*` is dropped; with no placeholder the path is appended quoted.
2. Initialised on the first run, when the `Handlers` key doesn't exist yet: every extension under
   `HKEY_CLASSES_ROOT`, minus the first version's blocklist and what `AssocIsDangerous()` reports; the
   handler comes from `AssocQueryString()` (`ASSOCSTR_EXECUTABLE`, `ASSOCSTR_COMMAND`, the default verb, the
   user's own choices); skipped when the executable is the file itself (`"%1"`) or not an absolute path.
3. vm-file-editor writes the list only when it creates the key; afterwards it only reads it.
4. No entry for the extension: the default text editor, `FileEditor` (`REG_SZ`) or `<System32>\notepad.exe`.
5. `CreateProcess` with the stored executable as `lpApplicationName`.
6. The handler starts suspended inside a job object; vm-file-editor waits for
   `JOB_OBJECT_MSG_ACTIVE_PROCESS_ZERO`, then compares the file and sends it back, as now.

## Options where omeg left a choice

- Where the list is built. A (chosen): first run of vm-file-editor; it sees the user's own default apps and
  needs no installer change, but it can write `HKLM` only with administrator rights (the case in qubes made
  by qvm-create-windows-qube, which turns UAC off); with UAC on nothing is stored and every file opens in
  the text editor. B: QWT setup, as a custom action run as SYSTEM in qubes-installer-qubes-os-windows-tools;
  works with UAC on but sees only machine-wide defaults and needs a second PR. Asked in the reply, with
  whether a QWT update should rebuild the list (the installer could remove the key on upgrade).
- Dangerous handlers: the first version's blocklist and `AssocIsDangerous()`, as omeg suggested ("blocklist
  similar to the first version of this PR can work"). An allow-list of document types was the other
  option; it would leave usable types out and needs its own upkeep.
- Waiting: a job object (chosen) instead of waiting for the first process (main) or polling.

## Not covered, stated in the PR

A handler that passes the file to an instance that is already running (for example Edge) isn't a child
process, so the wait ends when the launcher exits, as on main. Packaged (Store) apps have no command line
for `CreateProcess`, so their types open in the text editor.

## Size and tests

About +150 lines in `vm-file-editor.c`, well over the 30-line guide; the maintainer asked for this design.
No unit tests exist in this repository. EWDK build (`/W4 /WX`), then a Windows 11 qube with stock QWT
4.3.0-1 on Qubes OS 4.3.2: stock, patched and stock again for `.pdf` (Edge), `.docx` (LibreOffice, whose
launcher exits after starting the real process), `.txt` (edit round trip) and `.bat`/`.exe` (text editor);
the stored list after the first run, unchanged after a second run.

## Choice after council round 1 (15 Dec)

A, with the changes in round-1/RESPONSES.md: the list is filled under `Handlers.new` and renamed when complete; each value holds the program and its fixed arguments with `%1` for the file (normalised from `%0`, `%L`, `%V`; `%*` dropped; any other placeholder refuses the handler); programs must be existing absolute local files and not one of the shells, script hosts or loaders; `CreateProcess()` gets the program as `lpApplicationName`. The job wait is its own commit and polls the job once a second after the launcher exits. Where the list is built (first run or QWT setup) and whether an update rebuilds it are asked in the reply (omeg, https://github.com/QubesOS/qubes-core-agent-windows/pull/21#issuecomment-7707470649). Commits `c3eca52`, `de6adce`, `dfa5e47`, tree `a8ea3c53`, +235 -24.

## Choice after council round 2 (15 Dec)

Unchanged design, with the defects the critics found fixed in their owners (round-2/RESPONSES.md): one first run at a time (session mutex), a stale `Handlers.new` deleted first, the list published only after a complete enumeration with every value written; the program from `ASSOCSTR_EXECUTABLE` and used only when the command starts with it; directories and non-.exe programs refused, ten more programs refused; the reader sized to the writer and limited to the `Handlers` key; the launcher's handle closed before the job is polled, and a failed job query fails the call. Commits `ecc1f18`, `510fc4d`, `176d2e2` (tree `ce0bf489`), 283 insertions and 23 deletions against `main`.
