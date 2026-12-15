# qubes-lorax

| | |
|---|---|
| Family | `installer` ([family guide](../families/installer.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c lorax -d host-fc37 package fetch prep build` (R4.2 only; R4.3 uses Fedora's lorax) |
| Lint | none in CI |
| Reuse | the numbered patch queue in the spec |
| Fixtures | none |

## 1. What it is

RPM packaging wrapper for upstream `weldr/lorax` (`37.8`, `Epoch: 1000`), carrying 4 patches for Qubes OS R4.2 (`host-fc37`): per-repo GPG key syntax (`0001`), DNF package signature verification (`0002`, `0003`), and removing a runtime `rpm -q hfsplus-tools` check (`0004`). It is **not included in Qubes OS R4.3** (`qubes-builderv2` `qubes-os-r4.3.yml` drops `lorax`; there is no `release4.3` branch and CI still targets R4.2). See the [family guide](../families/installer.md) for shared RPM patch-wrapper norms.

## 2. Code style

- All 4 patches (`0001-*.patch` through `0004-*.patch`) are `git format-patch` diffs matching upstream `pylorax` Python 3 style (`logger.error(...)` with `%s`, `dnf.exceptions.Error`); 3 of 4 carry `Signed-off-by:` trailers.
- Security focus of Qubes patches: `0001`-`0003` add GPG signature verification via `self.dbo._sig_check_pkg(po)` before installing packages into the installer image (`0002`, `0003`).
- Source fetch (`Makefile:18-22`) downloads `lorax-@VERSION@.tar.gz` to `$@.UNTRUSTED` and checks `sha512sum --status -c` against `lorax-37.8.tar.gz.sha512`.

## 3. Tests and CI

`.gitlab-ci.yml:1-5` still includes `/r4.2/gitlab-base.yml` and `/r4.2/gitlab-host.yml` (building for `host-fc37`). No linter or test job runs in CI and the repo has no tests.

```
./qb -c lorax -d host-fc37 package fetch prep build
```

Before writing any patch here, verify whether the bug applies to R4.2 `qubes-lorax` or to upstream Fedora `lorax` (used directly on R4.3).

## 4. Packaging

- RPM only (`lorax.spec.in:1-180`), `.qubesbuilder:1-8` pins `host-fc37` and hardcodes `lorax-37.8.tar.gz` (`14518c54`).
- Uses `Version: @VERSION@` (`37.8`), `Release: @REL@%{?dist}` (`1`), `Epoch: 1000`, `@CHANGELOG@`, and `Patch0:`..`Patch3:` applied by `%autosetup -p1` (`lorax.spec.in:6-8,18-21,138,180`).
- Only `fepitre` bumped `version`/`rel` (4/4); PRs must not edit `version`, `rel`, or `%changelog`.

## 5. Commits

Since 2024-12-14 (`git log --since=2024-12-14 --no-merges`, `main`): 0 commits (last commit `9960cef2`, `2023-01-20`).

- All 23 non-merge commits (0 excluded): subject median 22 chars, p90 39.6, range 13-50, 0 trailing periods.
- Prefixes: 9/23 (39.1%: `travis:`, `ci:`, `.qubesbuilder:`, `rpm:`, `makefile:`, `update-sources:`, `get-sources:`).
- Bodies and trailers: 5/23 have bodies (median 2 non-empty lines); 1 bare `QubesOS/qubes-issues#N` reference. Zero fixups/reverts.
- Granularity: median 1 file per commit (6-8 files on upstream rebases).
- Authors (all 23): Frédéric Pierret (17), Marek Marczykowski-Górecki (4), Demi Marie Obenour (2).

## 6. PR descriptions

From 13 PRs in the dataset: 11 merged kept, 2 closed unmerged kept, 0 excluded.

- Visible words (11 merged kept): median 0, p75 4.5, max 27 (6 empty bodies). Maintainers (`MEMBER`, n=10, all `fepitre`): median 0.0. External contributors (n=1, `DemiMarie` `#7`): 27 words.
- Structure: 1-2 plain sentences or empty body; 0/11 headings, 0/11 bullets, 0/11 folds, 0/11 code blocks; 2/11 reference issues (`#1`, `#4`).
- Examples:
  - https://github.com/QubesOS/qubes-lorax/pull/7 (27 words, external): `"curl has a better security track record than wget"`.
  - https://github.com/QubesOS/qubes-lorax/pull/11 (9 words, maintainer): `"Add builds for R4.2 with Qubes Builder v2"`.
- Closed unmerged (2): `#8` (`fepitre`, `"Closing for now, I've normally found a better way"`) and `#9` (`"Superseded by #13"`, https://github.com/QubesOS/qubes-lorax/pull/9).

## 7. What reviewers ask for

Only 1 review thread exists across the 13 PRs: `marmarek` requested HTTPS on the distfiles source URL (`"https"`, https://github.com/QubesOS/qubes-lorax/pull/3). `#12` shows the normal release request workflow (`"do you mind to build it please?"`, https://github.com/QubesOS/qubes-lorax/pull/12). Because `qubes-lorax` is not built in R4.3, verify whether a change belongs in upstream Fedora `lorax` instead before opening a PR.

## 8. Avoid

- Submitting R4.3 fixes to this R4.2-only repository (R4.3 does not build `qubes-lorax`).
- Removing GPG signature verification (`0001`-`0003`) or widening `.qubesbuilder` off `host-fc37`.
- Bumping `version`, `rel`, or `%changelog` in a PR.

## 9. Sources

- Commit read: `9960cef2165ffea6429c7e748c66c794a7ce3ae6` (`main`, 2023-01-20)
- Links: https://github.com/QubesOS/qubes-lorax, https://github.com/QubesOS/qubes-continuous-integration (`r4.2/gitlab-base.yml`, `r4.2/gitlab-host.yml`)
