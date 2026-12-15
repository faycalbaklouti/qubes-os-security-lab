# qubes-vmm-xen-stubdom-linux

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | C |
| Test | `./qb -c vmm-xen-stubdom-linux -d host-fc41 package fetch prep build`; `make get-sources && make -f Makefile.stubdom` |
| Lint | none in CI |
| Reuse | the versions kept in step across `.qubesbuilder`, `Makefile.vars` and the spec; `err(1, ...)` in the C helpers |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Builds the Linux-based Xen HVM device-model stubdomain (`xen-hvm-stubdom-linux` and `xen-hvm-stubdom-linux-full`), bundling a hardened minimal Linux kernel, QEMU (`qemu-system-i386`), BusyBox initramfs, `vchan-socket-proxy`, `add-fd`, and (for `-full`) PulseAudio, `libusb`, `qrexec`, and `usbproxy`. It runs untrusted guest device emulation isolated from dom0, so every guest-facing boundary and stubdom init script is security-critical.

## 2. Code style

- **C helpers (`helpers/add-fd.c`, `helpers/vchan-socket-proxy.c`):** 4-space indentation, K&R braces (`helpers/add-fd.c:21`, `helpers/vchan-socket-proxy.c:103`), explicit error reporting via `err(1, ...)` (`add-fd.c:37`) or `perror`/`fprintf(stderr, ...)` (`vchan-socket-proxy.c:170`). Validate path lengths against `sizeof(addr.sun_path)` (`vchan-socket-proxy.c:162`) and check every syscall return value (review feedback on [#44](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/44)).
- **Shell scripts (`rootfs/init`, `rootfs/gen`, `rootfs/qubes.SetAudioVM`, `helpers/qusb.sh`, `scripts/quilt-wrapper`):** `rootfs/init` and `qubes.SetAudioVM` run under BusyBox `/bin/sh` with `set -e` (`rootfs/init:3`, `rootfs/qubes.SetAudioVM:3`), 4-space indentation, and only BusyBox applets explicitly linked in `rootfs/gen:28-59`. `rootfs/gen` and `scripts/quilt-wrapper` use `#!/bin/bash`.
- **Untrusted inputs & sandboxing:** `rootfs/init:186-194` splits `dm_args` on `\n` with `IFS=$'\n'; set -f` and runs QEMU with `-sandbox on,obsolete=deny,elevateprivileges=deny,spawn=deny,resourcecontrol=deny` (`rootfs/init:189`). It clears `/proc/kmsg` to avoid leaking KASLR layout (`rootfs/init:153-160`).
- **Quilt patches (`{qemu,linux,busybox,pulseaudio}/patches/`):** Maintained as `git format-patch` files listed in each component's `patches/series` and applied via `scripts/quilt-wrapper` (`Makefile.stubdom:21,59-64`). Kernel configs are layered numerically in `linux/config/05-base`..`50-full` (`05-base`..`40-mem` for standard, `50-full` added for `-full`, `Makefile.stubdom:37,48`).
- **Reproducibility:** `rootfs/gen:143-149` zeroes timestamps (`touch -ch -d @0`), sorts entries with `LC_ALL=C sort -z`, forces `cpio -R 0:0`, and pipes to `gzip -n -9`.

## 3. Tests and CI

No unit test suite or linter runs in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `devel/gitlab-base.yml`, `devel/gitlab-host.yml` (build, install, `allow_failure: true` repro), and `devel/gitlab-host-openqa.yml`.
- Local package build via `qubes-builderv2`:
  ```sh
  ./qb -c vmm-xen-stubdom-linux -d host-fc41 package fetch prep build
  ```
- Direct standalone build (`README.md:9,39`):
  ```sh
  make get-sources && make -f Makefile.stubdom
  ```
- Maintainers run targeted openQA suites covering standard, `-full`, UEFI, audio, GPU passthrough, and Windows HVMs (`openQArun TEST=system_tests_basic_vm_qrexec_gui,system_tests_gpu_passthrough,system_tests_qwt_win11,...`, [#77](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/77)).

## 4. Packaging

- `.qubesbuilder` sets `create-archive: true` (`.qubesbuilder:9`) and builds `rpm_spec/xen-hvm-stubdom-linux.spec` for `host/rpm`, verifying QEMU and Linux via GPG (`keys/`) and BusyBox/PulseAudio/libusb via `.sha512` (`checksums/`). Git submodules (`qemu/gui-agent`, `pulseaudio/gui-agent`, `qrexec`, `usbproxy`) supply Qubes components.
- Upstream versions must stay synchronized in three places: `.qubesbuilder:11-29`, `Makefile.vars:1-5`, and `rpm_spec/xen-hvm-stubdom-linux.spec.in:1-5`.
- `version` (`4.4.0`) expands `@VERSION@`; `Release: 1%{?dist}` is hardcoded (`rpm_spec/xen-hvm-stubdom-linux.spec.in:8-9`); `%changelog` uses `@CHANGELOG@` (`spec.in:126`). Maintainers (`marmarek`, 10/10 recent bumps) bump `version` in `version X.Y.Z` commits.

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (17 commits, all by `Marek Marczykowski-Górecki`; 0 excluded):
- **Subject length:** median 20 chars (25 non-bump), p90 36 (50 non-bump), max 51, 0 over 60, 0 trailing periods.
- **Prefixes:** 1/17 (5.9%) prefixed (`ci:`); over the last 200 commits, 29.5% carry prefixes (`qemu:`, `rootfs:`, `helpers:`, `linux:`, `ci:`). Unprefixed subjects use sentence case (11/16; 5 are `version X.Y.Z`).
- **Bodies & trailers:** 10/17 (58.8%) have a body (median 2 lines). Trailers use `Fixes QubesOS/qubes-issues#N` (2). Median 1 file changed (p90 5); 0 fixups, 0 reverts.

## 6. PR descriptions

From all 77 PRs (66 merged human, 9 closed-unmerged, 2 open; 0 excluded):
- **Length:** Median 10 visible words, p75 27, p90 54, max 91; 14/66 (21.2%) empty. 0 headings, 0 folds, 5 bullet lists; 25/66 include an issue reference (12 with `Fixes`).
- **Real merged examples:**
  - [#72](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/72) (`marmarek`, 21w): "Consider also 'Display controller' an IGD, not only 'VGA compatible controller'."
  - [#71](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/71) (`marmarek`, 52w): explains why slow PulseAudio startup broke QEMU launch and waiting on `pactl`.
  - [#63](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/63) (`HW42`, 16w): "This passes PCI PM control to the underlying device instead of emulating the config space."
- **Closed-unmerged patterns:** Breaking `rootfs/init` by stripping used BusyBox applets ([#57](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/57)), superseded/duplicate commits ([#68](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/68), [#69](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/69)), or build-trigger/WIP PRs.

## 7. What reviewers ask for

- **Check return values and explicit error handling in C patches:** "better make `parse_iomem_entry` return success/failure explicitly and use that." ([#44](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/44))
- **Fix bugs in the owning repo/submodule:** "Please apply this to `qubes-gui-agent-linux` directly" ([#30](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/30))
- **Keep initramfs memory small without breaking `rootfs/init`:** "You disabled 'echo' and 'printf', both used in the init script." ([#57](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/57)); monitor RAM/UEFI OOM ([#18](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/18), [#77](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/77))
- **HTTPS URLs, signatures/checksums, and submodule sync:** "Please use https url." and "please update submodule here" ([#30](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/30))
- **Test both standard and `-full` flavors (audio/USB/UEFI):** ([#66](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/66), [#70](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/70))
- **Issue trailers in commits & English comments:** "Please add \"Fixes QubesOS/qubes-issues#9003\" to the commit message." ([#65](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/65)); "please write in English" ([#28](https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux/pull/28)).

## 8. Avoid

- Updating QEMU/Linux/BusyBox versions in only one of `.qubesbuilder`, `Makefile.vars`, or `rpm_spec/xen-hvm-stubdom-linux.spec.in`.
- Adding bashisms to `rootfs/init` or disabling BusyBox applets referenced by `rootfs/init` or `rootfs/gen`.
- Carrying downstream quilt patches for bugs that belong in Qubes submodules (`gui-agent`, `qrexec`, `usbproxy`) or upstream `libvirt`/`xen`.
- Leaving `qubes.VMShell` uncommented in `rootfs/gen:115` (development only).
- Breaking reproducible cpio/gzip creation in `rootfs/gen:143-149`.

## 9. Sources

- Commit read: `33cfacfd50a1` (`main`, 2026-11-29)
- PR dataset:  (77 PRs; 66 merged human, 9 closed-unmerged)
- Upstream repo: https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`devel/gitlab-{base,host,host-openqa}.yml`)
