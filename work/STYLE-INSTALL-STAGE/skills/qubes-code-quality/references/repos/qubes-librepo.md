# qubes-librepo

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | the Debian package build (`dh_auto_test`); frozen on R4.1, no `.qubesbuilder` |
| Lint | none in CI |
| Reuse | the shared legacy Debian DNF stack layout (family guide) |
| Fixtures | upstream tests run by `debian/rules` |

## 1. What it is

Legacy Qubes 4.1 Debian packaging repository (`master` branch, last commit November 2020) that packaged upstream `librepo` (`1.12.1`) for Debian VMs via `debian-pkg/debian/` (symlinked from `debian`). It has **no `.qubesbuilder`** (builderv1-only). See the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack section) for shared conventions across the five DNF stack repositories.

## 2. Code style

- Follows the shared legacy Debian DNF stack layout (the [family guide](../families/packaging-system.md)): CMake + Python 3 debhelper (`debian-pkg/debian/rules:11`), `hardening=+all reproducible=+fixfilepath` (`line 6`), `dh_missing --fail-missing` (`line 35`), and 3 `git format-patch` quilt patches (`debian-pkg/debian/patches/series`: pkg-config `check`, reproducible Doxygen, `CMAKE_SKIP_RPATH=TRUE`).
- Disables zchunk (`-DWITH_ZCHUNK:BOOL=OFF`, `rules:15`) and tracks shared-library ABI in `debian-pkg/debian/librepo0.symbols`.

## 3. Tests and CI

`debian-pkg/debian/rules:31-32` runs `dh_auto_test --builddirectory=build` (with `-DENABLE_TESTS:BOOL=ON`, `rules:15`). CI (`.gitlab-ci.yml`) targets only legacy `r4.1/gitlab-base.yml` and `r4.1/gitlab-vm-debian.yml`. Not built by `qubes-builderv2`.

## 4. Packaging

- Builderv1 `Makefile.builder:1-14` (`DEBIAN_BUILD_DIRS := debian-pkg/debian`, skipped on `stretch`/`buster`). No `.qubesbuilder`.
- `version` (`1.12.1`), `rel` (`1`), and `debian-pkg/debian/changelog` (`librepo (1.12.1-1)`) were bumped solely by maintainers (`fepitre`, `marmarek`).

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`10` human commits, last commit 2020-11-25; 9 `Frédéric Pierret (fepitre)`, 1 `Marek Marczykowski-Górecki`): median 22 chars (28 non-bump), p90 42, 0% prefixed, 10.0% with body.

## 6. PR descriptions

From all 2 PRs (2 merged human, both by `fepitre`; 0 closed-unmerged, 0 excluded):
- **Length:** Median 0 visible words, p75 0, max 0; 2/2 empty, 0 headings, 0 folds ([#1](https://github.com/QubesOS/qubes-librepo/pull/1), [#2](https://github.com/QubesOS/qubes-librepo/pull/2)).

## 7. What reviewers ask for

- **Preserve original patch `Description` as `Subject` when converting quilt patches:** "Use previous `Description` field for `Subject`. This applies to other patches too." ([#2](https://github.com/QubesOS/qubes-librepo/pull/2))
- **Install and smoke-test the built Python bindings:** "it's worth checking it the package still works. Please try to install it and test" ([#2](https://github.com/QubesOS/qubes-librepo/pull/2)).

## 8. Avoid

- Submitting work to this frozen R4.1-era repository without verifying active Qubes use (no `.qubesbuilder`, last commit 2020-11-25).
- Breaking `reproducible=+fixfilepath`, `librepo0.symbols`, or `dh_missing --fail-missing`.

## 9. Sources

- Commit read: `7ff285bae906` (`master`, 2020-11-25)
- PR dataset:  (2 PRs; 2 merged human)
- Upstream repo: https://github.com/QubesOS/qubes-librepo
- Shared guide: the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack)
