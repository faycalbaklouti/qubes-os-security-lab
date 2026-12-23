# Bug-Class Sweep Checklist: Q44-S-0009

- **Chunk:** `Q44-S-0009` (`r44`, class `S`, 10 lines, 1 function)
- **File:** `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh:1-10`
- **r43 comparison:** Identical to `r43` (`diff -u` empty; `r43-delta.tsv`: `0` added / `0` removed).
- **Execution context:** Packaged in Arch Linux VM package `qubes-vm-kernel-support` (`archlinux/PKGBUILD.in:62`) as `/usr/lib/initcpio/hooks/qubes`, embedded into the guest's `mkinitcpio` initramfs via `add_runscript` (`archlinux/PKGBUILD-initcpio-install.sh:17`), and sourced by `mkinitcpio` `/init` as PID 1 (root) inside the Arch Linux guest VM before rootfs mount, networking, qrexec, or QubesDB start. Never installed or run in dom0.

## Second-Pass Bug-Class Sweep

### a. C memory & integer safety
- **Checked:** `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh:1-10`.
- **Result:** Clean (not applicable). The file is a 10-line BusyBox `ash` script (`#!/usr/bin/ash` at line 1) with no C code, buffers, integer arithmetic, or format strings.

### b. Shared memory & double-fetch
- **Checked:** `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh:1-10`.
- **Result:** Clean. No vchan rings, Xen grant pages, X11 SHM segments, QubesDB keys, or XenStore values are read or mapped.

### c. Path, filename & filesystem safety
- **Checked:** `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh:7-8`, plus installation/packaging context in `archlinux/PKGBUILD.in:61-64` and `archlinux/PKGBUILD-initcpio-install.sh:11-17`.
- **Result:** Clean. Lines 7-8 invoke two hardcoded absolute paths (`/usr/lib/qubes/scrub_pages.sh` and `/usr/lib/qubes/qubes_cow_setup.sh`) stored inside the guest's initramfs tmpfs (packaged with mode `0755` in `PKGBUILD.in:63-64`). No user-controlled paths, relative paths, symlinks, temp files, or globbed paths are accessed. (Out-of-chunk note: `PKGBUILD.in:61-62` installs the hook/install scripts with mode `611` rather than `644`, which is a harmless packaging quirk inside the guest VM because `mkinitcpio` runs as root and non-root users cannot read or execute mode-`611` shell scripts.)

### d. Protocol framing & escaping
- **Checked:** `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh:3-10`.
- **Result:** Clean. No protocol messages, wire frames, escaping/unescaping, XML, desktop files, X11 properties, regexes, or globs are parsed or emitted; line 5 passes a static literal string to `msg`.

### e. Command & option injection (Shell/C/Python)
- **Checked:** `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh:1-10` (also verified with `sh -n`, exit 0).
- **Result:** Clean. Inside `run_earlyhook()` (lines 3-10), there are zero variable expansions (`$...`), zero command substitutions, zero positional parameters (`$1`/`$@`), zero glob metacharacters, zero `eval` calls, and zero dynamic arguments:
  - Line 5: `msg "Starting Qubes copy on write setup script"` (single double-quoted literal string; `msg` is `mkinitcpio`'s built-in helper from `/init_functions`).
  - Line 7: `/usr/lib/qubes/scrub_pages.sh` (fixed absolute path, no arguments).
  - Line 8: `/usr/lib/qubes/qubes_cow_setup.sh` (fixed absolute path, no arguments).
  - Environment tampering before `run_earlyhook` is not a cross-boundary vector: `mkinitcpio` `/init` runs as PID 1 inside the guest VM with kernel command line supplied by dom0 (or the guest's own pvgrub2 config, where root in the guest already controls its own kernel and initramfs).

### f. Policy, authorization & state machine
- **Checked:** `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh:3-10`, `archlinux/PKGBUILD-initcpio-install.sh:3-22`, `archlinux/PKGBUILD-qubes-vm-kernel-support.install:25`, and callees `dracut/xen-balloon-scrub-pages/scrub_pages.sh:17-20` and `dracut/full-dmroot/qubes_cow_setup.sh:44-136`.
- **Result:** Clean. No qrexec policy, `qubesd` admin API, or multi-qube authorization state exists in this hook. Ordering inside `run_earlyhook` executes `scrub_pages.sh` (line 7) before `qubes_cow_setup.sh` (line 8), matching the dracut hook priority (`60` before `90` in `dracut/xen-balloon-scrub-pages/module-setup.sh:16` and `dracut/full-dmroot/module-setup.sh:17`) so Xen balloon page scrubbing is re-enabled early during boot after `xen_scrub_pages=0` initial balloon-down (`grub/grub.qubes-kernel-vm-support:6`).

### g. Network & firewall
- **Checked:** `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh:1-10`.
- **Result:** Clean (not applicable). No network interfaces, sockets, routing, DNS, or nftables/iptables rules are touched; the hook runs in early initramfs before networking starts.

### h. Error paths & resource exhaustion
- **Checked:** `qubes-linux-utils/archlinux/PKGBUILD-initcpio-hook.sh:3-10`.
- **Result:** Clean. `run_earlyhook()` has no loops, allocations, lock acquisitions, or attacker-triggerable resource consumption. Return codes from `/usr/lib/qubes/scrub_pages.sh` (line 7) and `/usr/lib/qubes/qubes_cow_setup.sh` (line 8) are not explicitly checked in `run_earlyhook` (consistent with `mkinitcpio` `run_hookfunctions` convention; if `qubes_cow_setup.sh` fails, `/dev/mapper/dmroot` is absent and boot halts in initramfs, and `scrub_pages.sh` is an idempotent sysfs write guarded by `[ -w ... ]`). No cross-boundary denial of service is possible because no untrusted external peer interacts with this hook.

### i. Historical QSB & duplicate check
- **Checked:** `/srv/lanes/qubeswave/history.tsv` (636 rows) and `/srv/lanes/qubeswave/ref/tracker/` for `qubes-linux-utils`, `initcpio`, `PKGBUILD-initcpio-hook`, `run_earlyhook`, `scrub_pages`, `qubes_cow_setup`, `dmroot`, and `archlinux`.
- **Result:** Clean.
  - Historical QSBs on `qubes-linux-utils` (`QSB-014` in `qrexec-lib/unpack.c`, `QSB-118` in `qrexec-lib/pack.c`) are unrelated to Arch initcpio hooks.
  - Prior Arch-related findings (`ADV:53-HIGH-OPTIN`, `QubesOS/qubes-core-agent-linux#712`, `QubesOS/qubes-builder-archlinux#83`) concern the Arch template pacman master key, unrelated to `PKGBUILD-initcpio-hook.sh`.
  - Prior initramfs security work (`ADV:66-MEDIUM-dom0-initramfs-sd-card-booted-as-dom0-root`, `QubesOS/qubes-core-admin-linux#251/#255`) applies to dom0 dracut initramfs (`qubes-pciback.sh` / LVM devices), whereas this file runs only in Arch guest VMs.
  - `QubesOS/qubes-linux-utils#146` (fixing `qubes-issues#11149`, root device discovery in `qubes_cow_setup.sh`) and `#126` (adding `scrub_pages.sh` to `PKGBUILD-initcpio-hook.sh`) are already present in both `r43` and `r44`.
  - `qubesidx.py` cross-repo similarity (`similar` and `query`) confirmed sibling boot hooks (`dracut/*`, `initramfs-tools/qubes_vm`, `vm-init.d/*`) are tracked in separate chunks (`Q44-S-0010`..`Q44-S-0015`).
