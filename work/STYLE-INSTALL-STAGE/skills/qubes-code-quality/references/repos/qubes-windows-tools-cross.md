# qubes-windows-tools-cross

| | |
|---|---|
| Family | `windows` ([family guide](../families/windows.md)) |
| Languages | C |
| Test | deprecated (R4.1/R4.2 placeholder) |
| Lint | none in CI |
| Reuse | n/a |
| Fixtures | n/a |

## 1. What it is

Legacy Qubes R4.1/R4.2 MinGW + Wine + WiX v3.11 cross-compilation and dom0 RPM packaging repository (forked from `tabit-pro/qubes-windows-tools-cross`) that bundled nine Qubes Windows Tools submodules into `qubes-windows-tools.iso`. Since July 2023 (`498f0f8`, QSB-091), `qubes-windows-tools.spec.in:3` sets `%global dummy_package 1` to ship only `warning-README.txt`. Qubes R4.3 replaced it with native Visual Studio 2022 builds in `qubes-installer-qubes-os-windows-tools` and `qubes-builderv2`; see the [family guide](../families/windows.md) for active QWT repos.

## 2. Code style

- Packaging and build glue only (no first-party C source beyond vendored `assembly.h`): `Makefile` (MinGW `x86_64-w64-mingw32-gcc`, LF, tab-indented recipes), `Makefile.builder` (legacy builder v1), `.qubesbuilder` (builder v2 host RPM), `qubes-windows-tools.spec.in` (LF), WiX v3 `qubes-tools-combined.wxs` (LF, mixed tabs/4-space), 3 `.bat` scripts (2 CRLF, 1 mixed EOL), `diskpart.ps1` (LF), `VS2019/*.vcxproj`/`.filters`/`.sln` (21 `.vcxproj`, CRLF, `PlatformToolset=v142`, `WarningLevel=Level3`, `SDLCheck=true`), and 8 `.sha512` distfile hashes (LF).
- External binaries (`wix311-binaries.zip`, `dotNetFx40_Full_x86_x64.exe`, `devcon.tar.gz`) are verified by `sha512sum --status --strict` (`Makefile:46,62`) after fetching to `.UNTRUSTED` and listed in `.qubesbuilder` `source.files`.

## 3. Tests and CI

- GitLab CI (`.gitlab-ci.yml`): targets only `/r4.1/*` (`gitlab-dom0-build/install/openqa.yml`) and `/r4.2/*` (`gitlab-host.yml`) with `GIT_DEPTH: 250`. No R4.3 CI, no unit tests, and no linters.
- Historical build commands (`README.md`, legacy `qubes-builder` v1 for R4.1):
  - `make BUILDERCONF=example-configs/qubes-os-master.conf COMPONENTS=windows-tools-cross windows-tools-cross-dom0`
  - `make all` (MinGW cross-build inside Fedora mock chroot; skipped while `%global dummy_package 1` is active)

## 4. Packaging

- `qubes-windows-tools.spec.in` builds a `noarch` dom0 RPM containing `/usr/lib/qubes/qubes-windows-tools-placeholder.iso` and symlink `/usr/lib/qubes/qubes-windows-tools.iso` while `%global dummy_package 1` is set (`qubes-windows-tools.spec.in:3,109-125`).
- `version` (`4.1.70`) and `rel` (`1`) were bumped only by maintainers (`marmarek`, earlier `Ivan Kardykov`) in `version X.Y.Z[-R]` commits. Do not open new feature or bug-fix PRs against this deprecated repository; target the active R4.3 QWT repos instead (`qubes-core-agent-windows`, `qubes-gui-agent-windows`, `qubes-windows-utils`, `qubes-vmm-xen-windows-pvdrivers`, `qubes-installer-qubes-os-windows-tools`).

## 5. Commits

- Sample (`git log --since=2024-12-14 --no-merges`, default branch `main`): **0 commits** (inactive since `9190f5f` `version 4.1.70-1`, 2023-07-27).
- Full history (69 non-merge commits): authors Ivan Kardykov (34), Marek Marczykowski-Górecki (17), Mikhail Lukashov (15), Brendan Hoar (3). Subject median 39, p90 79 chars; 37.7% prefixed (`README:`, `ci:`, `installer:`, `Bugfix:`, `qubesdb-daemon:`); 36.2% non-empty bodies; 0 `Signed-off-by:`; 69/69 (100%) OpenPGP-signed; issue refs `QubesOS/qubes-issues#N` (4) and `#N` (3).

## 6. PR descriptions

- Dataset (the PR export, 5 PRs: 4 human merged, 1 human closed, 0 open; all authored by `marmarek`): human merged PRs have median 2.0 visible words, p75 4.0, max 4 (values: 0, 0, 4, 4; 0 headings, 0 bullets, 0 code blocks, 0 folds, 2/4 issue refs).
- Merged examples:
  - [PR #4](https://github.com/QubesOS/qubes-windows-tools-cross/pull/4) (4w, marmarek): `Fixes QubesOS/qubes-issues#8048`.
  - [PR #1](https://github.com/QubesOS/qubes-windows-tools-cross/pull/1) (4w, marmarek): `"Add basic CI"` plus issue link.
- Closed unmerged: [PR #5](https://github.com/QubesOS/qubes-windows-tools-cross/pull/5) (`Update PV drivers to 9.0.0 release`, closed because upstream stopped signing binary tarballs with Microsoft-trusted keys).

## 7. What reviewers ask for

No external reviews exist; all 5 PRs were opened by `marmarek`.
- [PR #5](https://github.com/QubesOS/qubes-windows-tools-cross/pull/5) records why this cross-build approach ended (`"not longer signed with Microsoft trusted signature ... We will need to build them ourselves."`). New Windows PV driver or QWT work belongs in the active R4.3 repos, not here.

## 8. Avoid

- Submitting new R4.3 QWT fixes or features here (this repository is a superseded R4.1/R4.2 cross-build placeholder under QSB-091; see PR #5).
- Re-enabling `%global dummy_package 0` or shipping unverified external binary downloads without matching `.sha512` files.
- Bumping `version`/`rel` or modifying submodule pins without upstream approval.

## 9. Sources

- Repository: https://github.com/QubesOS/qubes-windows-tools-cross (read `main` at `9190f5fc51`, 2026-12-14).
- CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.2/gitlab-host-qwt.yml` at `47b178b`).
- PR dataset:  (5 PRs, collected 2026-12-14); computed stats in `data/code_style.json`, `data/git_commits.json`, .
- Referenced PRs: #1, #2, #3, #4, #5.
