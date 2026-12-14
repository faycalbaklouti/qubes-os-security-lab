# qubes-windows-utils

| | |
|---|---|
| Family | `windows` ([family guide](../families/windows.md)) |
| Languages | C |
| Test | `build.cmd Release` with the EWDK |
| Lint | MSVC `/W4 /WX` |
| Reuse | `StringCch*`/`StringCb*`/`PathCch*` with `MAX_PATH_LONG`; `MultiByteToWideChar(..., MB_ERR_INVALID_CHARS, ...)` |
| Fixtures | none |

## 1. What it is

Shared Win32 C utility library (`windows-utils.dll` and `windows-utils.lib`) linked by `qubes-core-agent-windows`, `qubes-gui-agent-windows`, `qubes-core-qubesdb`, and `qubes-core-vchan-xen`. It provides structured logging (`Log*`, `win_perror*`), registry configuration (`Cfg*`), exact pipe/file I/O (`Qio*`), UTF-8/UTF-16 conversion, process launching and `|`-separated argument parsing (`exec.h`), named-pipe server (`Qps*`), Windows service wrapper (`SvcMainLoop`), vchan wrappers (`Vchan*`), circular buffers (`Cmq*`), CRC32, and qrexec wire structs.

## 2. Code style

- Languages and layout: C only: 15 public headers under `include/` (`buffer.h`, `config.h`, `crc32.h`, `error.h`, `exec.h`, `getopt.h`, `list.h`, `log.h`, `pipe-server.h`, `qrexec.h`, `qubes-io.h`, `qubes-string.h`, `service.h`, `utf8-conv.h`, `vchan-common.h`), 14 `.c` files and `version.rc` under `src/`, and single VS2022 project `vs2022/windows-utils/windows-utils.vcxproj`.
- Line endings: **100% LF** across all `.c` (14/14), `.h` (15/15), and `src/version.rc` (`git ls-files --eol`). Only `.cmd` (3), `.sln` (1), `.vcxproj` (1), and `.filters` (1) use **CRLF**. Never convert `.c`/`.h` here to CRLF.
- Formatting: 4-space indentation (0 tabs in `.c`/`.h`), Allman braces (`{` on its own line, 338 Allman vs 0 K&R in `.c`, 22 vs 0 in `.h`). Line length is not enforced (`.c` p50=23, p90=67, p95=82, 5.4% > 80; `.h` p90=68, p95=82).
- Compiler flags: `vs2022/windows-utils/windows-utils.vcxproj` compiles with `PlatformToolset=v143`, `LanguageStandard_C=stdc17`, `WarningLevel=Level4`, `TreatWarningAsError=true`, `SDLCheck=true`, `CharacterSet=Unicode`.
- Exports, naming, and headers: every public header uses `#pragma once`, `extern "C"`, and the `WINDOWSUTILS_API` (`__declspec(dllexport)`/`__declspec(dllimport)`) macro (`include/log.h:28-32`). Public functions use module-prefixed PascalCase (`CfgReadString`, `QioWriteBuffer`, `QpsCreate`, `CmqCreate`, `SvcMainLoop`, `VchanSendBuffer`, `ErrRegisterUEF`, `MultiStrSize`; 161 Pascal vs 6 snake); file-scope globals use `static ... g_*` (`src/log.c:34-40`, `src/utf8-conv.c:26-27`); parameters use `IN`/`OUT`/`OPTIONAL` (443 occurrences) and camelCase (`bufferSize`, `cchModuleName`, `outputUtf16`).
- Error handling and logging: return Win32 `DWORD` (`ERROR_SUCCESS`, `ERROR_OUTOFMEMORY`, `ERROR_INVALID_PARAMETER`, `ERROR_DATATYPE_MISMATCH`) or `BOOL`, setting `SetLastError(status)` where callers check it (`src/config.c:60`), with single-exit `goto cleanup`/`goto end` blocks (`src/log.c:106`, `src/pipe-server.c:134`). Log via `Log*` and `win_perror()`/`win_perror2()`, except `src/config.c` which must not call `Log*` because logger initialization reads registry config via `Cfg*` (`src/config.c:30`).
- Validation and safe helpers: use `StringCch*`/`StringCb*`/`PathCch*` with `MAX_PATH_LONG` (`32768`, `include/qubes-io.h:35`), `MultiByteToWideChar(..., MB_ERR_INVALID_CHARS, ...)` and `WideCharToMultiByte(..., WC_ERR_INVALID_CHARS, ...)` (`src/utf8-conv.c:33,52`), `CONVERT_MAX_BUFFER_LENGTH` (`65536`), and `QUBES_ARGUMENT_SEPARATOR L'|'` (`include/exec.h:36`). Prefer caller-supplied buffers (`ConvertUTF8ToUTF16`) over non-thread-safe `*Static` variants (`include/utf8-conv.h:39`).
- Comments: GPLv2 header, `//` comments explaining API contracts in `include/*.h` and Doxygen `/** @brief ... */` in `include/qubes-string.h`.

## 3. Tests and CI

