# Bug-Class Sweep Checklist — Chunk Q44-S-0011

Chunk: `Q44-S-0011` (`r44`, class `S`, 34 lines, 3 functions)
Files:
- `qubes-linux-utils/dracut/full-modules/module-setup.sh:1-9` (`check`, `install`)
- `qubes-linux-utils/dracut/full-modules/mount_modules.sh:1-25` (`<script-main>`)

Both files are byte-for-byte identical in `r44` and `r43` (`r43-delta.tsv:109-110`). The module is installed as `/usr/lib/dracut/modules.d/90qubes-vm-modules/` by `qubes-kernel-vm-support` (`dracut/full-modules/Makefile:2-4`, `rpm_spec/qubes-kernel-vm-support.spec.in:67`, `debian/qubes-kernel-vm-support.install:6`), disabled by default (`module-setup.sh:4` returns `255`), and unreferenced by `qubes-prepare-vm-kernel`, `dracut/full-dmroot`, `dracut/simple`, `dracut/xen-balloon-scrub-pages`, or `qubes-core-agent-linux/boot/dracut-qubes.conf`.

## a. C memory & integer safety
- **Checked:** Entire chunk (`module-setup.sh:1-9`, `mount_modules.sh:1-25`).
- **Result:** Clean / not applicable. Both files are POSIX/Bash shell scripts containing no C code, pointer arithmetic, or integer allocations.

## b. Shared memory & double-fetch
- **Checked:** `module-setup.sh:1-9` and `mount_modules.sh:1-25`.
- **Result:** Clean. No vchan rings, Xen grant mappings, X11 SHM, QubesDB reads, or XenStore reads appear anywhere in the chunk. The only device-existence loop (`mount_modules.sh:10`: `while ! [ -e /dev/xvdd ]; do sleep 0.1; done`) waits on a VM-local block device node in early initramfs before `mount -n -t ext3 /dev/xvdd /tmp/modules` (`mount_modules.sh:14`).

## c. Path, filename & filesystem safety
- **Checked:**
  - `module-setup.sh:8`: `inst_hook pre-pivot 50 $moddir/mount_modules.sh` — `$moddir` is set by `dracut` to root-owned `/usr/lib/dracut/modules.d/90qubes-vm-modules`.
  - `mount_modules.sh:7-8,13-22`: `kver="$(uname -r)"` (backtick form on line 7), `"$NEWROOT/lib/modules/$kver/kernel"`, `/tmp/modules`, `"/tmp/modules/$kver"`, `"$NEWROOT/lib/modules/$kver"`.
- **Result:** Clean across Qubes trust boundaries.
  - `/tmp/modules` (`mount_modules.sh:13-14,20-22`) is created and unmounted in the guest's early-boot initramfs tmpfs while only PID 1 is running, so no unprivileged local user can race `/tmp/modules` with symlinks.
  - `$NEWROOT` is the guest VM's own root filesystem (`/dev/mapper/dmroot`). In an AppVM, `root` is a read-only template snapshot backed by a freshly created `volatile` volume, so an AppVM cannot persist symlinks across reboot; in a TemplateVM or StandaloneVM, VM root already controls `$NEWROOT` and `/sbin/init`, so any manipulation of `$NEWROOT/lib/modules` is strictly intra-VM.
  - `/dev/xvdd` is exported read-only by dom0 from `/var/lib/qubes/vm-kernels/<ver>/modules.img` when `vm.kernel` is set (`qubes-core-admin/qubes/storage/kernels.py:66,130-136,152-159`, `templates/libvirt/xen.xml:143-154`). CDROM attachment only prefers `xvdd` when `not vm.kernel` (`templates/libvirt/devices/block.xml:6-8`, `qubes/ext/block.py:48-50,494-497`), in which case an in-VM kernel rootfs already provides `$NEWROOT/lib/modules/$kver/kernel` and skips lines 8-23; furthermore, `90qubes-vm-modules` is not included in any default initramfs.
  - `mount -n -t ext3 /dev/xvdd /tmp/modules` (`mount_modules.sh:14`) omits `-o ro`, but Xen blkback enforces `<readonly />` on `xvdd` (`xen.xml:152-154`), preventing any write back to dom0's `modules.img`.

## d. Protocol framing & escaping
- **Checked:** `module-setup.sh:1-9`, `mount_modules.sh:1-25`.
- **Result:** Clean. No network, qrexec, QubesDB, X11, XML, desktop-file, or text-protocol parsing or escaping is performed.

