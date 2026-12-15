# qubes-libcomps

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | the Debian package build (`dh_auto_test`); frozen on R4.1, no `.qubesbuilder` |
| Lint | none in CI |
| Reuse | the shared legacy Debian DNF stack layout (family guide) |
| Fixtures | upstream tests run by `debian/rules` |

## 1. What it is

Legacy Qubes 4.1 Debian packaging repository (`master` branch, last commit December 2020) that packaged upstream `libcomps` (`0.1.15`) for Debian VMs via `debian-pkg/debian/` (symlinked from `debian`). It has **no `.qubesbuilder`** (builderv1-only). See the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack section) for shared conventions across the five DNF stack repositories.

## 2. Code style

- Follows the shared legacy Debian DNF stack layout (the [family guide](../families/packaging-system.md)): CMake + Python 3 debhelper (`debian-pkg/debian/rules:11`), `DEB_BUILD_MAINT_OPTIONS = hardening=+all reproducible=+fixfilepath` (`line 6`), `dh_missing --fail-missing` (`line 38`), and 5 `git format-patch` quilt patches (`debian-pkg/debian/patches/series`) including `CMAKE_SKIP_RPATH=TRUE` and reproducible Doxygen settings.
- Strips `.doctrees`, bundled `jquery.js`/`underscore.js` (`rules:22-26`), and tracks ABI symbols in `debian-pkg/debian/libcomps0.symbols`.

## 3. Tests and CI

`debian-pkg/debian/rules:34-35` runs `dh_auto_test --builddirectory=build` during package build. CI (`.gitlab-ci.yml`) targets only legacy `r4.1/gitlab-base.yml` and `r4.1/gitlab-vm-debian.yml` (no `common.yml` lint). Not built by `qubes-builderv2`.

## 4. Packaging

- Builderv1 `Makefile.builder:1-14` (`DEBIAN_BUILD_DIRS := debian-pkg/debian`, skipped on `stretch`/`buster`). No `.qubesbuilder`.
- `version` (`0.1.15`), `rel` (`2`), and `debian-pkg/debian/changelog` (`libcomps (0.1.15-2)`) were bumped solely by maintainers (`fepitre`, `marmarek`).

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`13` human commits, last commit 2020-12-08; 10 `Frédéric Pierret (fepitre)`, 3 `Marek Marczykowski-Górecki`): median 25 chars (27 non-bump), p90 40, 23.1% prefixed (`docs:`, `rules:`, `debian:`), 23.1% with body.

## 6. PR descriptions

From all 2 PRs (2 merged human, both by `fepitre`; 0 closed-unmerged, 0 excluded):
- **Length:** Median 0 visible words, p75 0, max 0; 2/2 empty, 0 headings, 0 folds ([#1](https://github.com/QubesOS/qubes-libcomps/pull/1), [#2](https://github.com/QubesOS/qubes-libcomps/pull/2)).

## 7. What reviewers ask for

- **Clean commit history (no add-then-disable commits):** "Since you first add this and then disable, better simply drop commit adding this in the first place." ([#2](https://github.com/QubesOS/qubes-libcomps/pull/2))
- **Runtime smoke-testing after build/repro changes:** "Similar to librepo - check if it still works." ([#2](https://github.com/QubesOS/qubes-libcomps/pull/2)).

## 8. Avoid

- Submitting work to this frozen R4.1-era repository without verifying active Qubes use (no `.qubesbuilder`, last commit 2020-12-08).
- Breaking `reproducible=+fixfilepath`, `dh_missing --fail-missing`, or `libcomps0.symbols`.

## 9. Sources

- Commit read: `262f1fb1ffb3` (`master`, 2020-12-08)
- PR dataset:  (2 PRs; 2 merged human)
- Upstream repo: https://github.com/QubesOS/qubes-libcomps
- Shared guide: the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack)
