# qubes-salt

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | Shell |
| Test | `./qb -c salt -d host-fc41 -d vm-fc44 -d vm-trixie package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-salt`-specific facts and exceptions.

## 1. What it is

`qubes-salt` packages upstream Salt (`salt-3007.15`) for Qubes OS dom0 (Fedora) and VMs (Fedora, Debian, Ubuntu). Qubes carries this downstream package to ship a tested Salt release with Python 3.13/3.14 compatibility and relaxed dependency pins across supported distributions. Qubes-specific Salt formulas live in `qubes-mgmt-salt*`, not here.

## 2. Code style

- **No linter configs or lint CI:** No `.pylintrc`, `pyproject.toml`, or `.shellcheckrc`; `.gitlab-ci.yml` does not include `common.yml`.
- **Patches:** Upstream/Qubes Python patches follow Salt's style (4-space indent, double quotes) and use `git format-patch` headers with rationale and upstream issue links (`0001-Drop-versioned-dependencies.patch:1-9`, `0001-Use-timezone-aware-datetime-objects-for-UTC-too.patch:1-12`). Only `contextvars.patch` and `0001-Fix-Python3.13-compatibility-regarding-maxsplit.patch` are plain unified diffs.
- **Scripts:** RPM SysV init scripts (`salt-api`, `salt-master`, `salt-minion`, `salt-syndic`, `#!/bin/sh`) and Debian maintainer scripts (`debian-pkg/debian/salt-*.{init,postinst,postrm}`, `#!/bin/sh`, `set -e`/`set -eu`) are inherited from Fedora/Debian. Keep diffs minimal; do not reformat untouched lines.
- **Untrusted inputs:** `.qubesbuilder:33-38` verifies the upstream tarball with `sha512: salt-@VERSION@.tar.gz.sha512` (GPG `signature:` + `SALT-PROJECT-GPG-PUBKEY-2023.pub` is commented out because upstream stopped publishing tarball signatures, commit `126f821`).

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.3/gitlab-base.yml`, `/r4.3/gitlab-host.yml`, and `/r4.3/gitlab-vm.yml` (builderv2 fetch, build, container install, and `reprotest`).
- **Build-time checks:** RPM (`salt.spec.in:271-272`) runs `%pyproject_check_import -t`. Debian (`debian-pkg/debian/rules:7,34-38`) sets `DEB_BUILD_OPTIONS += nocheck`; `debian-pkg/debian/tests/control` defines an `autopkgtest` pytest command.
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c salt -d host-fc41 package fetch prep build
  ./qb -c salt -d vm-fc44 package fetch prep build
  ./qb -c salt -d vm-trixie package fetch prep build
  ```
