# qubes-libsolv

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | the Debian package build (`dh_auto_test`); frozen on R4.1, no `.qubesbuilder` |
| Lint | none in CI |
| Reuse | the shared legacy Debian DNF stack layout (family guide) |
| Fixtures | upstream tests run by `debian/rules` |

## 1. What it is

Legacy Qubes 4.1 Debian packaging repository (`master` branch, last commit November 2020) that packaged upstream `libsolv` (`0.7.14`) for Debian VMs via `debian-pkg/debian/` (symlinked from `debian`). It has **no `.qubesbuilder`** (builderv1-only). See the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack section) for shared conventions across the five DNF stack repositories.

## 2. Code style

- Unlike its four `dh` siblings, `qubes-libsolv` uses **CDBS** (`debian-pkg/debian/rules:18-21`: `cmake.mk`, `python-module.mk`, `debhelper.mk`, `utils.mk`) with `DEB_BUILD_MAINT_OPTIONS = hardening=+all` (`line 14`) and `DEB_DH_INSTALL_ARGS += --fail-missing` (`line 23`).
- Carries 4 quilt patches (`debian-pkg/debian/patches/series`: typos, homedir `rpmdb` support, and `FindLibSolv.cmake` install path) and symbol tracking (`libsolv1.symbols`).

## 3. Tests and CI

No custom `override_dh_auto_test`; builds via CDBS CMake. CI (`.gitlab-ci.yml`) targets only legacy `r4.1/gitlab-base.yml` and `r4.1/gitlab-vm-debian.yml`. Not built by `qubes-builderv2`.

## 4. Packaging

- Builderv1 `Makefile.builder:1-14` (`DEBIAN_BUILD_DIRS := debian-pkg/debian`, skipped on `stretch`/`buster`). No `.qubesbuilder`.
- `version` (`0.7.14`), `rel` (`1.2`), and `debian-pkg/debian/changelog` (`libsolv (0.7.14-1.2)`) were bumped solely by maintainers (`fepitre`, `marmarek`).

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`6` human commits, last commit 2020-11-15; 4 `Frédéric Pierret (fepitre)`, 2 `Marek Marczykowski-Górecki`): median 18 chars (18.5 non-bump), p90 53, 0% prefixed, 16.7% with body.

## 6. PR descriptions

From all 2 PRs (1 merged human [#1](https://github.com/QubesOS/qubes-libsolv/pull/1) by `fepitre`, 1 closed-unmerged test PR [#2](https://github.com/QubesOS/qubes-libsolv/pull/2) `TEST DO NOT MERGE` by `marmarek`; 0 excluded):
- **Length:** 0 visible words on the single merged PR, 0 headings, 0 folds.

## 7. What reviewers ask for

No substantive code-review comments in the 2 PRs; follow the shared DNF-stack norms in the [family guide](../families/packaging-system.md).

## 8. Avoid

- Submitting work to this frozen R4.1-era repository without verifying active Qubes use (no `.qubesbuilder`, last commit 2020-11-15).
- Dropping `MULTI_SEMANTICS=1` or RPMDB/DEBIAN CMake flags (`debian-pkg/debian/rules:35-43`) or breaking `libsolv1.symbols`.

## 9. Sources

- Commit read: `ea7cffc5dbc5` (`master`, 2020-11-15)
- PR dataset:  (2 PRs; 1 merged human, 1 closed test PR)
- Upstream repo: https://github.com/QubesOS/qubes-libsolv
- Shared guide: the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack)
