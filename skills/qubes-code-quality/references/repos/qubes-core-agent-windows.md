# qubes-core-agent-windows

| | |
|---|---|
| Family | `windows` ([family guide](../families/windows.md)) |
| Languages | C, PowerShell |
| Test | `build.cmd Release` with the EWDK, then install QWT in a Windows qube |
| Lint | MSVC `/W4 /WX` (`stdc17`) in the project files |
| Reuse | qubes-windows-utils (`log.h`, `qubes-io.h`, `utf8-conv.h`, `exec.h`, `config.h`, `pipe-server.h`, `vchan-common.h`); `win_perror()` for errors |
| Fixtures | none |

## 1. What it is

Windows guest qrexec agent (`qrexec-agent.exe`), data-vchan wrapper (`qrexec-wrapper.exe`), service trigger client (`qrexec-client-vm.exe`), guest setup utilities (`advertise-tools`, `autologon`, `network-setup`, `relocate-dir`), and all 14 Windows qrexec RPC services (`qubes.Filecopy`, `qubes.Clipboard*`, `qubes.OpenInVM`, `qubes.OpenURL`, `qubes.StartApp`, `qubes.VMExec`, etc.) for Qubes Windows Tools on 64-bit Windows 10/11.

## 2. Code style

- Languages and layout: C under `src/` (22 `.c`, 9 `.h`, 22 `.rc`, 4 `.manifest`), PowerShell under `src/qubes-rpc-services/*.ps1` (6 files: `VMExec.ps1`, `VMExec-Decode.ps1`, `get-appmenus.ps1`, `log.ps1`, `set-time.ps1`, `start-app.ps1`), 1 `.bat` (`update-time.bat`), 14 one-line `qubes.*` RPC service descriptors, and VS2022 solution `vs2022/core-agent-windows.sln` (17 `.vcxproj`).
- Line endings: 21 of 22 `.c` files, 9/9 `.h`, 22/22 `.rc`, 6/6 `.ps1`, and 4/4 `.manifest` use **LF** (`git ls-files --eol`). Only `src/autologon/autologon.c`, `.cmd` (3), `.sln` (1), `.vcxproj` (17), and `.filters` (17) use **CRLF**. Preserve each file's existing EOL.
- Formatting: 4-space indentation across `.c`, `.h`, and `.ps1` (5 tab lines in 7,858 `.c` lines). C uses Allman braces (`{` on its own line, 606 Allman vs 11 K&R; K&R appears inside Linux-ported `xutftowcsn` at `src/qubes-rpc-services/file-receiver/unpack.c:52-135`). PowerShell uses K&R braces (8 vs 2). Line length is not enforced (`.c` p50=22, p90=66, p95=81, 5.3% > 80; `.ps1` p90=71).
- Compiler flags: 16 of 17 `.vcxproj` projects compile with `PlatformToolset=v143`, `LanguageStandard_C=stdc17`, `WarningLevel=Level4`, `TreatWarningAsError=true`, `SDLCheck=true`, `CharacterSet=Unicode`. Exception: `vs2022/relocate-dir/relocate-dir.vcxproj` builds a native NT boot-time executable using `PlatformToolset=WindowsApplicationForDrivers10.0` (`Nt*`/`Rtl*` APIs, `src/relocate-dir/main.c`). Use `UNREFERENCED_PARAMETER(...)` (`file-receiver.c:44`) or scoped `#pragma warning(suppress:...)` (`open-url.c:48`) cleanly under `/W4 /WX`.
- Naming and headers: PascalCase functions (`VchanSendMessage`, `SanitizePath`, `ProcessRegularFile`, 164 Pascal vs 8 snake: `snake_case` only in Linux-ported helpers like `register_vchan_connection`, `xutftowcsn`), `g_` globals (`g_DaemonVchan`, `g_untrustedName`, `g_stdin`), camelCase locals/parameters (`incomingDir`, `trustedPath`), `#pragma once` in all 8 headers, mix of `IN`/`OUT`/`OPTIONAL` (259) and newer SAL `_In_`/`_Out_`/`_Inout_`/`_Out_writes_z_` (65, in `qrexec-agent.c`, `qrexec-wrapper.c`, `autologon.c`), Doxygen `/** @brief ... */` in `qrexec-agent.c` and `qrexec-wrapper.c`.
- Error handling and logging: reuse `qubes-windows-utils` (`<log.h>`, `<qubes-io.h>`, `<utf8-conv.h>`, `<exec.h>`, `<config.h>`, `<pipe-server.h>`, `<vchan-common.h>`, `<service.h>`, `<crc32.h>`). Log with `LogVerbose`/`LogDebug`/`LogInfo`/`LogWarning`/`LogError` and `win_perror()`/`win_perror2()` (144 calls); filecopy services report errors with `FcReportError()` (`qopen-in-vm.c:38`) or `SendStatusAndExit()` (`unpack.c:195-202`). PowerShell scripts dot-source `$env:QUBES_TOOLS\qubes-rpc-services\log.ps1` and call `LogError`/`LogDebug` (`start-app.ps1:21,34`). `relocate-dir` uses its own `NtLog()` (`src/relocate-dir/main.c:77`).
- Input validation and reuse:
  - Parse QWT command-line arguments with `GetArgument()` (`<exec.h>`, `QUBES_ARGUMENT_SEPARATOR` `L'|'`) rather than CRT `argv` (`file-receiver.c:43-77`, `qrexec-client-vm.c:43-52`).
  - In `file-receiver/unpack.c`, prefix untrusted filecopy inputs `untrusted*` / `g_untrustedName` and sanitize through `SanitizePath()` (`unpack.c:207-291`: `xutftowcs_path` -> `PathIsRelative` for symlinks -> `PathCchRemoveFileSpec` -> `PathCchCombineEx(..., PATHCCH_ALLOW_LONG_PATHS)` -> `PathCchCanonicalizeEx` -> `PathIsPrefix(incomingDir, trustedPath)`), enforcing `FC_MAX_PATH`, `g_bytesLimit`, `g_filesLimit`.
  - Use `StringCch*`/`PathCch*` with `MAX_PATH_LONG` (`32768`) and `ConvertUTF8ToUTF16`/`ConvertUTF16ToUTF8`. In `VMExec-Decode.ps1:5-31`, validate `^[a-zA-Z0-9._-]*$` and legal `-HH`/`--` escapes, throwing `[DecodeError]`.

