# qubes-linux-gbulb

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c linux-gbulb -d host-fc41 -d vm-bookworm -d vm-trixie package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-linux-gbulb`-specific facts and exceptions.

## 1. What it is

`qubes-linux-gbulb` packages the upstream PyPI `gbulb` library (`0.6.6`, GLib event loop for `asyncio`) for Qubes OS dom0 (Fedora 41), Fedora 41 VMs, and Debian 12/13 VMs. Building on Fedora 42+ and Debian forky+ was intentionally disabled (`ec33a09`, `a65b326`) because newer GLib no longer needs `gbulb`.

## 2. Code style

- **No linter configs or lint CI:** `.gitlab-ci.yml` includes only builderv2 templates, not `common.yml`.
- **Scripts and patches:** `debian-quilt` (`#!/bin/bash`, `set -e`, `set -o pipefail`, 2 pre-existing `shellcheck` warnings) is a legacy v1 helper; builderv2 uses `@PLUGINS_DIR@/source_deb/scripts/debian-quilt`. `setup-cfg.patch` (9 lines) is a plain `diff -u` Debian-only patch adding `[metadata] name = gbulb`.
- **Untrusted inputs:** `.qubesbuilder:26-28` pins the tarball with `sha256: gbulb-@VERSION@.tar.gz.sha256`; legacy `Makefile:15` verifies with `sha256sum --strict --status -c`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.2/` and `/r4.3/` `gitlab-{base,host,vm}.yml` (build, install, and `reprotest`).
- **Build-time tests:** RPM (`python3-gbulb.spec.in:50-51`) runs **`%tox`** in `%check` (one of only two active R4.3 repos running `%check`). Debian (`debian-pkg/debian/rules:10-11`) runs `pybuild` tests during build (no `nocheck`).
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c linux-gbulb -d host-fc41 package fetch prep build
  ./qb -c linux-gbulb -d vm-bookworm package fetch prep build
  ./qb -c linux-gbulb -d vm-trixie package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host`, `vm-fc41` (RPM `python3-gbulb.spec`), and `vm-bookworm`, `vm-trixie` (Debian `debian-pkg/debian`). Explicitly omitted on Fedora 42+ and Debian forky+. No `archlinux/`.
- **RPM (`python3-gbulb.spec.in`, 57 lines):** `Version: @VERSION@`, `Release: @REL@%{?dist}`, `%autosetup -p1 -n %{mod_name}-%{version}`, `SETUPTOOLS_SCM_PRETEND_VERSION=%{version}`, `%pyproject_wheel`/`%pyproject_install`/`%pyproject_save_files`, and `@CHANGELOG@`.
- **Debian (`debian-pkg/debian/`, symlink `debian -> debian-pkg/debian/`):** `pybuild-plugin-pyproject`, computes `SETUPTOOLS_SCM_PRETEND_VERSION` from `dpkg-parsechangelog` (`rules:8`), applies `series-debian.conf` via `debian-quilt`. Note `series-debian.conf:1-2` still lists two deleted Python 3.13 patch names silently skipped when absent, plus `setup-cfg.patch`.
- **Versions and changelogs:** Maintainer-only `version 0.6.6-R` commits (`92f1ed6`, `a793b63`) bump `rel` and `debian-pkg/debian/changelog`. PRs must not touch either.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 4 commits, 100% Marek Marczykowski-Górecki (`Disable building on F42+`, `version 0.6.6-2`, `Disable building on Debian forky and newer`, `version 0.6.6-3`). Median subject **19.5 chars**, p90 **36.6 chars**; 0 prefixes; 2/4 have 1-line bodies.
- **All-time (`--no-merges`):** 46 commits (Marek 29, fepitre 12, pwmarcz 2, Demi Marie Obenour 2, jpouellet 1). Median **20 chars**, p90 **39 chars**; 17.4% prefixed; 19.6% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 12 merged human PRs (fepitre 7, marmarek 4, pwmarcz 1), 2 closed-unmerged, 0 open, 0 excluded.
- **Length and shape:** Median **3.0 visible words**, p75 **5.2 words** (min 0, max 10). 4/12 empty, 4/12 carry a single issue/PR reference, 0 folds/headings/code blocks.
- **Real examples:**
  - [#14](https://github.com/QubesOS/qubes-linux-gbulb/pull/14) (10 words): "It has glib new enough to not require gbulb anymore."
  - [#6](https://github.com/QubesOS/qubes-linux-gbulb/pull/6) (5 words): "Needed for QubesOS/qubes-core-qrexec#29."
  - [#13](https://github.com/QubesOS/qubes-linux-gbulb/pull/13) (3 words): "QubesOS/qubes-issues#9402"
- **Closed-unmerged PRs (2):** Both [#1](https://github.com/QubesOS/qubes-linux-gbulb/pull/1) and [#4](https://github.com/QubesOS/qubes-linux-gbulb/pull/4) were superseded by later distro/CI PRs (`#2`/`#3`, `#5`) without review comments.

## 7. What reviewers ask for

- All 9 comments on merged PRs (`#8`, `#10`) are `PipelineRetry` CI triggers from `marmarek` (0 substantive code-review threads). Follow [the family guide](../families/packaging-userland.md) and ensure `%tox` and Debian `pybuild` tests pass.

## 8. Avoid

- Re-enabling Fedora 42+ or Debian forky+ builds (intentionally retired in `ec33a09` and `a65b326`).
- Adding a patch only to `python3-gbulb.spec.in` without adding it to `series-debian.conf` if Debian needs it.
- Bumping `rel` or editing `debian-pkg/debian/changelog` in a PR.

## 9. Sources

- Commit read: `a793b63b2224` (`main`, 2026-09-01).
- Repository and PRs: https://github.com/QubesOS/qubes-linux-gbulb, [#6](https://github.com/QubesOS/qubes-linux-gbulb/pull/6), [#13](https://github.com/QubesOS/qubes-linux-gbulb/pull/13), [#14](https://github.com/QubesOS/qubes-linux-gbulb/pull/14)