- GitLab CI (`.gitlab-ci.yml`): includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host-qwt.yml` from `QubesOS/qubes-continuous-integration` (`r4.3:prep:sources-qwt`, `r4.3:build:vm-win10` on `qubes-windows` runner, `r4.3:build:host-qwt`, `r4.3:publish:repo-qwt`). No automated unit tests or linters run in CI.
- Local Windows build (mounted EWDK ISO, `QUBES_BUILDER` set to `qubes-builderv2`, `powershell-yaml`, parallel sibling repos per `README.md:10-20`):
  - `build.cmd [Release|Debug]`
  - `vs.cmd` (opens `vs2022/windows-utils.sln`)
  - `clean.cmd`
- Verification: no unit test suite in this repo. Rebuild dependent QWT components (`core-agent-windows`, `gui-agent-windows`, `core-qubesdb`) and exercise changed APIs in a live Windows 10/11 HVM.

## 4. Packaging

- `.qubesbuilder` builds `vs2022/windows-utils.sln` and exports `bin:` (`windows-utils.dll`), `lib:` (`windows-utils.lib`), `pdb:` (`windows-utils.pdb`), and all 15 headers under `inc:`. Adding a public header requires listing it in `.qubesbuilder` `inc:`.
- Packaged into the installer by `qubes-installer-qubes-os-windows-tools` (`CoreComponents.wxs`).
- `version` (`4.2.2`) is bumped only by maintainers (`marmarek`, `omeg`) in `version X.Y.Z` commits. Do not bump `version` in a PR.

## 5. Commits

- Sample (`git log --since=2024-12-14 --no-merges`, default branch `main`): 13 human commits (0 merges; 0 excluded). Authors: Rafał Wojdyła (10), Marek Marczykowski-Górecki (3).
- Subject length: median 22, p90 32, max 32 chars (last 200, n=192: median 32, p90 50).
- Prefixes: 5/13 (38.5%: `builder:`, `log:`, `ci:`, `config:`, `pipe-server:`, lowercase after colon; last 200: 52.6%, dominated by `log:`, `pipe-server:`, `config:`, `exec:`). Unprefixed subjects use capitalized imperative sentences (6/8), except `version 4.2.x`. Zero trailing periods.
- Bodies and trailers: 0/13 prose bodies; 10/13 carry only `Signed-off-by:` (all `omeg`), 3/13 empty (`marmarek`). No `Co-authored-by:` tool trailers.
- Signing and granularity: 13/13 (100%) OpenPGP-signed; median 1 file changed (p90 2).

## 6. PR descriptions

- Dataset (the PR export, 11 PRs: 8 human merged, 1 human closed, 2 open AI-assisted): human merged PRs have median 3.5 visible words, p75 16.8, max 43 (values: 0, 2, 3, 3, 4, 16, 19, 43; 0 headings, 0 code blocks, 0 folds, 2/8 bullets, 5/8 issue/PR refs).
- Merged examples:
  - [PR #4](https://github.com/QubesOS/qubes-windows-utils/pull/4) (43w, marmarek): explains why `LOG_LEVEL` should not be defined in `log.h` (`"Only enum values are used, not a global variable"`).
  - [PR #5](https://github.com/QubesOS/qubes-windows-utils/pull/5) (19w, omeg): five short bullets (`"Removed all MAX_PATH limitations"`, `"Fixed compiler warnings, increased warning level"`) plus issue link.
  - [PR #7](https://github.com/QubesOS/qubes-windows-utils/pull/7) (4w, omeg): `"Useful for performance testing"`.
- Closed unmerged: [PR #2](https://github.com/QubesOS/qubes-windows-utils/pull/2) (superseded MinGW WiX fragments).
- Counterexamples: open external AI-assisted PRs #9 (385w) and #11 (524w) are far longer than the 3.5w maintainer median. Keep our visible text concise, use `[kind:priority]` title suffix, fold full traces in `<details>`, and end with `Written with AI assistance.`.

## 7. What reviewers ask for

History is mostly maintainer-authored (`omeg` 5 merged, `marmarek` 3 merged), with `marmarek` reviewing cross-repo build and header issues.
- Keep headers clean (no accidental global definitions or duplicate symbols across consumers): [PR #4](https://github.com/QubesOS/qubes-windows-utils/pull/4) (`"Only enum values are used, not a global variable"`).
- No `MAX_PATH` limits and zero `/W4 /WX` compiler warnings: [PR #5](https://github.com/QubesOS/qubes-windows-utils/pull/5) (`"Removed all MAX_PATH limitations"`, `"Fixed compiler warnings, increased warning level"`).
- Coordinate dependent QWT repos explicitly (`Requires` / `Depends on` links) when adding or changing library APIs: [PR #6](https://github.com/QubesOS/qubes-windows-utils/pull/6), [PR #1](https://github.com/QubesOS/qubes-windows-utils/pull/1).

## 8. Avoid

- Converting LF `.c`/`.h` files to CRLF, or introducing MSVC `/W4 /WX` (`stdc17`) warnings.
- Calling `Log*` inside `src/config.c` (causes recursion during logger initialization, `src/config.c:30`).
- Defining globals in `include/*.h` (PR #4) or breaking `WINDOWSUTILS_API` ABI across consumers (`core-agent-windows`, `gui-agent-windows`, `core-qubesdb`, `core-vchan-xen`).
- Re-introducing `MAX_PATH` buffers instead of `MAX_PATH_LONG` (`32768`), forgetting `.qubesbuilder` `inc:` for new headers, or bumping `version` in a PR.

## 9. Sources

- Repository: https://github.com/QubesOS/qubes-windows-utils (read `main` at `4bc6bebc82`, 2026-12-14).
- CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-host-qwt.yml` at `47b178b`).
- PR dataset:  (11 PRs, collected 2026-12-14); computed stats in `data/code_style.json`, `data/git_commits.json`, .
- Referenced PRs: #1, #2, #4, #5, #6, #7, #9, #10, #11.
