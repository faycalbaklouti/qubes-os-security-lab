# Security Audit Checklist - Chunk Q44-S-0013

- Chunk: `Q44-S-0013` (tree `r44`, class `S`, 37 lines, 4 functions)
- Files inspected in full:
  - `qubes-linux-utils/dracut/xen-balloon-scrub-pages/module-setup.sh:1-17`
  - `qubes-linux-utils/dracut/xen-balloon-scrub-pages/scrub_pages.sh:1-20`
- Comparison against `r43`: byte-for-byte identical (`diff -ruN` exit 0, matches `r43-delta.tsv`).
- Syntax / static checks run: `bash -n module-setup.sh` (exit 0), `sh -n scrub_pages.sh` (exit 0), `shellcheck` (reported only `SC2154` for dracut-provided `moddir` and `SC2086` for unquoted `$moddir` at `module-setup.sh:16`).

## Bug-Class Sweep

### a. C memory and integer safety
- Checked: `module-setup.sh:1-17`, `scrub_pages.sh:1-20`.
- Result: Clean (not applicable). Both files are shell scripts (`#!/bin/bash` and `#!/bin/sh`) with no C code, pointer arithmetic, buffer allocations, format strings, or integer math.

### b. Shared memory and double-fetch
- Checked: `module-setup.sh:4` (`[ -r /usr/share/qubes/marker-vm ]`), `scrub_pages.sh:17-19` (`[ -w /sys/devices/system/xen_memory/xen_memory0/scrub_pages ]` followed by `echo 1 > ...`).
- Result: Clean. Neither file reads shared guest memory, Xen grant rings, vchan, QubesDB, or XenStore. The `[ -r ]` and `[ -w ]` tests operate on root-owned `/usr/share/qubes/marker-vm` during root-run `dracut` and kernel `sysfs` during early single-user initramfs boot, where no untrusted actor can race or modify either path across a Qubes trust boundary.

### c. Path, filename, and filesystem safety
- Checked:
  - `module-setup.sh:4`: hardcoded path `/usr/share/qubes/marker-vm` (packaged by `qubes-core-agent` in VMs only: `qubes-core-agent-linux/rpm_spec/core-agent.spec.in:1085`, `debian/qubes-core-agent.install:220`).
  - `module-setup.sh:16`: `$moddir/scrub_pages.sh`, where `$moddir` is set internally by root-run `dracut` to `/usr/lib/dracut/modules.d/80xen-scrub-pages` (installed via `dracut/xen-balloon-scrub-pages/Makefile:2-4`, `rpm_spec/qubes-kernel-vm-support.spec.in:69`, `debian/qubes-kernel-vm-support.install:8`).
  - `scrub_pages.sh:17,19`: hardcoded kernel sysfs path `/sys/devices/system/xen_memory/xen_memory0/scrub_pages` (also symlinked by `initramfs-tools/local-top/scrub_pages.sh` and packaged to `/usr/lib/qubes/scrub_pages.sh` for Arch `mkinitcpio`).
- Result: Clean. No dynamic paths, no `..` traversal, no user-writable directories, no temp files, and no symlink-following hazards.

### d. Protocol framing and escaping
- Checked: `scrub_pages.sh:8-15` (`PREREQS=""`, `case "$1" in prereqs) echo "$PREREQS"; exit 0 ;; esac`) and `scrub_pages.sh:19` (`echo 1 > /sys/devices/system/xen_memory/xen_memory0/scrub_pages`).
- Result: Clean. Only constant literals (`""` and `1`) are emitted; no protocol parsing, framing, escaping, XML/X11/regex handling, or external data interpolation occurs.

### e. Command and option injection (Shell/C/Python)
- Checked:
  - `module-setup.sh:3-17`: `check()` (`[ -r /usr/share/qubes/marker-vm ]`), `depends()` (`return 0`), `install()` (`inst_hook pre-trigger 60 $moddir/scrub_pages.sh`).
  - `scrub_pages.sh:8-20`: `PREREQS=""`, `case "$1" in prereqs)`, `echo "$PREREQS"`, `[ -w ... ]`, `echo 1 > ...`.
