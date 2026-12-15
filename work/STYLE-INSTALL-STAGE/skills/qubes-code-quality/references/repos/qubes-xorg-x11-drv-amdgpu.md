# qubes-xorg-x11-drv-amdgpu

| | |
|---|---|
| Family | `packaging-userland` ([family guide](../families/packaging-userland.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c xorg-x11-drv-amdgpu -d host-fc37 package fetch prep build` |
| Lint | none in CI |
| Reuse | the root `<pkg>.spec.in` and `debian-pkg/debian/` trees kept in step, the checksum or signature files in `.qubesbuilder`, and `git format-patch` patches in upstream style |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

Shared userland packaging rules live in [the family guide](../families/packaging-userland.md). This guide records `qubes-xorg-x11-drv-amdgpu`-specific facts and exceptions.

## 1. What it is

`qubes-xorg-x11-drv-amdgpu` packages the upstream X.Org `xf86-video-amdgpu` driver (`22.0.0`) for Qubes OS R4.1 and R4.2 dom0 (Fedora). It was created in 2022 to backport secondary-GPU/CRTC fixes from upstream `master` (`QubesOS/qubes-issues#6923`) and has not been updated for R4.3.

## 2. Code style

- **No linter configs or lint CI:** Pure RPM packaging repository (`.spec.in`, 8 upstream C patches, `.qubesbuilder`, legacy Makefiles); `.gitlab-ci.yml` does not include `common.yml`.
- **Patches:** All 8 patches (`0001-*.patch` through `0007-*.patch`, plus `0009-*.patch`; numbering skips `0008`) are verbatim upstream `git format-patch` backports matching X.org C style.
- **Untrusted inputs:** `.qubesbuilder:7-9` verifies the tarball with `sha512: xf86-video-amdgpu-@VERSION@.tar.xz.sha512`.

## 3. Tests and CI

- **GitLab CI (`.gitlab-ci.yml`):** Includes `/r4.1/` (`gitlab-base`, `gitlab-dom0`) and `/r4.2/` (`gitlab-base`, `gitlab-host`). Not wired into R4.3 CI.
- **Build-time tests:** None (`xorg-x11-drv-amdgpu.spec.in` has no `%check` section).
- **Local build command (from `qubes-builderv2`, R4.2 config):**
  ```sh
  ./qb -c xorg-x11-drv-amdgpu -d host-fc37 package fetch prep build
  ```

## 4. Packaging

- **Targets (`.qubesbuilder`):** `host` RPM only (`xorg-x11-drv-amdgpu.spec`). No VM, Debian, or Arch packaging.
- **RPM (`xorg-x11-drv-amdgpu.spec.in`, 70 lines):** Sets `%undefine _hardened_build` (line 9, Xorg cannot load hardened driver modules) and `%global debug_package %{nil}` (line 6); requires `Xorg %(xserver-sdk-abi-requires ansic)` and `videodrv` (lines 34-35); applies `Patch0001`-`Patch0007` and `Patch0009` via `%autosetup -p1 -n %{tarball}-%{version}` (line 51); builds with `%configure --disable-static --enable-glamor`; uses `@VERSION@`, `@REL@%{?dist}`, and `@CHANGELOG@`.
- **Versions and changelogs:** Maintainer-only `version 22.0.0-2` commit (`f986a07`) bumped `rel`. PRs must not bump `rel`.

## 5. Commits

- **Since 2024-12-14 (`--no-merges`):** 0 commits (last commit 2022-11-15).
- **All-time (`--no-merges`):** 4 commits, 100% Marek Marczykowski-Górecki (`Import xorg-x11-drv-amdgpu-22.0.0-1.src`, `Add qubes-builder integration and CI`, `Backport patches from 'master' branch`, `version 22.0.0-2`). Median subject **36.5 chars**, p90 **38.4 chars**; 0 prefixes; 1/4 body (`QubesOS/qubes-issues#6923`).

## 6. PR descriptions

- **Dataset (the PR export):** 1 merged human PR (marmarek), 0 closed-unmerged, 0 open, 0 excluded.
- **Length and shape:** **10 visible words** (one short sentence plus bare `QubesOS/qubes-issues#6923`).
- **Real example:** [#1](https://github.com/QubesOS/qubes-xorg-x11-drv-amdgpu/pull/1) (10 words): "Include fixes, especially relevant for secondary monitors."

## 7. What reviewers ask for

- Only 1 `PipelineRetry` comment exists on [#1](https://github.com/QubesOS/qubes-xorg-x11-drv-amdgpu/pull/1) (0 substantive review threads). Follow [the family guide](../families/packaging-userland.md).

## 8. Avoid

- Opening R4.3 PRs without checking whether R4.3 dom0 uses stock Fedora `xorg-x11-drv-amdgpu` (this repo is R4.1/R4.2-only).
- Removing `%undefine _hardened_build` or the `xserver-sdk-abi-requires` dependencies, or bumping `rel` in a PR.

## 9. Sources

- Commit read: `f986a077e646` (`main`, 2022-11-15).
- Repository and PRs: https://github.com/QubesOS/qubes-xorg-x11-drv-amdgpu, [#1](https://github.com/QubesOS/qubes-xorg-x11-drv-amdgpu/pull/1)