## 3. Tests and CI

- GitLab CI (`.gitlab-ci.yml`): includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host-qwt.yml` from `QubesOS/qubes-continuous-integration` (`r4.3:prep:sources-qwt`, `r4.3:build:vm-win10` on `qubes-windows` runner, `r4.3:build:host-qwt`, `r4.3:publish:repo-qwt`). No automated unit test or lint job runs in CI.
- Local Windows build (mounted EWDK ISO, `QUBES_BUILDER` set to `qubes-builderv2`, `powershell-yaml`, parallel sibling repos per `README.md:10-20`):
  - `build.cmd [Release|Debug]`
  - `vs.cmd` (opens `vs2022/core-agent-windows.sln` in Visual Studio)
  - `clean.cmd`
- Verification: no automated test suite in this repo. Test changes end-to-end in a live Windows 10/11 Qubes HVM (`qvm-run`, `qvm-copy-to-vm`, clipboard copy/paste, `qubes.StartApp`, `qubes.OpenURL`, etc.).

## 4. Packaging

- `.qubesbuilder` builds `vs2022/core-agent-windows.sln` and lists all 17 `.exe`, 17 `.pdb`, 6 `.ps1`, 1 `.bat`, and 14 `qubes.*` RPC service descriptors (keep filename case exact for Linux host packaging, see commit `d5082c1`). Each binary carries a `version.rc` including `src/version_common.rc` (uses build-generated `qwt_version.h`).
- Packaged into the installer and ISO by `qubes-installer-qubes-os-windows-tools` (`CoreComponents.wxs`); adding a binary or service requires updating both `.qubesbuilder` here and `CoreComponents.wxs` there.
- `version` (`4.2.2`) is bumped only by maintainers (`marmarek`, `omeg`) in `version X.Y.Z` commits. Do not bump `version` in a PR.

## 5. Commits

- Sample (`git log --since=2024-12-14 --no-merges`, default branch `main`): 16 human commits (3 merges; 0 excluded). Authors: Rafał Wojdyła (13), Marek Marczykowski-Górecki (3).
- Subject length: median 33.0, p90 49, max 64 chars (last 200: median 38.5, p90 58).
- Prefixes: 4/16 (25.0%: `builder:`, `ci:`, `qrexec-agent:`, `network-setup:`, lowercase after colon; last 200: 49.0%, e.g. `qrexec-agent:`, `qrexec-wrapper:`, `file-receiver:`). Unprefixed subjects use capitalized imperative sentences (10/12), except `version 4.2.x`. Zero trailing periods.
- Bodies and trailers: 2/16 have prose bodies (1–3 lines), 11/16 carry only `Signed-off-by:` (all `omeg`), 3/16 empty. Issue refs in last 200 use `QubesOS/qubes-issues#N` or `Fixes QubesOS/qubes-issues#N`. No `Co-authored-by:` tool trailers.
- Signing and granularity: 16/16 (100%) OpenPGP-signed; median 1 file changed (p90 6), zero fixup commits.

## 6. PR descriptions

