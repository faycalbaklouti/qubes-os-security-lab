# qubes-python-cffi

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | Python |
| Test | none: `.qubesbuilder` is `{}`, so builderv2 builds nothing |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | upstream tests in `debian-pkg/debian/rules` |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-cffi`-specific facts and exceptions.

## 1. What it is

`qubes-python-cffi` is a legacy Debian `jessie-backports` import of `python-cffi` (`1.9.1-2~bpo8+1`) kept for historical Qubes OS R4.0/R4.1 compatibility. Its `.qubesbuilder` file is empty (`{}`), its `Makefile.builder` restricts builds to `DIST=jessie`, and it is inactive on R4.2/R4.3.

## 2. Code style

- **No linter configs or lint CI:** `.gitlab-ci.yml` includes only `/r4.1/` and `/r4.2/` build templates, not `common.yml`.
- **Python helper (`debian-pkg/debian/gen-backend-versions.py`, 49 lines):** Inherited from Debian Python Modules Team; `#!/usr/bin/python3`, 4-space indentation, single quotes, `.format()`, PEP 8 compliant.
- **Shell test scripts (`debian-pkg/debian/tests/unittests{,3}`):** `#!/bin/sh`, `set -efu`, tab-indented loop bodies.
- **Patches:** Two Debian `git-dpm` patches in `debian-pkg/debian/patches/` (`pydebug-detection`, `kfreebsd-mtime-resolution`).
- **Untrusted inputs:** Vendored Debian source artifacts (`python-cffi_1.9.1.orig.tar.gz`, `*.debian.tar.xz`, `*.dsc`) are committed directly in git rather than fetched by hash or signature.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.1/` and `/r4.2/` `gitlab-{base,vm}.yml`, but `.qubesbuilder` is `{}` so builderv2 builds nothing.
- **Build-time & autopkgtest tests:** `debian-pkg/debian/rules:12-15` overrides `dh_auto_test` to run `{interpreter} -m pytest c/ testing/`; `debian-pkg/debian/tests/control` defines `unittests` and `unittests3` running `pytest --tb=native c testing`.
- **Local verification:** None on R4.3 (retired `jessie`-only repo).

## 4. Packaging

- **Targets:** Legacy `Makefile.builder:1-4` builds `debian-pkg/debian` only when `DIST=jessie`; `.qubesbuilder` is `{}` (intentionally empty for R4.2+, reviewed in [#6](https://github.com/QubesOS/qubes-python-cffi/pull/6)). No repo-root `debian` symlink, no `version`/`rel`, no RPM or Arch packaging.
- **Debian (`debian-pkg/debian/`):** `debhelper (>= 9)`, `pybuild` for Python 2 and 3 (`rules:10`), runs `debian/gen-backend-versions.py` in `override_dh_install` (line 18).
- **Versions and changelogs:** Inherited Debian `changelog` (`1.9.1-2~bpo8+1`), untouched since 2018.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits (last commit 2022-04-18).
- **All-time (`--no-merges`):** 10 commits (fepitre 5, Marek 4, Stefano Rivera 1). Median subject **26.5 chars**, p90 **52.2 chars**; 30% prefixed (`travis:`, `debian/changelog:`); 40% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 5 merged human PRs (all fepitre), 1 closed-unmerged (`#1`), 0 open, 0 excluded.
- **Length and shape:** Median **3.0 visible words**, p75 **6.0 words** (min 0, max 9). 2/5 empty, 0 folds/code blocks.
- **Real examples:**
  - [#6](https://github.com/QubesOS/qubes-python-cffi/pull/6) (9 words): "Add builds for R4.2 with Qubes Builder v2".
  - [#5](https://github.com/QubesOS/qubes-python-cffi/pull/5) (6 words): "We don't need Travis CI anymore."
- **Closed-unmerged PRs (1):** [#1](https://github.com/QubesOS/qubes-python-cffi/pull/1) (`travis: switch to xenial`) was superseded by [#2](https://github.com/QubesOS/qubes-python-cffi/pull/2) (`travis: switch to bionic`).

## 7. What reviewers ask for

- On [#6](https://github.com/QubesOS/qubes-python-cffi/pull/6), marmarek requested changes verifying the empty config (".qubesbuilder is empty here?"); remaining 4 comments (`#4`, `#6`) are `PipelineRetry` triggers. Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Submitting changes to this retired `jessie`-only repository (`.qubesbuilder` is `{}`; modern Debian/Fedora ship `python3-cffi` directly).

## 9. Sources

- Commit read: `376e56ed8894` (`main`, 2022-04-18).
- Repository and PRs: https://github.com/QubesOS/qubes-python-cffi, [#1](https://github.com/QubesOS/qubes-python-cffi/pull/1), [#5](https://github.com/QubesOS/qubes-python-cffi/pull/5), [#6](https://github.com/QubesOS/qubes-python-cffi/pull/6)
