# qubes-xfce4-screensaver

Shared userland packaging rules live in [`../FAMILY.md`](../FAMILY.md). This guide records `qubes-xfce4-screensaver`-specific facts and exceptions.

## 1. What it is
`qubes-xfce4-screensaver` packages upstream `xfce4-screensaver` (`4.18.4`) for Qubes OS dom0 (Fedora). Qubes maintains this repo to backport lock-screen overlay and input-grab security fixes from upstream Xfce before Fedora ships them.

## 2. Code style
- **No linter configs or lint CI:** Pure packaging repository (`.spec.in` and C patches); `.gitlab-ci.yml` does not include `common.yml`.
- **Patches:** All 3 patches (`0001-manager-Use-only-one-permanent-window-as-overlay.patch`, `0002-manager-Grab-devices-on-overlay-when-recreating-wind.patch`, `0003-manager-Fix-keyboard-leak-when-recreating-windows.patch`) are verbatim `git format-patch` cherry-picks from upstream Xfce (`(cherry picked from commit ...)`), matching Xfce's GTK C style (4-space indent, space before `(` in calls and definitions).
- **Untrusted inputs:** `.qubesbuilder:7-9` pins the upstream tarball with `sha512: xfce4-screensaver-@VERSION@.tar.bz2.sha512`.

## 3. Tests and CI
- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.3/gitlab-base.yml` and `/r4.3/gitlab-host.yml` (dom0 `host-fc41` build, install, and `reprotest`).
- **Build-time tests:** None (`xfce4-screensaver.spec.in` has no `%check`; `%install` runs `desktop-file-install`, lines 62-74).
- **Local build command (from `qubes-builderv2`):**
  ```sh
  ./qb -c xfce4-screensaver -d host-fc41 package fetch prep build
  ```
- **Live verification:** Install the built RPM in a Qubes OS 4.3 dom0 session and verify screen locking, multi-monitor reconfiguration, and keyboard/pointer grab isolation on a live `:0` display.

## 4. Packaging
- **Pure builderv2:** Created in Sept 2025 (`03d73d9`) with `.qubesbuilder` only and no legacy `Makefile` or `Makefile.builder`. Do not add them.
- **Targets (`.qubesbuilder`):** `host` RPM only (`xfce4-screensaver.spec`). No VM, Debian, or Arch builds.
- **RPM (`xfce4-screensaver.spec.in`, 102 lines):** `Version: @VERSION@`, `Release: @REL@%{?dist}`, `Patch1`-`Patch3`, `%autosetup -p1` (line 45), `%configure --with-systemd --enable-pam --enable-locking` (line 49), removes conflicting D-Bus service `org.xfce.ScreenSaver.service` (line 59), and `@CHANGELOG@` (line 102).
- **Versions and changelogs:** Maintainer-only `version 4.18.4-R` commits (`3af15a1`, `adabecf`) bump `rel` alone. PRs must not bump `rel`.

## 5. Commits
- **Since 2024-12-14 (`--no-merges`, equals all-time):** 6 commits, 100% Marek Marczykowski-Górecki. Median subject **36 chars**, p90 **46.5 chars** (non-version: median 38, p90 52.8). Zero prefixes; 2/6 commits (both backports) have 1-line bodies linking the upstream Xfce issue/MR.

## 6. PR descriptions
- **Dataset (`prs/qubes-xfce4-screensaver.jsonl`):** 0 PRs on GitHub (all 6 commits were pushed directly to `main`). Follow the concise packaging PR norms in [`../FAMILY.md`](../FAMILY.md).

## 7. What reviewers ask for
- No PR review threads exist in `prs/qubes-xfce4-screensaver.jsonl`. Follow [`../FAMILY.md`](../FAMILY.md): backport verbatim upstream Xfce commits with `(cherry picked from commit ...)` and link the upstream issue/MR.

## 8. Avoid
- Writing custom downstream C workarounds instead of cherry-picking upstream Xfce fixes.
- Adding legacy `Makefile`/`Makefile.builder`, restoring `org.xfce.ScreenSaver.service` (`xfce4-screensaver.spec.in:59`), or bumping `rel` in a PR.

## 9. Sources
- Commit read: `adabecf721d9` (`main`, 2026-04-14).
- Data files: `data/git_stats.json`, `data/repo_packaging_matrix.json`, `data/pr_stats.json` (from `prs/qubes-xfce4-screensaver.jsonl`, 0 PRs).
- Repository: https://github.com/QubesOS/qubes-xfce4-screensaver