## e. Command & option injection (Shell/C/Python)
- **Checked:** Every command invocation and variable expansion:
  - `module-setup.sh:8`: `inst_hook pre-pivot 50 $moddir/mount_modules.sh` — `$moddir` is unquoted (flagged by ShellCheck SC2086/SC2154 in tracker history), but comes exclusively from dracut's internal root-owned module directory (`/usr/lib/dracut/modules.d/90qubes-vm-modules`), with no whitespace, glob characters, or untrusted input.
  - `mount_modules.sh:7`: `` kver="`uname -r`" `` — reads the booting kernel's own `utsname.release` string (from dom0's trusted `vmlinuz` under default dom0-provided kernels, or the VM's own kernel under in-VM kernels).
  - `mount_modules.sh:8,15-20`: all expansions of `$NEWROOT` and `$kver` are double-quoted (`"$NEWROOT/lib/modules/$kver/kernel"`, `"$NEWROOT"`, `"$NEWROOT/lib/modules/$kver"`, `"/tmp/modules/$kver"`). No `eval`, `sh -c`, or untrusted environment variables are used.
  - `mount_modules.sh:25`: `killall udevd systemd-udevd` — constant literal arguments only.
- **Result:** Clean. No attacker-controlled shell expansion, word splitting, globbing, or option injection crosses a Qubes trust boundary.

## f. Policy, authorization & state machine
- **Checked:** `module-setup.sh:3-5` (`check`), `module-setup.sh:7-9` (`install`), `mount_modules.sh:7-25`, plus dracut invocation sites (`qubes-prepare-vm-kernel:68-75`, `rpm_spec/qubes-kernel-vm-support.spec.in:92-104`, `qubes-core-agent-linux/boot/dracut-qubes.conf`).
- **Result:** Clean. `check()` returns `255` so dracut never activates `90qubes-vm-modules` in dom0's initramfs or in default VM initramfs builds (dom0-provided VM initramfs uses `90qubes-vm-simple` via `qubes-prepare-vm-kernel:70`). No qrexec policy, `qubesd` authorization, GuiVM, or DispVM state machine is involved.

## g. Network & firewall
- **Checked:** `module-setup.sh:1-9`, `mount_modules.sh:1-25`.
- **Result:** Clean / not applicable. Early initramfs hook runs with no network stack (`30-qubes.conf` omits network modules) and touches no interfaces, routing, DNS, or firewall rules.

## h. Error paths & resource exhaustion
- **Checked:**
  - `mount_modules.sh:10`: `while ! [ -e /dev/xvdd ]; do sleep 0.1; done` has no timeout, so a VM manually built with `90qubes-vm-modules` that lacks both `/lib/modules/$kver/kernel` and `/dev/xvdd` will hang during its own boot.
  - `mount_modules.sh:13-22`: does not check exit status of `mkdir`, `mount`, `umount`, or `rmdir`, and line 18 unconditionally remounts `$NEWROOT` read-only after creating `$NEWROOT/lib/modules/$kver` even if `$NEWROOT` had been mounted `rw`.
  - `mount_modules.sh:25`: unconditionally executes `killall udevd systemd-udevd` even when line 8 skipped mounting, and `module-setup.sh:7-9` does not call `inst_multiple killall` or `instmods ext3`.
- **Result:** Clean for cross-boundary security. Every error path or hang affects only the single booting guest VM itself and cannot be triggered across a trust boundary under Qubes OS defaults.

## i. Historical QSB & duplicate check
- **Checked:**
  - `/srv/lanes/qubeswave/history.tsv` (searched `qubes-linux-utils`, `dracut`, `full-modules`, `mount_modules`, `modules.img`, `xvdd`, `initramfs`). Historical entries for `qubes-linux-utils` cover `qrexec-lib` (`QSB-014`, `QSB-118`, `ADV:50`), `qubesimgconverter` (`ADV:33`), `gptfix`/`meminfo-writer` (`s6-ipc-unpacker-usb-auth-coverage.md`), and dom0 dracut `90qubes-pciback`/LVM (`ADV:32`, `ADV:66`, `qubes-core-admin-linux#251`, `#255`). None involve `dracut/full-modules`.
  - `/srv/lanes/qubeswave/ref/tracker/`: prior coverage ledgers (`work/EXP-U17/covered-clean.md:122`, `verification/verified-patches/saturation/coverage-ledgers/s6-ipc-unpacker-usb-auth-coverage.md:92`) audited `dracut/full-modules/{module-setup.sh,mount_modules.sh}` and recorded them clean; `LHF-SWEEP-SH-RUST-20261217` recorded only ShellCheck `SC2154` (`moddir` assigned by dracut) on `module-setup.sh:8`.
  - Cross-repo `qubesidx.py` `similar`/`query` hits (`dracut/simple/init.sh`, `dracut/full-dmroot/module-setup.sh`, `dracut/full-dmroot/qubes_cow_setup.sh`, `dracut/xen-balloon-scrub-pages/module-setup.sh`, `kernel-modules/qubes-prepare-vm-kernel`, `qubes-core-admin/qubes/storage/kernels.py`) were checked for caller/variant relationships; no security defect or incomplete QSB fix applies here.