- Result: Clean. No `eval`, command substitution, dynamic command names, or attacker-controlled environment/argv values. Note: `$moddir/scrub_pages.sh` at `module-setup.sh:16` is unquoted (`shellcheck` SC2086), matching sibling dracut modules (`dracut/full-dmroot/module-setup.sh:17`, `dracut/full-modules/module-setup.sh:8`); this is minor shell hygiene only because `$moddir` is fixed to `/usr/lib/dracut/modules.d/80xen-scrub-pages` by root-run `dracut` and is never influenced by an untrusted qube or cross-boundary input.

### f. Policy, authorization, and state machine
- Checked:
  - Dom0 vs VM gating: `module-setup.sh:4-8` returns `0` only if `/usr/share/qubes/marker-vm` is readable and `255` otherwise, keeping `80xen-scrub-pages` out of dom0 initramfs images by default. Dom0 `qubes-prepare-vm-kernel:68-74` builds dom0-provided VM initramfs with `--modules "kernel-modules qubes-vm-simple busybox"` (using `dracut/simple/init.sh:9-12` instead).
  - Re-enablement ordering with `xen_scrub_pages=0`: `grub/grub.qubes-kernel-vm-support:4-7` only adds `xen_scrub_pages=0` when `/usr/share/qubes/marker-vm` is readable and `/var/lib/qubes/initramfs-updated >= 1` (set by `qubes-kernel-vm-support.spec.in:102`, `debian/qubes-kernel-vm-support.postinst:29`, or `archlinux/PKGBUILD-initcpio-install.sh:21` after rebuilding initramfs). During early VM boot, `scrub_pages.sh` runs in dracut `pre-trigger` (priority 60, before `90qubes-vm` `qubes_cow_setup.sh` at priority 90), Debian `initramfs-tools` `local-top`, or Arch `mkinitcpio` `run_earlyhook`, after `/sys` is mounted and `xen-balloon` (`subsys_initcall`) has registered `xen_memory0`.
  - Cross-boundary threat model: Even if an untrusted guest disables its own `scrub_pages`, a guest root already controls its own sysfs; this affects only that guest's own pages, and Xen scrubs freed pages before reallocating them to other domains.
- Result: Clean. No policy, authorization, or cross-boundary state-machine defect.

### g. Network and firewall
- Checked: `module-setup.sh:1-17`, `scrub_pages.sh:1-20`.
- Result: Clean (not applicable). No sockets, interfaces, routing, DNS, proxy, or firewall rules exist in this chunk.

### h. Error paths and resource exhaustion
- Checked:
  - `module-setup.sh:4-8`: cleanly returns `255` when `/usr/share/qubes/marker-vm` is absent/unreadable.
  - `scrub_pages.sh:9-15`: exits `0` immediately on `prereqs` during Debian `initramfs-tools` generation; during dracut `source_hook pre-trigger`, `$1` is empty so `exit 0` is not triggered and parent initramfs execution continues normally.
  - `scrub_pages.sh:17-20`: skips the sysfs write cleanly if `/sys/devices/system/xen_memory/xen_memory0/scrub_pages` is absent or not writable (e.g., non-Xen boot).
- Result: Clean. No loops, allocations, locks, file descriptors, or untrusted-input-triggered DoS paths.

### i. Historical QSB and duplicate check
- Checked:
  - `/srv/lanes/qubeswave/history.tsv`: searched for `qubes-linux-utils`, `xen-balloon`, `scrub_pages`, `xen-scrub-pages`, `dracut`, `balloon`, `marker-vm`. Zero historical QSBs, advisories, audits, or open/merged PRs affect `dracut/xen-balloon-scrub-pages/`.
  - `/srv/lanes/qubeswave/ref/tracker/`: `rg` for `scrub_pages|xen-balloon-scrub-pages` returned only VM boot command-line logs (`xen_scrub_pages=0`) from unrelated test proofs, no prior findings on these scripts.
  - Cross-repo index (`qubesidx.py query`, `similar`, `callers`, `callees`): verified sibling modules (`dracut/simple/init.sh`, `dracut/full-dmroot/module-setup.sh`, `dracut/full-modules/module-setup.sh`, `initramfs-tools/qubes_vm`, `archlinux/PKGBUILD-initcpio-hook.sh`) follow the same local initramfs pattern with no cross-boundary vulnerability in this chunk.
- Result: Clean. No duplicate issues or incomplete historical QSB fixes in this chunk.
