# qubes-python-daemon

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | retired (Travis-only, R4.0/R4.1 era) |
| Lint | none in CI |
| Reuse | n/a |
| Fixtures | n/a |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-daemon`-specific facts and exceptions.

## 1. What it is

`qubes-python-daemon` is a retired Qubes OS R4.0 CentOS 7 RPM packaging repository for PyPI `python-daemon` (`2.2.3-1`). It has had a single commit since February 2020, has no `.qubesbuilder` or `.gitlab-ci.yml`, and was superseded by a COPR repository for missing CentOS Python packages ([#1](https://github.com/QubesOS/qubes-python-daemon/pull/1)).

## 2. Code style

- **No linter configs or GitLab CI:** Contains only `.travis.yml`, `Makefile`, `Makefile.builder`, `python-daemon.spec.in`, `version`, `rel`, and `python-daemon-2.2.3.tar.gz.sha512`.
- **Untrusted inputs:** `Makefile:8-12` fetches the PyPI tarball via `wget` to `$@.UNTRUSTED` and checks `sha512sum --status -c` (typo on line 11 prints `"Wrong SHA256 checksum"` while verifying SHA-512).

## 3. Tests and CI

- **CI:** Obsolete `.travis.yml` (`DISTS_VM=centos7 USE_QUBES_REPO_VERSION=4.0`). No GitLab CI or builderv2 integration.
- **Build-time tests:** None (`python-daemon.spec.in` has no `%check` and deletes `%{python3_sitelib}/tests` in `%install`, line 43).

## 4. Packaging

- **Targets (`Makefile.builder:1-5`):** `vm` / `centos7` RPM (`python-daemon.spec`) only. No `.qubesbuilder`, no Debian or Arch packaging.
- **RPM (`python-daemon.spec.in`, 51 lines):** `Version: @VERSION@`, `Release: @REL@%{?dist}`, legacy `%py3_build`/`%py3_install`, and `@CHANGELOG@`.
- **Versions and changelogs:** `version` (`2.2.3`) and `rel` (`1`), untouched since initial commit.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits.
- **All-time (`--no-merges`):** 1 commit (`c3a11be`, 2020-02-06, Frédéric Pierret (fepitre), `Initial commit`, 14 chars, with a 2-line body noting it was adapted from Fedora without tests because CentOS 7 lacked test dependencies).

## 6. PR descriptions

- **Dataset (the PR export):** 0 merged PRs, 1 closed-unmerged PR ([#1](https://github.com/QubesOS/qubes-python-daemon/pull/1), by fepitre, empty body), 0 open, 0 excluded.
- **Closed-unmerged PRs (1):** [#1](https://github.com/QubesOS/qubes-python-daemon/pull/1) (`Allow build for CentOS distributions`) was closed because Qubes moved missing CentOS Python packages to COPR.

## 7. What reviewers ask for

- On [#1](https://github.com/QubesOS/qubes-python-daemon/pull/1), fepitre closed the PR noting "We use COPR repo for building CentOS with missing python packages." This signals the repository itself is retired.

## 8. Avoid

- Opening PRs against this retired R4.0 CentOS 7 repository (no `.qubesbuilder`, no GitLab CI, superseded by COPR and distro packages).

## 9. Sources

- Commit read: `c3a11be88de9` (`main`, 2020-02-06).
- Repository and PRs: https://github.com/QubesOS/qubes-python-daemon, [#1](https://github.com/QubesOS/qubes-python-daemon/pull/1)
