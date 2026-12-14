# qubes-libdnf

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | the Debian package build (`dh_auto_test`); frozen on R4.1, no `.qubesbuilder` |
| Lint | none in CI |
| Reuse | the shared legacy Debian DNF stack layout (family guide) |
| Fixtures | upstream tests run by `debian/rules` |

## 1. What it is

Legacy Qubes 4.1 Debian packaging repository (`master` branch, last commit January 2021) that packaged upstream `libdnf` (`0.55.2`) for Debian VMs via `debian-pkg/debian/` (symlinked from `debian`). It has **no `.qubesbuilder`** (builderv1-only). See the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack section) for shared conventions across the five DNF stack repositories.

## 2. Code style

- Follows the shared legacy Debian DNF stack layout (the [family guide](../families/packaging-system.md)): CMake + Python 3 debhelper (`debian-pkg/debian/rules:11`), `hardening=+all reproducible=+fixfilepath` (`line 6`), `dh_missing --fail-missing` (`line 45`), and 13 quilt patches (`debian-pkg/debian/patches/series`) covering Debian RPMDB-in-home, `CMAKE_SKIP_RPATH`, and locale test fixes.
- Conditionally toggles `@LIBSMARTCOLS_COMPAT@` based on `libsmartcols-dev >= 2.30` (`rules:20-24`) and disables Valgrind, RHSM, and zchunk (`rules:16-17`).

## 3. Tests and CI

`debian-pkg/debian/rules:40-42` runs `LC_ALL=C HOME='$(CURDIR)/debian/tests-home' dh_auto_test --builddirectory=build -- ARGS='-V'` during build. CI (`.gitlab-ci.yml`) targets only legacy `r4.1/gitlab-base.yml` and `r4.1/gitlab-vm-debian.yml`. Not built by `qubes-builderv2`.

## 4. Packaging

- Builderv1 `Makefile.builder:1-14` (`DEBIAN_BUILD_DIRS := debian-pkg/debian`, skipped on `stretch`/`buster`). No `.qubesbuilder`.
- `version` (`0.55.2`), `rel` (`2`), and `debian-pkg/debian/changelog` (`libdnf (0.55.2-2)`) were bumped solely by maintainers (`fepitre`, 7/10; `marmarek`, 3/10).

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`22` human commits, last commit 2021-01-23; 18 `Frédéric Pierret (fepitre)`, 4 `Marek Marczykowski-Górecki`): median 23 chars (34 non-bump), p90 46, 4.5% prefixed (`debian:`), 18.2% with body.

## 6. PR descriptions

From all 3 PRs (3 merged human, all by `fepitre`; 0 closed-unmerged, 0 excluded):
- **Length:** Median 0 visible words, p75 3, max 3; 2/3 empty, 0 headings, 0 folds.
- **Real merged example:**
  - [#3](https://github.com/QubesOS/qubes-libdnf/pull/3) (`fepitre`, 3w): links upstream `libdnf#1108` and `qubes-issues#5940`.

## 7. What reviewers ask for

No blocking code-review comments; `marmarek` confirmed readiness once CI turned green ([#1](https://github.com/QubesOS/qubes-libdnf/pull/1)). See the [family guide](../families/packaging-system.md) for shared DNF-stack review norms.

## 8. Avoid

- Submitting work to this frozen R4.1-era repository without verifying active Qubes use (no `.qubesbuilder`, last commit 2021-01-23).
- Dropping `LC_ALL=C` in `override_dh_auto_test` (`rules:42`, needed to avoid locale test failures) or breaking `dh_missing --fail-missing`.

## 9. Sources

- Commit read: `3419064f55b3` (`master`, 2021-01-23)
- PR dataset:  (3 PRs; 3 merged human)
- Upstream repo: https://github.com/QubesOS/qubes-libdnf
- Shared guide: the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack)
