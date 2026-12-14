# qubes-xorg-x11-server

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | Shell |
| Test | `./qb -c xorg-x11-server -d host-fc41 -d vm-fc44 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-xorg-x11-server`-specific facts and exceptions.

## 1. What it is

`qubes-xorg-x11-server` packages the upstream X.Org X11 server (`xorg-server-21.1.23`) as RPMs for Qubes OS dom0 and VMs (used by `sys-gui` / Interface qubes). Qubes maintains it to carry hardware quirks and Xephyr DPI fixes on top of Fedora's packaging.

## 2. Code style

- **No linter configs or lint CI:** `.gitlab-ci.yml` includes only builderv2 templates, not `common.yml`.
- **Patches:** Qubes-authored and Fedora C patches follow X.org server C style (4-space indent, K&R braces) and use `git format-patch` headers (`0001-Xephyr-fix-setting-physical-output-size.patch:1-19`, `0001-xfree86-fix-enumerating-resolutions-on-NovaCustom-V5.patch`). One inherited Debian patch uses unified `.diff` (`06_use-intel-only-on-pre-gen4.diff`).
- **Scripts:** `xvfb-run.sh` (verified with `xvfb-run.sh.sha512`), `xserver-sdk-abi-requires` (`#!/bin/sh`), and `driver-abi-rebuild.sh` (Fedora helper, 23 pre-existing `shellcheck` warnings) are imported verbatim; do not reformat them.
- **Untrusted inputs:** `.qubesbuilder:11-13` verifies the upstream tarball with `sha512: xorg-server-@VERSION@.tar.xz.sha512`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.3/gitlab-base.yml`, `/r4.3/gitlab-host.yml`, and `/r4.3/gitlab-vm.yml` (build, container install, and `reprotest`).
- **Build-time tests:** None (`xorg-x11-server.spec.in` has no `%check` section).
- **Local build commands (from `qubes-builderv2`):**
  ```sh
  ./qb -c xorg-x11-server -d host-fc41 package fetch prep build
  ./qb -c xorg-x11-server -d vm-fc44 package fetch prep build
  ```
- **Live verification:** Install rebuilt `xorg-x11-server-*` RPMs on a Qubes OS 4.3 dom0 or GUI VM and verify Xorg/Xephyr startup, DPI/resolution detection, and driver ABI compatibility.

## 4. Packaging

- **Pure builderv2:** Legacy `Makefile` and `Makefile.builder` were dropped in `49a9083`. Do not re-add them.
- **Targets (`.qubesbuilder`):** `host` and `vm` RPM builds (`xorg-x11-server.spec`, VM added in `50b6ef6`). No Debian or Arch packaging.
- **RPM (`xorg-x11-server.spec.in`, 425 lines):** Sets `%undefine _hardened_build` and `%undefine _strict_symbol_defs_build` (lines 2-3), declares Xorg SDK ABI macros (`ansic 0.4`, `videodrv 25.2`, `xinput 24.4`, `extension 10.0`, lines 6-13), uses `Version: @VERSION@`, `Release: @REL@%{?dist}`, `%autosetup -p1 -n %{pkgname}-%{version}` (line 232), `%meson` / `%meson_build` / `%meson_install` (lines 255-317), an empty main `%files` package (line 351, required for split debuginfo dependencies, `4578e57`), and `@CHANGELOG@` (line 425). Applies 7 patches (`Patch0`-`Patch3`, `Patch6`-`Patch8`, lines 36-49).
- **Versions and changelogs:** Maintainers bump `rel` in `version X.Y-R` commits (`233e101`). PRs must not bump `rel`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 5 commits, 100% Marek Marczykowski-Górecki. Median subject **20 chars**, p90 **36 chars**; 1/5 prefixed (`rpm: add empty main package`); 3/5 have 1-3 line bodies (`Needed for DPI detection in sys-gui`, `QubesOS/qubes-issues#10840`).
- **All-time (`--no-merges`):** 11 commits, 100% Marek. Median **36 chars**, p90 **51 chars**; 9.1% prefixed; 45.5% have bodies. (`release4.2` stays on `1.20.14-27`.)

## 6. PR descriptions

- **Dataset (the PR export):** 1 merged human PR (marmarek), 0 closed-unmerged, 0 open, 0 excluded.
- **Length and shape:** **17 visible words** (median/p75 both 17): three bulleted commit summaries plus an issue link, no `<details>` folds or code blocks.
- **Real example:** [#1](https://github.com/QubesOS/qubes-xorg-x11-server/pull/1) (17 words): "Fix setting physical output size in Xephyr".

## 7. What reviewers ask for

- Only 4 `PipelineRefresh`/`PipelineRetry` CI trigger comments exist on [#1](https://github.com/QubesOS/qubes-xorg-x11-server/pull/1) (0 substantive review comments; most changes were pushed directly to `main`). Follow the family review expectations in [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Re-adding legacy `Makefile` or `Makefile.builder`.
- Removing `%undefine _hardened_build`, `%undefine _strict_symbol_defs_build`, or the empty `%files` section (`xorg-x11-server.spec.in:2-3,351`).
- Bumping `rel` in a PR, or updating X.org across minor ABI breaks without checking `ansic`/`videodrv`/`xinput`/`extension` macros.

## 9. Sources

- Commit read: `4578e5786206` (`main`, 2026-06-18).
- Repository and PRs: https://github.com/QubesOS/qubes-xorg-x11-server, [#1](https://github.com/QubesOS/qubes-xorg-x11-server/pull/1)
