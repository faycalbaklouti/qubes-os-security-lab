# qubes-vmm-xen-unified

| | |
|---|---|
| Family | `packaging-system` ([family guide](../families/packaging-system.md)) |
| Languages | Shell |
| Test | `./qb -c vmm-xen-unified -d host-fc41 package fetch prep build`; needs a `pesign`-tagged runner |
| Lint | none in CI |
| Reuse | `25_unified_xen_linux` in POSIX sh, sourcing `grub-mkconfig_lib` |
| Fixtures | none: no unit tests; verify by building every target in `.qubesbuilder` and checking the installed package on Qubes OS |

## 1. What it is

Builds a Secure Boot-signed Unified Kernel Image (`qubes-vmm-xen-unified`, `/boot/uki-xen-signed-*.efi`) combining Qubes' `xen.efi`, dom0 Linux kernel, and a `--no-hostonly` dracut initramfs, along with the GRUB2 menu generator `/etc/grub.d/25_unified_xen_linux`. It is an R4.3-only host RPM repository requiring a `pesign` signing socket during `%build`.

## 2. Code style

- **GRUB generator (`25_unified_xen_linux`):** POSIX `#!/usr/bin/sh` (`line 1`) with `set -e` and tab indentation matching upstream GRUB `grub-mkconfig` scripts (`lines 31-91`). Sources `$pkgdatadir/grub-mkconfig_lib` (`line 24`) and reuses its helpers (`grub_quote`, `grub_add_tab`, `grub_get_device_id`, `grub_file_is_not_garbage`, `version_find_latest`, `make_system_path_relative_to_its_root`).
- **Debug image helper (`generate-boot-img.sh`):** Bash (`#!/bin/bash`), `set -eux -o pipefail` (`line 8`), 4-space indentation, `trap "cleanup ${WORKDIR}" 0 1 2 3 6 15` (`line 32`), and fixed GPT UUIDs (`lines 42-47`) for reproducible test images.
- **Spec (`vmm-xen-unified.spec.in`):** Generates a `--no-hostonly` initramfs (`line 47`), invokes `/usr/lib/qubes/uki-generate` (`lines 55-60`), signs over `/var/run/qubes-pesign` via `socat -t 30` (`lines 63-65`), and fails the build if the signed output is empty (`test -s ... || exit 1`, `line 67`). Installs the signed EFI binary `0700` (`line 70`) and refreshes `grub.cfg` in `%posttrans` (`lines 81-84`).

## 3. Tests and CI

No repository-local unit test suite or linter runs in CI (`.gitlab-ci.yml` omits `common.yml`). CI includes `r4.3/gitlab-{base,host-build,host-install,host-openqa}.yml` (deliberately omitting `gitlab-host-repro.yml`, commit `08b2f3f`) with `ref: $CI_BRANCH_REF` and `default: tags: [pesign]` (`.gitlab-ci.yml:1-17`). In `qubes-continuous-integration/scripts/gitlab-buildv2:39-45`, runners tagged `pesign` enable signed package building via a `builder-dvm` Qubes executor.
- `%check` prints `sha256sum` of the signed EFI artifact (`vmm-xen-unified.spec.in:73-75`).
- Local QEMU/OVMF boot testing (`README.md:3-27`):
  ```sh
  sudo ./generate-boot-img.sh /path/to/built/rpm /path/to/output/dir
  ```
- Local build via `qubes-builderv2` (requires `pesign` signing setup per `README.md:29-90`):
  ```sh
  ./qb -c vmm-xen-unified -d host-fc41 package fetch prep build
  ```

## 4. Packaging

- `.qubesbuilder:1-4` builds `vmm-xen-unified.spec` for `host/rpm` (`Release: 1%{?dist}` hardcoded, `spec.in:23`; `%changelog` uses `@CHANGELOG@`, `spec.in:87`).
- `version` encodes both pinned Xen and Linux EVRs (`4.19.4r9+6.18.31r1`), split in `vmm-xen-unified.spec.in:16-17` into `XEN_VERSION` and `LINUX_VERSION` (`r` -> `-`). `BuildRequires` accepts either `kernel` or `kernel-latest` (`spec.in:35`, commit `1f0659c`).
- **Version bumps:** Maintainers (`marmarek`, `fepitre`) update `version` whenever pinning a new Xen + Linux pair (`Update to Xen X and Linux Y`).

## 5. Commits

From `git log --since=2024-12-14 --no-merges` (12 human commits, all by `Marek Marczykowski-Górecki`; 0 excluded):
- **Subject length:** median 30.5 chars (29 non-bump), p90 51, max 63 (1 over 60), 0 trailing periods.
- **Prefixes:** 2/12 (16.7%) prefixed (`ci:`), lowercase after colon. Unprefixed subjects use imperative sentence case (`Fail the build if signing fails`, `Package the signed file`).
- **Bodies & trailers:** 8/12 (66.7%) have a body (median 3.5 lines); 3 bare `QubesOS/qubes-issues#N`. Median 1 file changed; 0 fixups, 0 reverts.

## 6. PR descriptions

From all 2 PRs (1 merged human by `marmarek`; 1 excluded open AI-assisted PR [#2](https://github.com/QubesOS/qubes-vmm-xen-unified/pull/2)):
- **Length:** 6 visible words, 0 headings, 0 folds.
- **Real merged example:**
  - [#1](https://github.com/QubesOS/qubes-vmm-xen-unified/pull/1) (`marmarek`, 6w): "See individual commit messages for details."

## 7. What reviewers ask for

No review comments in the dataset yet; verify UKI generation, `pesign` signing (`test -s` non-empty check), and OVMF boot via `generate-boot-img.sh` (`README.md:5-27`).

## 8. Avoid

- Re-enabling `gitlab-host-repro.yml` in `.gitlab-ci.yml` (intentionally disabled because PE signatures differ across builds, `08b2f3f`).
- Breaking `--no-hostonly` initramfs generation or `kernel`/`kernel-latest` boolean `BuildRequires` (`vmm-xen-unified.spec.in:35,47`).
- Using bashisms in `25_unified_xen_linux` (it runs under `/usr/bin/sh`) or omitting `test -s` validation after `socat` signing.

## 9. Sources

- Commit read: `72758f9ad5e7` (`main`, 2026-06-10)
- PR dataset:  (2 PRs; 1 merged human; 1 open AI-assisted excluded)
- Upstream repo: https://github.com/QubesOS/qubes-vmm-xen-unified
- Shared CI templates: https://github.com/QubesOS/qubes-continuous-integration (`r4.3/gitlab-{base,host-build,host-install,host-openqa}.yml`, `scripts/gitlab-buildv2:39-45`)
