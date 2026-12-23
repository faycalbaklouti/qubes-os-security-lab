# Whole-Chunk Bug-Class Sweep: Q44-S-0014

- **Chunk**: `Q44-S-0014` (`r44`, class `S`)
- **File**: `qubes-linux-utils/initramfs-tools/qubes_vm` (lines 1-22; 1 function `<script-main>`, lines 3-22)
- **Comparison vs `r43`**: Byte-for-byte identical (`diff -u` exit 0; `r43-delta.tsv`: `+0/-0`, `identical to r44`)
- **Execution context**: Installed by Debian package `qubes-kernel-vm-support` (`debian/qubes-kernel-vm-support.install:4`, `initramfs-tools/Makefile:6-7`) to `/usr/share/initramfs-tools/hooks/qubes_vm`. Invoked by Debian `mkinitramfs` (`run_scripts_optional /usr/share/initramfs-tools/hooks`, triggered via `update-initramfs -u` in `debian/qubes-kernel-vm-support.postinst:26` or kernel triggers) as root inside a Debian domU (TemplateVM or StandaloneVM using in-VM kernel). Not installed in Fedora/RPM packages (`rpm_spec/qubes-kernel-vm-support.spec.in` uses `make install-fedora-kernel-support`, which only installs `dracut`, `kernel-modules`, and `grub`) and never invoked by dom0 `qubes-prepare-vm-kernel` (which invokes `dracut`).

## Sweep by Bug Class

### a. C memory and integer safety
- **Checked**: `qubes_vm:1-22`.
- **Result**: Clean (not applicable). The chunk is a 22-line POSIX `/bin/sh` script with no C code, pointer arithmetic, buffers, or integer length calculations.

### b. Shared memory and double-fetch
- **Checked**: `qubes_vm:3` (`/sys/hypervisor/uuid`), `qubes_vm:16-22` (sourcing `/usr/share/initramfs-tools/hook-functions` and calling `copy_exec`/`force_load`).
- **Result**: Clean. No Xen grant rings, vchan buffers, X11 SHM, QubesDB, or XenStore reads occur. `/sys/hypervisor/uuid` is a read-only kernel sysfs file (`0444`) populated by Xen (`00000000-0000-0000-0000-000000000000` in dom0, domain UUID in domU) and read once at `qubes_vm:3`.

