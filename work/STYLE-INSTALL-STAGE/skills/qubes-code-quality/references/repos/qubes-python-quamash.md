# qubes-python-quamash

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | Ruby |
| Test | retired (Travis-only, R4.0/R4.1 era) |
| Lint | none in CI |
| Reuse | n/a |
| Fixtures | n/a |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-python-quamash`-specific facts and exceptions.

## 1. What it is

`qubes-python-quamash` is a retired Qubes OS R4.1 RPM packaging repository for PyPI `Quamash` (`0.6.1`, Qt `asyncio` event loop). Upstream `quamash` was superseded by `qasync` (packaged in `qubes-python-qasync`), and this repo has had no commits since August 2020.

## 2. Code style

- **No linter configs or GitLab CI:** Contains only `.travis.yml`, `Makefile.builder`, `python3-Quamash.spec`, `.gitignore`, and a vendored `Quamash-0.6.1.tar.gz` tarball committed directly in git.
- **Untrusted inputs:** No `Makefile` or `.qubesbuilder` fetch verification; the upstream tarball is committed directly in git (do not repeat this pattern in active repos).

## 3. Tests and CI

- **CI:** Obsolete `.travis.yml` importing `QubesOS/qubes-continuous-integration:R4.1/travis-*-r4.1.yml`. No GitLab CI or builderv2 integration.
- **Build-time tests:** None (`python3-Quamash.spec` has no `%check` section).

## 4. Packaging

- **Targets (`Makefile.builder:1-3`):** Non-CentOS RPM (`python3-Quamash.spec`) only. No `.qubesbuilder`, no `Makefile`, no `version`/`rel`, no Debian or Arch packaging.
- **RPM (`python3-Quamash.spec`, 41 lines):** Static `.spec` (not `.spec.in`), hardcoded `Version: 0.6.1` and `Release: 1%{?dist}`, legacy `%py3_build`/`%py3_install`, `BuildRequires: python3-PyQt4` (line 15), and an empty `%changelog` (line 41).

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits (last commit 2020-08-07).
- **All-time (`--no-merges`):** 6 commits (fepitre 5, Marek 1). Median subject **21 chars**, p90 **28 chars**; 50% prefixed (`travis:`); 33.3% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 4 merged human PRs (all fepitre), 1 closed-unmerged (`#1`), 0 open, 0 excluded.
- **Length and shape:** Median **1.5 visible words**, p75 **3.0 words** (0 or 3 words: either empty or a bare `QubesOS/qubes-issues#N` line).
- **Real examples:**
  - [#4](https://github.com/QubesOS/qubes-python-quamash/pull/4) (3 words): "QubesOS/qubes-issues#5529".
  - [#2](https://github.com/QubesOS/qubes-python-quamash/pull/2) (3 words): "QubesOS/qubes-issues#4613".
- **Closed-unmerged PRs (1):** [#1](https://github.com/QubesOS/qubes-python-quamash/pull/1) (`travis: switch to xenial`) was superseded by [#2](https://github.com/QubesOS/qubes-python-quamash/pull/2) (`travis: switch to bionic`).

## 7. What reviewers ask for

- Zero review comments exist in the PR export. Follow [the family guide](../families/packaging-userland.md); active Qt `asyncio` work belongs in `qubes-python-qasync`.

## 8. Avoid

- Submitting changes here; Qt `asyncio` packaging moved to `qubes-python-qasync`.
- Committing upstream `.tar.gz` tarballs into git in active packaging repositories.

## 9. Sources

- Commit read: `7629d80fa3de` (`main`, 2020-08-07).
- Repository and PRs: https://github.com/QubesOS/qubes-python-quamash, [#1](https://github.com/QubesOS/qubes-python-quamash/pull/1), [#2](https://github.com/QubesOS/qubes-python-quamash/pull/2), [#4](https://github.com/QubesOS/qubes-python-quamash/pull/4)
