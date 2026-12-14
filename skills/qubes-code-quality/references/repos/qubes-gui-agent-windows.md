# qubes-gui-agent-windows

| | |
|---|---|
| Family | `windows` ([family guide](../families/windows.md)) |
| Languages | C |
| Test | `build.cmd Release` with the EWDK, then a Windows qube with the agent |
| Lint | MSVC `/W4 /WX` |
| Reuse | `VchanReceiveBuffer()`, `IS_RESOLUTION_VALID()`, `NUM_PAGES`; checks where input enters (`HandleKeypress()`) |
| Fixtures | the helper programs in `test/` (`dump-windows`, `test-window`) |

## 1. What it is

Windows guest GUI agent (`gui-agent.exe`), session watchdog service (`gui-watchdog.exe`), and diagnostic window dumper (`dump-windows.exe`) for Qubes Windows Tools on 64-bit Windows 10/11. It captures the desktop via DXGI Output Duplication, shares framebuffer pages with the GUI domain via Xen grants, and translates GUI daemon vchan messages into Win32 input and window events.

## 2. Code style

- Languages and layout: C under `gui-agent/` (11 `.c`, 11 `.h`), `watchdog/watchdog.c`, and `test/dump-windows/dump-windows.c`; small standalone helpers in `test/test-window/test-window.cpp` and `test/pattern-generator/pattern-generator.cs`; VS2022 projects under `vs2022/`.
- Line endings: 10 of 11 `.c` files and 10 of 12 `.h` files use LF (`git ls-files --eol`). Only `gui-agent/resource.h`, `include/common.h`, `test/dump-windows/dump-windows.c`, `.cmd`, `.sln`, `.vcxproj`, and `.filters` use CRLF. Keep each file's existing line endings.
- Formatting: 4-space indentation in all `.c`/`.cpp`/`.cs` files (0 tabs in `.c`), Allman braces (`{` on its own line, 395 Allman vs 0 K&R in `.c`), no formatter config. Note `gui-agent/capture.h:37-68` uses tabs in struct fields. Line length is not enforced (`.c` p50=28, p90=83, p95=98, 11.1% > 80); wrap long calls cleanly.
- Compiler flags: `vs2022/gui-agent/gui-agent.vcxproj` compiles with `PlatformToolset=v143`, `LanguageStandard_C=stdc17`, `WarningLevel=Level4`, `TreatWarningAsError=true`, `SDLCheck=true`, `CharacterSet=Unicode`. `watchdog.vcxproj` and `dump-windows.vcxproj` use `WarningLevel=Level3` without `/WX`.
- Naming and headers: PascalCase functions (`HandleKeypress`, `SendScreenGrants`, `SetVideoMode`), `g_` prefix for globals (`g_Vchan`, `g_ScreenWidth`, `g_csWatchedWindows`), camelCase locals/parameters (`configureMsg`, `inputEvent`), `IN`/`OUT`/`OPTIONAL` annotations (`gui-agent/vchan-handlers.c:96,177`), `#pragma once` in headers, and `static_assert` for wire invariants (`gui-agent/send.c:38`).
- Error handling and logging: use `LogVerbose`/`LogDebug`/`LogInfo`/`LogWarning`/`LogError` and `win_perror()`/`win_perror2()` from `qubes-windows-utils` (`<log.h>`). Return Win32 `DWORD`/`ULONG` (`ERROR_SUCCESS`, `ERROR_UNIDENTIFIED_ERROR`, `ERROR_INVALID_PARAMETER`) or `HRESULT` in DXGI code (`gui-agent/capture.c:45-184`), with `goto end`/`goto fail` cleanup.
- Input validation and reuse: read vchan messages through `VchanReceiveBuffer()` (`gui-agent/vchan-handlers.c:56,68`), validate screen sizes with `IS_RESOLUTION_VALID()` (`include/common.h:50`, `gui-agent/vchan-handlers.c:478`), bound grant counts with `MAX_GRANT_REFS_COUNT` (`gui-agent/send.c:54`), reuse `NUM_PAGES` from `qubes-gui-protocol.h` (PR #15), and discard unknown message bodies using `header.untrusted_len` (`gui-agent/vchan-handlers.c:626-635`). Put validation at the message handler entry point (`HandleKeypress()`, PR #16).
- Comments: GPLv2 file header, `//` comments for why and quirks, keep unresolved `// TODO:` and `// FIXME:` comments (`gui-agent/main.c:55,77,86`).

## 3. Tests and CI

- GitLab CI (`.gitlab-ci.yml`): includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host-qwt.yml` from `QubesOS/qubes-continuous-integration`, which runs `r4.3:prep:sources-qwt`, `r4.3:build:vm-win10` (on `qubes-windows` runner), `r4.3:build:host-qwt`, and `r4.3:publish:repo-qwt`. No automated lint or unit test job runs in CI.
- Local Windows build (requires mounted Microsoft EWDK ISO, `QUBES_BUILDER` set to `qubes-builderv2`, `powershell-yaml`, and sibling repos laid out per `README.md:10-20`):
  - `build.cmd` (or `build.cmd Debug` / `build.cmd Release`)
  - `vs.cmd` (opens `vs2022/gui-agent-windows.sln` in Visual Studio with build environment)
  - `clean.cmd`
- Verification: no automated test suite (`test/` holds manual diagnostic tools: `dump-windows`, `test-window`, `pattern-generator`). Test changes live on both Windows 10 and Windows 11 Qubes HVMs (seamless and fullscreen modes) and check frame rate if touching `capture.c`.

## 4. Packaging

- `.qubesbuilder` builds `vs2022/gui-agent-windows.sln` and exports `bin:` (`dump-windows.exe`, `gui-agent.exe`, `gui-watchdog.exe`) and matching `pdb:` files. Keep `.qubesbuilder` and `vs2022/` projects in sync when adding binaries.
- No RPM, Debian, or Arch packaging lives here; binaries are bundled into the installer and ISO by `qubes-installer-qubes-os-windows-tools`.
- `version` (currently `4.2.3`) is bumped only by maintainers (`marmarek`, `omeg`) in standalone `version X.Y.Z` commits. Do not edit `version` in a PR.

## 5. Commits

- Sample (`git log --since=2024-12-14 --no-merges`, default branch `master`): 11 human commits (plus 1 merge; 4 commits by `hippalectryon-0` excluded). Authors: Marek Marczykowski-Górecki (6), Rafał Wojdyła (5).
- Subject length: median 22, p90 43, max 44 chars (last 200 human commits, n=196: median 33, p90 50).
- Prefixes: 2/11 (18.2%: `builder:`, `ci:`, lowercase after colon; last 200: 21.4%, e.g. `gui-agent:`, `capture:`, `watchdog:`). Unprefixed subjects use capitalized imperative sentences (`Connect vchan to GUI domain instead of dom0`), except `version X.Y.Z`. No trailing periods (0/11).
- Bodies and trailers: 2/11 have prose bodies (4–7 lines explaining why, e.g. `5f7f503`, `b904d94`), 5/11 have only `Signed-off-by:` (all `omeg`; not required for contributors), 4/11 empty. Issue references use `Fixes QubesOS/qubes-issues#N`. No `Co-authored-by:` tool trailers.
- Signing and granularity: 11/11 (100%) OpenPGP-signed; median 1 file changed (p90 3), zero fixup commits.

## 6. PR descriptions

- Dataset (the PR export, 16 PRs: 10 human merged, 3 excluded AI-assisted merged, 1 human closed, 2 open): human merged PRs have median 9.5 visible words, p75 19.0, max 189 (range 0–189; 0 headings, 0 code blocks, 0 folds, 1/10 bullets, 5/10 issue links).
- Merged examples:
  - [PR #14](https://github.com/QubesOS/qubes-gui-agent-windows/pull/14) (60w, marmarek): plain paragraph explaining why protocol versions stay hardcoded (`"Rebuilding with newer headers should not automatically declare newer version as supported"`).
  - [PR #7](https://github.com/QubesOS/qubes-gui-agent-windows/pull/7) (20w, marmarek): one sentence plus `Fixes QubesOS/qubes-issues#10043` (`"control connection had still hardcoded dom0"`).
  - [PR #6](https://github.com/QubesOS/qubes-gui-agent-windows/pull/6) (189w, omeg): major Win10/11 rewrite in short plain paragraphs.
- Closed unmerged: [PR #2](https://github.com/QubesOS/qubes-gui-agent-windows/pull/2) was applied directly to `master` by `marmarek`.
- For our PRs: keep visible prose tight (under 150 words where possible, plain paragraphs), end the title with `[kind:priority]`, keep full test traces folded in `<details>`, and end with `Written with AI assistance.`.

## 7. What reviewers ask for

Primary reviewer is `omeg` (13 reviews/inline comments in dataset), with `marmarek` (2) on protocol/CI/openQA.
- Reuse protocol constants and existing helpers: [PR #15](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15) (`"We can replace these with NUM_PAGES from qubes-gui-protocol.h"`).
- Place validation and state ownership at the right layer: [PR #16](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16) (`"The check should be in HandleKeypress() though"`), [PR #15](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15) (`"capture path should own active dimensions"`).
- Avoid per-frame heap allocation in the capture loop: [PR #13](https://github.com/QubesOS/qubes-gui-agent-windows/pull/13) (`"avoid allocating/freeing buffers each frame by using a static buffer"`).
- Real Windows 10 and Windows 11 testing (including performance impact): [PR #12](https://github.com/QubesOS/qubes-gui-agent-windows/pull/12) (`"Tested on win10 and win11."`), [PR #13](https://github.com/QubesOS/qubes-gui-agent-windows/pull/13) (measured Win10/Win11 damage throughput).
- Keep declared protocol version synced with implemented handlers: [PR #14](https://github.com/QubesOS/qubes-gui-agent-windows/pull/14).

## 8. Avoid

- Converting LF `.c`/`.h` source files to CRLF, or converting CRLF `.vcxproj`/`.sln`/`.cmd` files to LF.
- Introducing `/W4 /WX` warnings in `gui-agent/` (it compiles with `TreatWarningAsError=true` under `stdc17`).
- Duplicating protocol constants or macros (`ALIGN`, `FRAMEBUFFER_PAGE_COUNT`) when `qubes-gui-protocol.h` already defines them (`NUM_PAGES`).
- Adding per-frame `malloc`/`free` calls in `capture.c` or touching `g_ScreenWidth`/`g_ScreenHeight` outside the capture path.
- Auto-bumping the negotiated GUI protocol version when headers update, or bumping `version` in a PR.

## 9. Sources

- Repository: https://github.com/QubesOS/qubes-gui-agent-windows (read `master` at `e32cf3a072`, 2026-12-14).
- CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-host-qwt.yml` at `47b178b`).
- PR dataset:  (16 PRs, collected 2026-12-14); computed stats in `data/code_style.json`, `data/git_commits.json`, .
- Referenced PRs: #2, #6, #7, #12, #13, #14, #15, #16.
