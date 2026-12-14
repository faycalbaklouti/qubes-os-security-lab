# qubes-xorg-x11-drv-intel

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | Shell |
| Test | `./qb -c xorg-x11-drv-intel -d host-fc37 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-xorg-x11-drv-intel`-specific facts and exceptions.

## 1. What it is

`qubes-xorg-x11-drv-intel` packages a 2021 git snapshot of `xf86-video-intel` (`2.99.917-50.20210126`) for Qubes OS R4.0-R4.2 dom0 (Fedora). It is a legacy Fedora spec repository not enabled for R4.3.

## 2. Code style

- **No linter configs or lint CI:** `.gitlab-ci.yml` includes only `/r4.0/`, `/r4.1/`, and `/r4.2/` build templates, not `common.yml`.
- **Scripts and patches:** `make-git-snapshot.sh` (`#!/bin/sh`, 22 lines, 8 pre-existing `shellcheck` warnings) is Fedora's snapshot helper. Two patches exist: `intel-gcc-pr65873.patch` (plain `diff -up`) and `0001-sna-Avoid-clobbering-output-physical-size-with-xf86O.patch` (`git format-patch` from upstream Intel driver). Do not reformat them.
- **Untrusted inputs:** `.qubesbuilder:7-9` verifies the Qubes-hosted snapshot tarball (`https://ftp.qubes-os.org/distfiles/xf86-video-intel-20210126.tar.bz2`) with `sha512: xf86-video-intel-20210126.tar.bz2.sha512`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.0/gitlab-dom0.yml`, `/r4.1/gitlab-{base,dom0}.yml`, and `/r4.2/gitlab-{base,host}.yml` only.
- **Build-time tests:** None (`xorg-x11-drv-intel.spec` has no `%check` section).
- **Local build command (from `qubes-builderv2`, R4.2 config):**
  ```sh
  ./qb -c xorg-x11-drv-intel -d host-fc37 package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host` RPM only (`xorg-x11-drv-intel.spec`). No VM, Debian, or Arch packaging.
- **Static `.spec` quirk (`xorg-x11-drv-intel.spec`, 530 lines):** Not a `.spec.in` template; there are **no `version` or `rel` files**, and the spec retains Fedora's historical `%changelog`. Sets `%undefine _hardened_build` (line 6), `%define gitdate 20210126` (line 3), `ExclusiveArch: %{ix86} x86_64` (line 26), and applies `Patch0` and `Patch4`.
- **Versions and changelogs:** Maintainer-managed; `3e695b4` tagged `version 2.99.917-50.20210126`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits (last commit 2022-12-15).
- **All-time (`--no-merges`):** 11 commits (Marek 8, fepitre 2, Demi Marie Obenour 1). Median subject **29 chars**, p90 **57 chars**; 9.1% prefixed (`.qubesbuilder:`); 27.3% have bodies.

## 6. PR descriptions

- **Dataset (the PR export):** 2 merged human PRs (DemiMarie 1, fepitre 1), 0 closed-unmerged, 0 open, 0 excluded.
- **Length and shape:** Median **18.0 visible words**, p75 **22.5 words** (9 and 27 words); 0 folds/code blocks.
- **Real examples:**
  - [#1](https://github.com/QubesOS/qubes-xorg-x11-drv-intel/pull/1) (27 words, DemiMarie): "curl has a better security track record than wget".
  - [#2](https://github.com/QubesOS/qubes-xorg-x11-drv-intel/pull/2) (9 words, fepitre): "Add builds for R4.2 with Qubes Builder v2".

## 7. What reviewers ask for

- Only 1 `PipelineRetry` comment exists on [#2](https://github.com/QubesOS/qubes-xorg-x11-drv-intel/pull/2) (0 substantive review threads). Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Submitting R4.3 PRs here (stopped at R4.2; modern Xorg defaults to `modesetting` on Intel Gen4+, see `qubes-xorg-x11-server/06_use-intel-only-on-pre-gen4.diff`).
- Removing `%undefine _hardened_build` or reformatting Fedora's 530-line spec.

## 9. Sources

- Commit read: `3e695b4d5761` (`main`, 2022-12-15).
- Repository and PRs: https://github.com/QubesOS/qubes-xorg-x11-drv-intel, [#1](https://github.com/QubesOS/qubes-xorg-x11-drv-intel/pull/1), [#2](https://github.com/QubesOS/qubes-xorg-x11-drv-intel/pull/2)