- Dataset (the PR export, 21 PRs: 13 human merged, 4 human closed, 4 open including 3 AI-assisted): human merged PRs have median 10.0 visible words, p75 18.0, max 78 (values: 0–78; 0 headings, 0 code blocks, 0 folds, 2/13 bullets, 10/13 issue/PR refs).
- Merged examples:
  - [PR #16](https://github.com/QubesOS/qubes-core-agent-windows/pull/16) (2w, omeg): just `Fixes https://github.com/QubesOS/qubes-issues/issues/9841`.
  - [PR #12](https://github.com/QubesOS/qubes-core-agent-windows/pull/12) (10w, omeg): three short bullets (`"Removed all MAX_PATH limitations"`) plus issue link.
  - [PR #6](https://github.com/QubesOS/qubes-core-agent-windows/pull/6) (56w, historicbruno): explains why the old Win32 icon path failed, cites MSDN, and states the exact Win7/Win10 HVM tests run.
- Closed unmerged (4): [PR #13](https://github.com/QubesOS/qubes-core-agent-windows/pull/13) (no consumer for a new idle event), [PR #11](https://github.com/QubesOS/qubes-core-agent-windows/pull/11) (incorporated directly by `omeg`), [PR #2](https://github.com/QubesOS/qubes-core-agent-windows/pull/2) and [PR #3](https://github.com/QubesOS/qubes-core-agent-windows/pull/3) (superseded MinGW/WiX work).
- For our PRs: concise plain paragraphs (not 500-word essays like open PRs #19–#21), `[kind:priority]` title suffix, full test traces in `<details>`, end with `Written with AI assistance.`.

## 7. What reviewers ask for

Primary reviewers are `omeg` and `marmarek`.
- Explicit safe tools over extension denylists and `ShellExecute`: [PR #21](https://github.com/QubesOS/qubes-core-agent-windows/pull/21) (`omeg`: `"an explicit extension blocklist seems like a wrong approach"`, `"I'd rather avoid using ShellExecute altogether"`).
- Reuse `win_perror()` return value and check every error path: [PR #20](https://github.com/QubesOS/qubes-core-agent-windows/pull/20) (`omeg`: `DWORD err = win_perror("ShellExecute failed");`), [PR #7](https://github.com/QubesOS/qubes-core-agent-windows/pull/7) (`marmarek`: five `"missing error check"` comments in `unpack.c` and `clipboard-copy.c`), [PR #11](https://github.com/QubesOS/qubes-core-agent-windows/pull/11) (`marmarek`: `"This leaks documentsPath now."`).
- Proper locking, protocol negotiation, and RPC input filtering: [PR #7](https://github.com/QubesOS/qubes-core-agent-windows/pull/7) (`marmarek`: `"The whole loop should be under the lock."`, `"change the condition to info.version < QREXEC_PROTOCOL_VERSION"`), [PR #11](https://github.com/QubesOS/qubes-core-agent-windows/pull/11) (`omeg`: `"how will it be filtered? Can the source VM write files anywhere?"`).
- Reject unused features without a consumer: [PR #13](https://github.com/QubesOS/qubes-core-agent-windows/pull/13) (`marmarek`: `"Is there any consumer for this event?"`).
- Published OpenPGP signing key and linked issue for features: [PR #1](https://github.com/QubesOS/qubes-core-agent-windows/pull/1) (`marmarek`: `"upload your public key to some keyserver"`), [PR #9](https://github.com/QubesOS/qubes-core-agent-windows/pull/9) (`"opening an issue and linking the PR"`), [PR #15](https://github.com/QubesOS/qubes-core-agent-windows/pull/15) (`For:` vs `Fixes:`).

## 8. Avoid

- Converting LF `.c`/`.h`/`.ps1`/`.rc` files to CRLF, or converting CRLF `.vcxproj`/`.sln`/`.cmd`/`autologon.c` to LF.
- Breaking MSVC `/W4 /WX` (`stdc17`) in the 16 `v143` projects, or calling Win32 user-mode APIs from native NT `relocate-dir`.
- Re-implementing logging, `win_perror()`, UTF-8 conversion, `Qio*`, `MAX_PATH_LONG` path handling, or `GetArgument()` instead of calling `qubes-windows-utils`.
- Extension blocklists or `ShellExecute` on untrusted filenames (PR #21), unchecked return values or missing locks (PR #7), unused infrastructure without a caller (PR #13), or bumping `version`.

## 9. Sources

- Repository: https://github.com/QubesOS/qubes-core-agent-windows (read `main` at `02d51a15f6`, 2026-12-14).
- CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-host-qwt.yml` at `47b178b`).
- PR dataset:  (21 PRs, collected 2026-12-14); computed stats in `data/code_style.json`, `data/git_commits.json`, .
- Referenced PRs: #1, #2, #3, #6, #7, #9, #11, #12, #13, #15, #16, #19, #20, #21.
