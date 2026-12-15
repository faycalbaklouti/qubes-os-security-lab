# qubes-dnf

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | the Debian package build (`dh_auto_test`); frozen on R4.1, no `.qubesbuilder` |
| Lint | none in CI |
| Reuse | the shared legacy Debian DNF stack layout (family guide) |
| Fixtures | upstream tests run by `debian/rules` |

## 1. What it is

Legacy Qubes 4.1 Debian packaging repository (`master` branch, last commit December 2020) that backported upstream `dnf` (`4.5.2`) to Debian VMs via `debian-pkg/debian/` (symlinked from `debian`). Modern Debian ships DNF natively and this repo has **no `.qubesbuilder`** (builderv1-only). See the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack section) for the shared conventions across `qubes-dnf`, `qubes-libcomps`, `qubes-libdnf`, `qubes-librepo`, and `qubes-libsolv`.

## 2. Code style

- Follows the shared legacy Debian DNF stack layout (the [family guide](../families/packaging-system.md)): `debian` symlink -> `debian-pkg/debian/`, CMake + Python 3 debhelper (`debian-pkg/debian/rules:11`, `hardening=+all`), 7 `git format-patch` quilt patches in `debian-pkg/debian/patches/series`.
- Strips systemd units, `dnf-automatic-3`, and yum-compat manpages conflicting with Debian's old `yum`, and drops bundled `jquery.js`/`underscore.js` (`debian-pkg/debian/rules:22-35`).
- Source verification: `Makefile:17-21` verifies `dnf-$(VERSION).tar.gz` via `.sha512` with `.UNTRUSTED` staging.

## 3. Tests and CI

Upstream test suite is driven through `debian/rules` (note comment at `debian-pkg/debian/rules:44-45` about needing a working terminal environment; patch `0008` enforces `LANG=C` and `LANGUAGE=en_US`). CI (`.gitlab-ci.yml`) targets only legacy `r4.1/gitlab-base.yml` and `r4.1/gitlab-vm-debian.yml` with `TRAVIS_INSTALL_EXCLUDE: "yum4 nextgen-yum4"`. Not built by `qubes-builderv2`.

## 4. Packaging

- Builderv1 `Makefile.builder:1-14` (`DEBIAN_BUILD_DIRS := debian-pkg/debian`, skipped on `stretch`/`buster`). No `.qubesbuilder`, RPM spec, or Arch PKGBUILD.
- `version` (`4.5.2`), `rel` (`1`), and `debian-pkg/debian/changelog` (`dnf (4.5.2-1)`) were bumped solely by maintainers (`fepitre`, 8/9; `marmarek`, 1/9).

## 5. Commits

From `git log --since=2024-12-14 --no-merges`: **0 commits**.
From all-time history (`16` human commits, last commit 2020-12-22; 14 `Frédéric Pierret (fepitre)`, 2 `Marek Marczykowski-Górecki`): median 19 chars (38 non-bump), p90 53, 18.8% prefixed (`detect_releasever:`, `tests:`, `travis:`), 31.2% with body.

## 6. PR descriptions

From all 3 PRs (3 merged human, all by `fepitre`; 0 closed-unmerged, 0 excluded):
- **Length:** Median 0 visible words, p75 1, max 1; 2/3 empty, 0 headings, 0 folds.
- **Real merged example:**
  - [#3](https://github.com/QubesOS/qubes-dnf/pull/3) (`fepitre`, 1w): links `qubes-issues#5940`.

## 7. What reviewers ask for

Note cross-repo build ordering when bumping the DNF stack (`qubes-libdnf#1` had to merge and build before `qubes-dnf#1`, [#1](https://github.com/QubesOS/qubes-dnf/pull/1)); see the [family guide](../families/packaging-system.md) for shared review habits across the DNF stack.

## 8. Avoid

- Submitting changes to this frozen R4.1-era repository without checking whether Qubes still uses it (no `.qubesbuilder` and no commits since 2020-12-22).
- Breaking the `debian -> debian-pkg/debian/` symlink or adding patches without `git format-patch` headers.

## 9. Sources

- Commit read: `e55a7f6d605c` (`master`, 2020-12-22)
- PR dataset:  (3 PRs; 3 merged human)
- Upstream repo: https://github.com/QubesOS/qubes-dnf
- Shared guide: the [family guide](../families/packaging-system.md) (Legacy Debian DNF Stack)
