# qubes-pykickstart

| | |
|---|---|
| Family | `installer` ([family guide](../families/installer.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c pykickstart -d host-fc41 package fetch prep build`; `rpmbuild -ba --with runtests pykickstart.spec` runs upstream's tests |
| Lint | none in CI |
| Reuse | `git format-patch` patches in upstream style |
| Fixtures | upstream `make test-no-coverage` |

## 1. What it is

Minimal RPM packaging wrapper for upstream `pykickstart/pykickstart` (`3.72`, `Epoch: 1000`) for Qubes OS R4.3 dom0 (`host-fc41`). It carries only 2 tiny patches: reverting an upstream `setuptools>=77.0.0` requirement for Fedora 41 compatibility (`0001-older-setuptools.patch`) and rounding float partition sizes on save (`0001-round-part-size-parameter.patch`). See the [family guide](../families/installer.md) for shared RPM patch-wrapper norms.

## 2. Code style

- Patches are `git format-patch` diffs matching upstream `pykickstart` Python 3 / TOML style (2 lines in `0001-older-setuptools.patch`, 1 line in `0001-round-part-size-parameter.patch`). Note that both existing patches start with `0001-` and are mapped via `Patch0:` and `Patch1:` in `pykickstart.spec.in:18-19`.
- Unlike the other wrapper repos, source verification uses signed upstream git tags checked against `bcl.asc` in `.qubesbuilder:5-11` (`cfd9e618`), and legacy `Makefile` / `Makefile.builder` files were removed in `ae7889ae`.

## 3. Tests and CI

`.gitlab-ci.yml:1-5` includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host.yml`. CI builds, installs, and repro-tests `pykickstart.spec` on `host-fc41`, with `%check` disabled by default (`%bcond_with runtests`, `pykickstart.spec.in:4,59-62`, because tests fail inside mock builds). No linter runs in CI.

```
./qb -c pykickstart -d host-fc41 package fetch prep build
rpmbuild -ba --with runtests pykickstart.spec
```

Inside an unpacked upstream source tree with patches applied, `%check` runs `LC_ALL=C make PYTHON=python3 test-no-coverage` (`pykickstart.spec.in:61`).

## 4. Packaging

- RPM `noarch` (`pykickstart.spec.in:1-85`), `.qubesbuilder:1-11` pins `host-fc41` and fetches `https://github.com/pykickstart/pykickstart.git` at tag `r@VERSION@` verified by `bcl.asc`.
- Uses `Version: @VERSION@` (`3.72`), `Release: @REL@%{?dist}` (`1`), `Epoch: 1000`, `@CHANGELOG@`, and `%autosetup -p1` (`pykickstart.spec.in:8-10,51,85`).
- Only maintainers (`marmarek`: 3, `fepitre`: 3) bump `version` and `rel`; PRs must not edit `version`, `rel`, or `%changelog`.

## 5. Commits

Since 2024-12-14 (`git log --since=2024-12-14 --no-merges`, `main`): 3 commits (0 excluded), all by Marek Marczykowski-Górecki on `2026-05-10`.

- Subject length (since 2024-12-14): median 18 chars, p90 25.2, range 14-27 (all 22 non-merge commits: median 22.0, p90 36.5, range 13-64). Zero trailing periods.
- Prefixes: 1/3 (`ci: switch to R4.3`; 7/22 historically: `travis:`, `ci:`, `.qubesbuilder:`, `pykickstart:`).
- Bodies and trailers: 2/3 have bodies (median 4 lines; 7/22 historically); `cfd9e618` ends with two `Fixes QubesOS/qubes-issues#N` trailers (3/22 total). Zero fixups/reverts.
- Granularity: median 2 files per commit (7 files on the `3.72` rebase `cfd9e618`).
- Authors (all 22): Frédéric Pierret (11), Marek Marczykowski-Górecki (9), Demi Marie Obenour (2).

## 6. PR descriptions

From 11 PRs in the dataset: 10 merged kept, 1 closed unmerged kept, 0 excluded.

- Visible words (10 merged kept): median 4.5, p75 11.2, max 39 (3 empty bodies). Maintainers (`MEMBER`, n=9): median 3. External contributors (n=1, `DemiMarie` `#6`): 27 words.
- Structure: 1-3 plain sentences with no headings, bullets, folds, or code blocks (0/10 each); 4/10 reference issues. `#5` explicitly defers to the patch commit message (`"See more detailed message in the patch description."`).
- Examples:
  - https://github.com/QubesOS/qubes-pykickstart/pull/11 (39 words, maintainer): `"Fetch sources via git - release tags are signed"`.
  - https://github.com/QubesOS/qubes-pykickstart/pull/6 (27 words, external): `"curl has a better security track record than wget"`.
  - https://github.com/QubesOS/qubes-pykickstart/pull/5 (12 words, maintainer): `"See more detailed message in the patch description."`.
- Closed unmerged (1): `#7` was superseded by `#10` (`"Superseded by #10"`, https://github.com/QubesOS/qubes-pykickstart/pull/7).

## 7. What reviewers ask for

No inline review threads or change-request reviews appear in the 11 PRs (9/10 merged PRs are by `marmarek` or `fepitre`; the only comment is `"Superseded by #10"` on https://github.com/QubesOS/qubes-pykickstart/pull/7). Follow the shared RPM patch-wrapper standards in the [family guide](../families/installer.md): keep patches minimal, self-contained in the `.patch` header, and compatible with Fedora 41 (`host-fc41`) plus signed git-tag verification (`bcl.asc`).

## 8. Avoid

- Re-adding legacy `Makefile` or `Makefile.builder` (explicitly removed in `ae7889ae`) or switching back to unsigned GitHub tarballs (`cfd9e618`).
- Enabling `%bcond_with runtests` unconditionally in the spec (breaks mock builds, `pykickstart.spec.in:1-4`).
- Bumping `version`, `rel`, or `%changelog` in a PR, or widening `.qubesbuilder` away from `host-fc41`.

## 9. Sources

- Commit read: `ae7889aeefbcdab1d8bae38891f6076b3d902d12` (`main`, 2026-05-10)
- Links: https://github.com/QubesOS/qubes-pykickstart, https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-base.yml`, `r4.3/gitlab-host.yml`)
