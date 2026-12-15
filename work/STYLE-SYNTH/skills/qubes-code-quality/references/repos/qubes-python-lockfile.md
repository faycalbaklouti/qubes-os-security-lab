# qubes-python-lockfile

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | retired (Travis-only, R4.0/R4.1 era) |
| Lint | none in CI |
| Reuse | n/a |
| Fixtures | n/a |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-lockfile`-specific facts and exceptions.

## 1. What it is

`qubes-python-lockfile` is a retired Qubes OS R4.0 CentOS 7 RPM packaging repository for PyPI `lockfile` (`0.11.0-1`, dependency of `qubes-python-daemon`). It has had a single commit since February 2020, has no `.qubesbuilder` or `.gitlab-ci.yml`, and is inactive on R4.2/R4.3.

## 2. Code style

- **No linter configs or GitLab CI:** Contains only `.travis.yml`, `Makefile`, `Makefile.builder`, `python-lockfile.spec.in`, `version`, and `lockfile-0.11.0.tar.gz.md5`.
- **Untrusted inputs:** The **only repository in this family using MD5** (`lockfile-0.11.0.tar.gz.md5`); `Makefile:8-12` fetches via `wget` to `$@.UNTRUSTED` and checks `md5sum --status -c` (with a copy-paste typo on line 11 printing `"Wrong SHA256 checksum"`). Never reuse MD5 in active repos.

## 3. Tests and CI

- **CI:** Obsolete `.travis.yml` (`DISTS_VM=centos7 USE_QUBES_REPO_VERSION=4.0`). No GitLab CI or builderv2 integration.
- **Build-time tests:** `python-lockfile.spec.in:69-70` defines `%check` running `PYTHONPATH=$(pwd) nosetests-3.6` (CentOS 7 / Python 3.6 era).

## 4. Packaging

- **Targets (`Makefile.builder:1-5`):** `vm` / `centos7` RPM (`python-lockfile.spec`) only. No `.qubesbuilder`, no Debian or Arch packaging.
- **RPM (`python-lockfile.spec.in`, 86 lines):** Uses `Version: @VERSION@` and `@CHANGELOG@`, but hardcodes `Release: 1%{?dist}` (line 14) with **no `rel` file**. Builds Sphinx HTML docs (`sphinx-build-3.6`, line 59) into `python-lockfile-doc`.
- **Versions and changelogs:** `version` (`0.11.0`), untouched since initial commit.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits.
- **All-time (`--no-merges`):** 1 commit (`c5d611b`, 2020-02-06, Frédéric Pierret (fepitre), `Initial commit`, 14 chars, no body).

## 6. PR descriptions

- **Dataset (the PR export):** 0 PRs on GitHub (single direct commit). Follow [the family guide](../families/packaging-userland.md).

## 7. What reviewers ask for

- No PR review threads exist in the PR export. Like sibling `qubes-python-daemon`, this CentOS 7 repository is retired.

## 8. Avoid

- Opening PRs against this retired R4.0 CentOS 7 repository or copying its MD5 verification pattern into active repos.

## 9. Sources

- Commit read: `c5d611be1bd3` (`main`, 2020-02-06).
- Repository: https://github.com/QubesOS/qubes-python-lockfile