- **Live verification:** Test both direct execution and Salt states (`qubesctl --skip-dom0 --targets=testvm state.single pkg.installed some-package`); in [#13](https://github.com/QubesOS/qubes-salt/pull/13), `pkg.install` worked while `pkg` state failed on F42.

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host-fc37`, `host-fc41`, `vm-fc40` through `vm-fc45` (RPM `salt.spec`), plus `vm-bookworm`, `vm-trixie`, `vm-noble` (Debian `debian-pkg/debian`). No `archlinux/`.
- **RPM (`salt.spec.in`, 389 lines):** `Version: @VERSION@%{?__rc_ver}`, `Release: @REL@%{?dist}`, `%changelog` `@CHANGELOG@`, `%pyproject_wheel`/`%pyproject_install`, and `%{?python_disable_dependency_generator}` (`salt.spec.in:113`, `d85fbe2`).
- **Dual-patch duplication rule (critical):** All 6 shared patches (`contextvars.patch`, `0002-Hide-known-DeprecationWarning-related-to-PEP-594.patch`, `0001-Use-timezone-aware-datetime-objects-for-UTC-too.patch`, `0001-Drop-versioned-dependencies.patch`, `0002-Drop-Windows-dependencies.patch`, `0001-Fix-Python3.13-compatibility-regarding-maxsplit.patch`) are stored **verbatim in both repo root** (`salt.spec.in:43-48`) **and `debian-pkg/debian/patches/`** (`debian-pkg/debian/patches/series:7-12`). Debian also carries 5 active Debian-only patches (`series:1-6`). Note stale unreferenced `0001-Fix-Python3.13-compatibility-regarding-urllib.parse-.patch` at root.
- **Versions and changelogs:** Maintainer-only `version X.Y-R` commits (`122ad67`, `2da4d7f`) bump `rel` and `debian-pkg/debian/changelog`. PRs must not touch either.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 21 commits, 100% Marek Marczykowski-Górecki. Median subject **17 chars**, p90 **28 chars** (non-version: median 20, p90 36). Prefixes in 2/21 (9.5%: `ci:`, `rpm:`); plain capitalized subjects (`Update to 3007.15`, `Build for F45 too`) dominate. 10/21 (47.6%) have bodies (1-8 lines) with bare `QubesOS/qubes-issues#N` (4), `Fixes` (1), or upstream links.
- **All-time (`--no-merges`):** 72 commits (Marek 64, fepitre 8). Median **23.5 chars**, p90 **45 chars**; 15.3% prefixed; 48.6% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 14 merged human PRs (12 marmarek, 2 fepitre), 0 closed-unmerged, 2 open (`#14`, `#16`), 0 bot/AI PRs.
- **Length and shape:** Median **6.0 visible words**, p75 **16.0 words** (min 0, max 46). 3/14 empty, 11/14 carry an issue link (3 with `Fixes`), 1/14 (`#10`) uses a 6-bullet patch checklist, 0 `<details>` folds, 0 code blocks.
- **Real examples:**
  - [#9](https://github.com/QubesOS/qubes-salt/pull/9) (11 words): "RPM packaging based on salt-3007.1-1.fc42.src. Debian adjusted manually."
  - [#4](https://github.com/QubesOS/qubes-salt/pull/4) (28 words): "Drop patches included upstream already."
  - [#15](https://github.com/QubesOS/qubes-salt/pull/15) (4 words): "Fixes QubesOS/qubes-issues#10418"

## 7. What reviewers ask for

- **Packaging discipline (no RPM `Epoch:`):** On [#1](https://github.com/QubesOS/qubes-salt/pull/1), marmarek rejected bumping `Epoch:` because "I don't like setting epoch here. It would force us to maintain this package for quite some time".
- **Live state-execution tests, not just build/module checks:** On [#13](https://github.com/QubesOS/qubes-salt/pull/13), marmarek tested `state.single pkg.installed` because "calling it via `pkg` _state_ doesn't" work even when `pkg.install` does.
- **Downstream compatibility for major bumps:** On [#14](https://github.com/QubesOS/qubes-salt/pull/14), marmarek coordinated SecureDrop Workstation openQA testing before merging Salt 3008.2 ("Is there an easy way to test SD Workstation with it ahead of the time?").
- **Builder testing before opening:** External PR [#16](https://github.com/QubesOS/qubes-salt/pull/16) admitting "i haven't tested this with a qubesbuilder qube yet" remains unmerged.

## 8. Avoid

- Updating a shared patch at repo root without updating its verbatim copy in `debian-pkg/debian/patches/` and `series`.
- Setting or bumping RPM `Epoch:` ([#1](https://github.com/QubesOS/qubes-salt/pull/1)).
- Bumping `rel` or editing `debian-pkg/debian/changelog` in a PR, or submitting untested patches ([#16](https://github.com/QubesOS/qubes-salt/pull/16)).
- Re-enabling Fedora's automatic Python dependency generator without F43+ verification (`d85fbe2`).

## 9. Sources

- Commit read: `122ad678634b` (`main`, 2026-10-07).
- Repository and PRs: https://github.com/QubesOS/qubes-salt, [#1](https://github.com/QubesOS/qubes-salt/pull/1), [#4](https://github.com/QubesOS/qubes-salt/pull/4), [#9](https://github.com/QubesOS/qubes-salt/pull/9), [#13](https://github.com/QubesOS/qubes-salt/pull/13), [#14](https://github.com/QubesOS/qubes-salt/pull/14), [#15](https://github.com/QubesOS/qubes-salt/pull/15), [#16](https://github.com/QubesOS/qubes-salt/pull/16)
