# qubes-vmm-xen-windows-pvdrivers

| | |
|---|---|
| Family | `windows` ([family guide](../families/windows.md)) |
| Languages | C, PowerShell |
| Test | the QWT build (`build.cmd`) and openQA |
| Lint | none in CI |
| Reuse | upstream's drivers; fixes go upstream first |
| Fixtures | none |

## 1. What it is

Integration repository for the five Xen Project Windows PV driver submodules (`xenbus`, `xeniface`, `xenvbd`, `xenvif`, `xennet`) plus Qubes's Windows `libxenvchan` ring-buffer library (`libxenvchan.dll`) and `xenvchan-test` tool. Upstream driver sources stay in their own repositories; this repo tracks their submodule pins and builds the driver packages and `libxenvchan` for Qubes Windows Tools.

## 2. Code style

- Languages and layout: C for `libxenvchan` (`include/libxenvchan.h`, `include/libxenvchan_ring.h`, `src/libxenvchan/{dllmain,init,io}.c`) and `src/xenvchan-test/xenvchan-test.c`; PowerShell driver build wrapper (`vs2022/pvdrivers/build.ps1`); VS2022 solution (`vs2022/vmm-xen-windows-pvdrivers.sln`); 5 git submodules (`.gitmodules`: `xennet`, `xenvbd`, `xenvif`, `xeniface` from `xenbits.xen.org/git-http/pvdrivers/win/*.git`, `xenbus` temporarily from `github.com/omeg/xenbus`).
- Line endings: all `.c` (4/4) and `.h` (2/2) files use **LF**; `.cmd` (3), `.vcxproj`/`.filters` (6), `.sln` (1), and `vs2022/pvdrivers/build.ps1` use **CRLF**. Preserve each file's EOL.
- Formatting: 4-space indentation in `.c` (0 tabs), Allman braces (`{` on its own line, 125 Allman vs 0 K&R), line length `.c` p50=18, p90=66, p95=75 (only 3.0% > 80). Headers `include/libxenvchan*.h` mix tabs (37 lines) and K&R struct braces (`include/libxenvchan.h:59,75`). `build.ps1` uses 2 spaces and K&R braces.
- Compiler flags: all three `.vcxproj` files (`libxenvchan`, `pvdrivers`, `xenvchan-test`) use `PlatformToolset=v143`, `WarningLevel=Level3`, `SDLCheck=true`, `CharacterSet=Unicode` (no `/WX`, no `stdc17`).
- Naming and comments: `libxenvchan` follows upstream Xen/Linux `snake_case` function and variable names (`libxenvchan_data_ready`, `init_gnt_srv`, `raw_get_data_ready`; 44 snake vs 2 PascalCase), `XENVCHAN_API` export macro (`include/libxenvchan.h:49-53`), LGPLv2.1 license headers, and Doxygen `/** ... */` doc comments (`src/libxenvchan/io.c:1-31`).
- Error handling and logging: `Log(XLL_*, ...)` dispatches to `ctrl->logger` (`XENCONTROL_LOGGER`, `src/libxenvchan/io.c:47-63`). Check `Xc*` calls against `ERROR_SUCCESS` (`src/libxenvchan/init.c:104`, `io.c:139`) with `goto out*` cleanup. `xenvchan-test.c` logs to `stderr`.
- Untrusted shared-ring data: keep a local copy of ring `order` rather than trusting shared memory (`include/libxenvchan.h:66-69`), read producer/consumer indices once around `xen_mb()`, and reject `ready > rd_ring_size(ctrl)` (`src/libxenvchan/io.c:156-167`).

## 3. Tests and CI

- GitLab CI (`.gitlab-ci.yml`): includes `/r4.3/gitlab-base.yml`, `/r4.3/gitlab-host.yml`, `/r4.3/gitlab-host-qwt.yml`, and `/r4.3/gitlab-host-openqa.yml` from `QubesOS/qubes-continuous-integration`. Runs the Windows QWT build and openQA; no automated unit test or lint job runs in CI.
- Local Windows build (mounted EWDK ISO, `QUBES_BUILDER` set to `qubes-builderv2`, `powershell-yaml`, parallel sibling repos):
  - `build.cmd [Release|Debug]` (`pvdrivers.vcxproj:66` runs `vs2022/pvdrivers/build.ps1` with `free`/`checked` in a pre-build event, then builds `libxenvchan` and `xenvchan-test`)
  - `vs.cmd`, `clean.cmd`
- Manual testing: `src/xenvchan-test/xenvchan-test.c` tests vchan rings; driver changes must be tested in a live Windows 10/11 HVM confirming all five PV drivers load and services start cleanly.

## 4. Packaging

