# qubes-blivet

| | |
|---|---|
| Family | `installer` ([family guide](../families/installer.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c blivet -d host-fc41 package fetch prep build`; upstream unit tests from `blivet-3.10.1-tests.tar.gz` |
| Lint | none in CI |
| Reuse | the numbered patch queue in the spec |
| Fixtures | upstream blivet tests |

## 1. What it is

Minimal RPM packaging wrapper for upstream `storaged-project/blivet` (`3.10.1`, `Epoch: 1000`), carrying just 2 patches for Qubes OS R4.3 dom0 (`host-fc41`): doubling recommended LVM thin-pool metadata size (`0001`) and guarding against `pyparted` `type_uuid` being `None` (`0002`, upstream Fedora fix). See the [family guide](../families/installer.md) for shared RPM patch-wrapper norms.

## 2. Code style

- Patches are `git format-patch` diffs (`0001-*.patch`, `0002-*.patch`; both include `Signed-off-by:` in patch headers) matching upstream `blivet` Python 3 style (4-space indent, `log.debug(...)` with `%s` formatting, specific exception tuples such as `(TypeError, ValueError, AttributeError)` in `0002-...:383`).
- Keep patches minimal and upstreamable (3 lines in `0001`, 2 lines in `0002`); prefer backporting upstream `blivet` fixes over Qubes-only divergence (`0002` is Adam Williamson's upstream fix).
- Source fetch (`Makefile:18-22`) downloads both tarballs to `$@.UNTRUSTED` and verifies `sha512sum --strict --status -c` against `blivet-3.10.1*.tar.gz.sha512`.

## 3. Tests and CI

`.gitlab-ci.yml:1-5` includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host.yml`. CI only builds, installs, and repro-tests `python-blivet.spec` on `host-fc41`. Although `Source1: blivet-3.10.1-tests.tar.gz` is fetched and unpacked by `%autosetup -b1 -p1` (`python-blivet.spec.in:14,96`), the spec defines no `%check` section and CI runs no tests or linters.

```
./qb -c blivet -d host-fc41 package fetch prep build
```

Verify patch changes locally by applying patches against `blivet-3.10.1.tar.gz` and running upstream `blivet` unit tests from `blivet-3.10.1-tests.tar.gz`, plus installer storage tests in a Qubes R4.3 install when partitioning behavior changes.

## 4. Packaging

- RPM `noarch` (`python-blivet.spec.in:1-118`), `.qubesbuilder:1-10` pins `host-fc41` (because blivet version must match the base dom0 Fedora version, `8e136fc`).
- Uses `Version: @VERSION@` (`3.10.1`), `Release: @REL@%{?prerelease}%{?dist}` (`1`), `Epoch: 1000`, `@CHANGELOG@`, and `Patch1:`..`Patch2:` (line 16-20; `Patch0:` is RHEL-only).
- Only maintainers (`fepitre`: 4, `marmarek`: 3) bump `version` and `rel`; PRs must not edit `version`, `rel`, or `%changelog`.

## 5. Commits

Since 2024-12-14 (`git log --since=2024-12-14 --no-merges`, `main`): 0 commits (last commit `cdfdcd0`, `2024-08-18`).

- All 32 non-merge commits (0 excluded): subject median 22.0 chars, p90 40.9, range 13-50, 0 trailing periods.
- Prefixes: 8/32 (25.0%: `travis:`, `ci:`, `.qubesbuilder:`, `update-sources:`, `get-sources:`). Remaining commits use plain sentence-case imperatives (`21/32`) or lowercase `version X-Y` bumps (`9/32` version/update subjects).
- Bodies and trailers: 13/32 have bodies (median 2 non-empty lines); trailers use bare `QubesOS/qubes-issues#N` (3/32) or `Fixes QubesOS/qubes-issues#N` (1/32). Zero fixups/reverts.
- Granularity: median 1 file per commit (8 files on upstream version rebases such as `8a83b15`).
- Authors (all 32): Frédéric Pierret (16), Marek Marczykowski-Górecki (10), Rusty Bird (4), Demi Marie Obenour (2).

## 6. PR descriptions

From 18 PRs in the dataset: 17 merged kept, 1 closed unmerged kept, 0 excluded.

- Visible words (17 merged kept): median 3, p75 11.0, max 38 (5 empty bodies). Maintainers (`MEMBER`, n=12): median 3.0. External contributors (n=5: `rustybird` 4, `DemiMarie` 1): median 13.
- Structure: 1-3 plain sentences with no headings, bullets, folds, or code blocks (0/17 each); 5/17 reference issues, 1/17 cites live ISO testing (`#5`).
- Examples:
  - https://github.com/QubesOS/qubes-blivet/pull/12 (38 words, external): `"mkfs.xfs from xfsprogs >= 5.1.0 enables reflink by default"` (cites upstream changelog).
  - https://github.com/QubesOS/qubes-blivet/pull/5 (13 words, external): `"Tested with Qubes-4.1-20200131-x86_64.iso."`.
  - https://github.com/QubesOS/qubes-blivet/pull/1 (20 words, maintainer): `"The default is too small in Qubes use case."`.
- Closed unmerged (1): `#14` was superseded by a newer upstream rebase (`"Superseded by #17"`, https://github.com/QubesOS/qubes-blivet/pull/14).

## 7. What reviewers ask for

- Upstream first: prefer sending storage changes upstream to `storaged-project/blivet` instead of maintaining a Qubes-only fork (`"Have you considered sending it upstream too?"`, https://github.com/QubesOS/qubes-blivet/pull/5).
- Reproducible test steps for non-default layouts: maintainers reject backports to untested layouts until exact steps exist for openQA automation (`"Since we don't have tests for installation with XFS, I'd say no."`, https://github.com/QubesOS/qubes-blivet/pull/12).
- Drop obsolete patches once upstream or distro tools make them unnecessary (`#6`, `#12`).
- Rejection signals: unnecessary divergence from upstream `blivet`, untested partition-layout backports, or PRs superseded by a newer Fedora version bump (`#14`).

## 8. Avoid

- Carrying Qubes patches that are already solved upstream (`7b74fe8` dropped an obsolete XFS reflink patch) or belong in `qubes-anaconda` instead of `blivet`.
- Changing `.qubesbuilder` from `host-fc41` to generic `host` (`8e136fc` explains version coupling to dom0 Fedora).
- Bumping `version`, `rel`, or `%changelog` in a PR.

## 9. Sources

- Commit read: `cdfdcd09836122cc7fd25ea18766c8d72451f1d0` (`main`, 2024-08-18)
- Links: https://github.com/QubesOS/qubes-blivet, https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`)