### c. Path, filename, and filesystem safety
- **Checked**: `qubes_vm:3` (`/sys/hypervisor/uuid`), `qubes_vm:16` (`/usr/share/initramfs-tools/hook-functions`), `qubes_vm:18` (`/sbin/sfdisk`), `qubes_vm:19` (`/sbin/mkswap`), `qubes_vm:20` (`/usr/sbin/gptfix`).
- **Result**: Clean. Every path is a hardcoded, absolute, root-owned system path. No guest-, peer-, or user-supplied paths, filenames, symlinks, or temp files are constructed by this script (`copy_exec` copies system binaries and their shared libraries into `mkinitramfs`'s private `DESTDIR`, canonicalizing `/sbin/*` to `/usr/sbin/*` on usr-merged Debian systems).

### d. Protocol framing and escaping
- **Checked**: `qubes_vm:3-6` (`echo "Not intended for dom0"`) and `qubes_vm:8-14` (`initramfs-tools` `prereqs` protocol).
- **Result**: Clean (no security defect).
- **Non-security hygiene note**: In `initramfs-tools`, `get_prereq_pairs()` invokes hooks with `$1=prereqs` and parses stdout tokens as prerequisite hook names passed to `tsort`. Because `qubes_vm:3-6` runs before `case "$1" in prereqs)` (`qubes_vm:9-14`) and echoes `"Not intended for dom0"` to stdout rather than stderr, running this hook on a hypothetical Debian dom0 would emit `Not`, `intended`, `for`, `dom0` into `tsort` (harmless because `call_scripts` skips entries that do not exist as files under `${initdir}`, and Qubes dom0 is Fedora/dracut and never installs this package).

### e. Command and option injection (Shell/C/Python)
- **Checked**: `qubes_vm:1-22`.
- **Result**: Clean.
  - `qubes_vm:3`: `grep -q '^[0-]*$' /sys/hypervisor/uuid` uses a single-quoted fixed regex and fixed path.
  - `qubes_vm:8-14`: `PREREQS="dmsetup"`, `case "$1" in`, `echo "$PREREQS"` all double-quote variable expansions; `$1` is supplied only by `mkinitramfs` (`prereqs` or empty).
  - `qubes_vm:16`: `. /usr/share/initramfs-tools/hook-functions` sources a fixed root-owned library.
  - `qubes_vm:18-22`: `copy_exec` and `force_load` take only hardcoded literal arguments (`/sbin/sfdisk`, `/sbin/mkswap`, `/usr/sbin/gptfix`, `xen-blkfront`, `dm-snapshot`).
  - No `eval`, backticks/`$()`, glob expansion, unquoted variables, or untrusted environment variables (`QREXEC_*`, `LD_*`, attacker-controlled `PATH`) reach this script across any Qubes trust boundary.

### f. Policy, authorization, and state machine
- **Checked**: `qubes_vm:3-6` (dom0 exclusion check), `qubes_vm:8-14` (`PREREQS="dmsetup"`), interaction with `debian/qubes-kernel-vm-support.install`, `debian/qubes-kernel-vm-support.postinst`, `initramfs-tools/local-top/{qubes_cow_setup.sh,scrub_pages.sh}`, and `grub/grub.qubes-kernel-vm-support`.
- **Result**: Clean. No qrexec policy, `qubesd` admin API, GuiVM, DispVM, or cross-qube authorization logic is present. Confirmed that `mkinitramfs` copies `/usr/share/initramfs-tools/scripts/local-top/scrub_pages` and `qubes_cow_setup` unconditionally independently of `qubes_vm`, and that `qubes_vm` runs normally inside Debian domUs (non-zero UUID) and non-Xen chroot template builds (`grep` exits 2 on missing `/sys/hypervisor/uuid`). Note as an intra-VM consistency detail that dracut modules (`dracut/full-dmroot/module-setup.sh:4`, `dracut/xen-balloon-scrub-pages/module-setup.sh:4`) guard on `/usr/share/qubes/marker-vm`, whereas `qubes_vm:3` guards on `/sys/hypervisor/uuid`.

### g. Network and firewall
- **Checked**: `qubes_vm:1-22`.
- **Result**: Clean (not applicable). No network interfaces, nftables/iptables rules, routing, DNS, or proxy logic exist in this script.

### h. Error paths and resource exhaustion
- **Checked**: `qubes_vm:1-22`.
- **Result**: Clean (no cross-boundary security or DoS defect).
- **Non-security hygiene notes**:
  - `qubes_vm:3`: `grep -q '^[0-]*$' /sys/hypervisor/uuid` omits `2>/dev/null` (producing a harmless stderr message if `/sys/hypervisor/uuid` is absent, e.g., in a non-Xen container/chroot build) and uses `*` rather than `+` (matching an empty line if the sysfs file were ever empty, though Xen always outputs a 36-character UUID).
  - `qubes_vm:18-22`: `set -e` is not set and return codes of `copy_exec` (`qubes_vm:18-20`) and `force_load` (`qubes_vm:21-22`) are not individually checked, so only the exit status of the final command (`force_load dm-snapshot`) propagates to `mkinitramfs`'s `call_scripts`. If `/sbin/sfdisk`, `/sbin/mkswap`, or `/usr/sbin/gptfix` were missing in a broken VM, `mkinitramfs` would not abort and the VM's own initramfs would lack that tool at boot. This is strictly an intra-VM build-time reliability detail with no untrusted trigger or cross-boundary impact.

### i. Historical QSB and duplicate check
- **Checked**: `/srv/lanes/qubeswave/history.tsv`, `/srv/lanes/qubeswave/ref/tracker/`, `/srv/lanes/qubeswave/scope.tsv`, `/srv/lanes/qubeswave/r43-delta.tsv`, and `qubesidx.py` (`callers`, `callees`, `similar`, `query`).
- **Result**: Clean.
  - `history.tsv` has no QSB, advisory, audit, or open/merged submission referencing `initramfs-tools/qubes_vm`. Past `qubes-linux-utils` QSBs (`QSB-014`, `QSB-118`) concern `qrexec-lib` filecopy (`pack.c`/`unpack.c`); prior initramfs/dracut findings (`ADV:32`, `ADV:66`, `QubesOS/qubes-core-admin-linux#251`, `QubesOS/qubes-core-admin-linux#255`) concern dom0 dracut modules (`qubes-pciback.sh`, LVM devices file), unrelated to this Debian VM hook.
  - `qubesidx.py callers` and `callees` returned 0 intra-repo edges (external caller `mkinitramfs` and external callees in `hook-functions`).
  - `qubesidx.py similar` and `query` confirmed related VM initramfs scripts (`dracut/full-dmroot/module-setup.sh`, `dracut/full-dmroot/qubes_cow_setup.sh`, `dracut/simple/init.sh`, `dracut/xen-balloon-scrub-pages/scrub_pages.sh`, `kernel-modules/qubes-prepare-vm-kernel`) do not introduce any cross-boundary path into `initramfs-tools/qubes_vm`.
