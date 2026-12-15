# qubes-vmm-xen-guest

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | packaging (spec, Debian, Makefile) |
| Test | `./qb -c vmm-xen-guest -d vm-bookworm package fetch prep build` |
| Lint | none in CI |
| Reuse | the spec's conventions: `@VERSION@`, `@REL@` and `@CHANGELOG@`, numbered `PatchNNNN:` bands, `# BEGIN QUBES SPECIFIC PART` markers, `Epoch:`, and the source verification in `.qubesbuilder` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Debian-only guest packaging repository (`xen-utils-guest`) that adapts upstream Debian Xen administrative tools for running inside a Qubes domU driver domain (for example a stub or backend VM). It uses `config-package-dev` to divert `/etc/xen/xl.conf` (`autoballoon=0`) and transform `xen-version`/`xen-utils-wrapper` so `xl` resolves the installed Xen version inside a domU. See the [family guide](../families/packaging-system.md) for shared packaging norms.

## 2. Code style

- **Packaging layout (`debian/` + `Makefile`):** Tiny 18-file repository. `Makefile:5-7` uses tabs and installs `/etc/xen/xl.conf.qubes` with `autoballoon=0`.
- **Debian packaging (`debian/rules`, `debian/control`):** `debian/rules:7` enables `DEB_BUILD_MAINT_OPTIONS = hardening=+all reproducible=+fixfilepath` and `dh $@ --with config-package` (`debian/rules:16`). `debian/rules:13,22-24` derives `XL_VER` dynamically via `pkg-config --modversion xenlight | cut -d . -f 1-2` and writes `xen-utils:Depends= xen-utils-$(XL_VER)` to `substvars`.
- **Transform script (`debian/transform_xen-version`):** POSIX `#!/bin/sh -e` (`debian/transform_xen-version:1`); patches `xen-version`/`xen-utils-wrapper` via `sed` to fall back to `XL_VER` when `/sys/hypervisor/uuid` is non-zero (non-dom0).

## 3. Tests and CI

No repository-local unit tests or linters run in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.2/` and `r4.3/` `gitlab-base.yml` and `gitlab-vm.yml` (Debian/Ubuntu VM deb build + install checks; Fedora/Arch skip because `.qubesbuilder` declares only `vm/deb`).
- Local build via `qubes-builderv2`:
  ```sh
  ./qb -c vmm-xen-guest -d vm-bookworm package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` declares only `vm: deb: build: [debian]`. No RPM or Arch Linux packaging exists.
- `version` (`5.0.4`), `rel` (`1`), and `debian/changelog` (`xen-guest (5.0.4-1)`) track releases. Note that rebuilding against a new Debian Xen minor version (such as Xen 4.19 or 4.20 in trixie) only requires a version/changelog bump because `debian/rules:13` reads `XL_VER` at build time (`17257cf`, `4284b11`).
- **Version bumps:** Maintainers (`marmarek`, 10/10 recent bumps) bump `version`, `rel`, and `debian/changelog` in `version X.Y.Z-R` commits.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (7 human commits, all by `Marek Marczykowski-Górecki`; 0 excluded):
- **Subject length:** median 15 chars (30 excluding 3 version bumps), p90 30, max 37, 0 over 60, 0 trailing periods.
- **Prefixes:** 1/7 (14.3%) prefixed (`ci:`). Non-bump commits use sentence case (`Disable autoballoon in xl.conf`, `Rebuild for Xen 4.20 in trixie`).
- **Bodies & trailers:** 2/7 (28.6%) have a body (median 3.5 lines); 1 `Fixes QubesOS/qubes-issues#N` and 1 bare `QubesOS/qubes-issues#N`. Median 2 files changed; 0 fixups, 0 reverts.

## 6. PR descriptions

From the 1 PR on GitHub (1 merged human by `marmarek`; 0 closed-unmerged, 0 excluded):
- **Length:** 22 visible words, 0 headings, 0 folds.
- **Real merged example:**
  - [#1](https://github.com/QubesOS/qubes-vmm-xen-guest/pull/1) (`marmarek`, 22w): "Automatic detection crashes in domU (see referenced issue). Since it isn't relevant for driver domains, simply disable it."

## 7. What reviewers ask for

No review comments on the single maintainer PR; test Debian guest package installation and `xl` invocation inside a domU driver domain.

## 8. Avoid

- Hardcoding a Xen version in `debian/control` instead of letting `debian/rules:13` derive `XL_VER` via `pkg-config --modversion xenlight`.
- Dropping `config-package-dev` displacement/transform declarations (`debian/xen-utils-guest.{displace,transform}`) or removing `chmod +x` in `override_dh_fixperms` (`debian/rules:18-20`).
- Bumping `version`, `rel`, or `debian/changelog` in a non-release PR.

## 9. Sources

- Commit read: `6e817bba5dd3` (`main`, 2025-07-30)
- Upstream repo: https://github.com/QubesOS/qubes-vmm-xen-guest
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.2/` and `r4.3/` `gitlab-{base,vm}.yml`)