- `.qubesbuilder` exports all driver `.sys`/`.inf`/`.cat`/`.dll`/`.exe`/`.pdb` files under `<driver>/vs2022/Windows10@CONFIGURATION@/x64/package/`, `libxenvchan.{dll,lib,pdb}`, and `inc:` headers (`xencontrol.h`, `xeniface_ioctls.h`, `libxenvchan*.h`). If a driver adds or drops an artifact (e.g. `448de98` / `08bc05e`), update both `.qubesbuilder` here and `PvDriversComponents.wxs` in `qubes-installer-qubes-os-windows-tools`.
- `version` (`4.2.1`) is bumped only by maintainers (`marmarek`, `omeg`) in `version X.Y.Z` commits. Note `sources` (8.2.1 SHA-512s) is legacy.

## 5. Commits

- Sample (`git log --since=2024-12-14 --no-merges`, default branch `master`): 38 commits match committer date `>= 2024-12-14` (24 authored 2023-06..2024-11 and rebased on 2024-12-18; 14 authored since 2024-12-14). Zero merges, 0 excluded. Authors: Rafał Wojdyła (36), Marek Marczykowski-Górecki (2).
- Subject length: median 28.5, p90 43, max 65 chars (last 200: median 28, p90 55).
- Prefixes: 4/38 (10.5%: `xenvchan:` 2, `builder:` 1, `ci:` 1, lowercase after colon; last 200: 28.0%). Unprefixed subjects are capitalized imperative sentences (33/34), except `version 4.2.1`. Zero trailing periods.
- Bodies and trailers: 0/38 have prose bodies; 36/38 carry only `Signed-off-by:` (all `omeg`), 2/38 empty (`marmarek`). 38/38 (100%) OpenPGP-signed. No `Co-authored-by:` trailers. Granularity: median 1 file, p90 6 files.

## 6. PR descriptions

- Dataset (the PR export, 9 PRs: 6 human merged, 1 human closed, 1 excluded AI-assisted closed, 1 open): human merged PRs have median 4.0 visible words, p75 7.5, max 42 (values: 0, 0, 2, 6, 8, 42; 0 headings, 0 code blocks, 0 folds, 1/6 bullets, 2/6 issue/PR links).
- Merged examples:
  - [PR #3](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/3) (42w, omeg): short bullet list (`"All PV driver submodules are used from upstream, unchanged"`).
  - [PR #7](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/7) (6w, omeg): `"This includes xenbus with not-yet-upstreamed changes."`.
  - [PR #5](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/5) (2w, omeg): `Requires https://github.com/QubesOS/qubes-builderv2/pull/210`.
- Closed unmerged: [PR #9](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/9) (downstream driver patches closed because fixes belong upstream; see `QubesOS/qubes-issues#11361`) and [PR #2](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/2) (missing `$(env.QUBES_BIN)`).
- For our PRs: keep visible text short and factual (with `[kind:priority]` title suffix, folded `<details>` traces, and `Written with AI assistance.`), and only open PRs here for `libxenvchan`, build integration, or upstreamed submodule bumps.

## 7. What reviewers ask for

Primary reviewers are `marmarek` (3 reviews/comments) and `omeg`.
- Send PV driver bug fixes upstream (`xenbits.xen.org/pvdrivers/win/*`), not as downstream patches here: [PR #3](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/3), [PR #4](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/4) (`"just one xenbus patch left for upstream"`), [PR #9](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/9).
- Verify drivers build in CI and actually load on Windows: [PR #7](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/7) (`"This failed to build - see CI logs"`), [PR #4](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/4) (`"drivers didn't load properly causing the services to fail"`).
- Use build environment variables rather than hardcoded paths: [PR #2](https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/2) (`"This one lack $(env.QUBES_BIN) usage."`).

## 8. Avoid

- Submitting downstream patches to `xenbus`, `xeniface`, `xenvbd`, `xenvif`, or `xennet` in this repo instead of upstream Xen Project win-pvdrivers (PR #9).
- Changing `.c`/`.h` files to CRLF or changing `.vcxproj`/`build.ps1`/`.cmd` to LF.
- Dropping or adding a driver output file without updating `.qubesbuilder` and `qubes-installer-qubes-os-windows-tools/vs2022/installer/PvDriversComponents.wxs`.
- Bumping `version` in a PR.

## 9. Sources

- Repository: https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers (read `master` at `b3a10ee8e6`, 2026-12-14).
- CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-host-qwt.yml` at `47b178b`).
- PR dataset:  (9 PRs, collected 2026-12-14); computed stats in `data/code_style.json`, `data/git_commits.json`, .
- Referenced PRs: #1, #2, #3, #4, #5, #6, #7, #8, #9.
