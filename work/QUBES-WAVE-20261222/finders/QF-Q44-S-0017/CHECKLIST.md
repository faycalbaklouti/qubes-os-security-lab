# Bug-Class Sweep Checklist: Q44-S-0017

Scope:
- `qubes-core-admin/linux/aux-tools/fix-dir-perms.sh:1-18` (`<script-main>`, 17 lines)
- `qubes-core-admin/linux/aux-tools/startup-misc.sh:1-88` (`<script-main>`, 84 lines; `bind_to_pciback`, lines 22-30)
- Tree: `r44` (verified byte-for-byte identical to `r43` via `diff -u` and `/srv/lanes/qubeswave/r43-delta.tsv`).

## a. C memory & integer safety
- **Checked**: Both files are POSIX `/bin/sh` scripts; no C code, buffers, pointers, or format strings exist in this chunk.
- **Checked**: Shell arithmetic expansion at `startup-misc.sh:7` (`$((DOM0_MAXMEM * 1024))`) multiplies dom0's own memory in MiB from `/usr/sbin/xl list 0` by `1024` to KiB for `/local/domain/0/memory/static-max`. Dom0 memory is queried from Xen hypervisor via `libxl` (not guest-controlled), and 64-bit shell arithmetic does not overflow on any realistic RAM size.
- **Result**: Clean.

## b. Shared memory & double-fetch
- **Checked**: No vchan, Xen grant ring, X11 SHM, or guest-shared memory access occurs in either script.
- **Checked**: `startup-misc.sh:7` writes dom0-only XenStore key `/local/domain/0/memory/static-max` (no guest can write `/local/domain/0/*`).
- **Checked**: `startup-misc.sh:15-16` writes dom0 kernel module parameter `/sys/module/grant_table/parameters/free_per_iteration` (`1000`), and `startup-misc.sh:25-29,66-87` accesses dom0 kernel sysfs (`/sys/module/pci_hotplug`, `/sys/bus/pci/devices/0000:00:*`, `/sys/bus/pci/drivers/pciback/*`, `/sys/power/mem_sleep`) and `/proc/cmdline` before VMs start. No guest can race or mutate these dom0 kernel interfaces.
- **Result**: Clean.

## c. Path, filename & filesystem safety
- **Checked**: `fix-dir-perms.sh:2-18` sets group `qubes` and modes on hardcoded dom0 paths: `/etc/xen` (`710`), `/var/run/xenstored/*` (`660`), `/var/lib/xen` (`770`), `/var/log/xen` (`770`), `/proc/xen/privcmd` (`660`), `/proc/xen/xenbus` (`660`), `/dev/xen/evtchn` (`660`), recursive `chgrp -R qubes /var/log/xen` + `chmod -R g+rX /var/log/xen`, and `chmod g+s /var/log/xen/console`.
  - `/var/run/xenstored` is owned by `root:root` in dom0; guests cannot create entries or symlinks in it.
  - Inside `/var/log/xen` and `/var/log/xen/console`, filenames (`guest-<vm>.log`, `qmp-proxy-<vm>.log`, `hypervisor.log`) are created by dom0 processes (`xenconsoled`, `qubesd`/`libxl`) using `qubesd`-validated VM names; untrusted guests only control serial console content, never filenames or symlinks. On Fedora dom0 (GNU coreutils), `chgrp -R` defaults to `-P` (no symlink dereference) and `chmod -R` ignores encountered symlinks.
  - Packaged only in `qubes-core-dom0` (`rpm_spec/core-dom0.spec.in:542`), never in GuiVM or AppVMs; dom0 `qubes` group membership is inside the dom0 trust domain and matches `qubes-linux-utils/udev/udev-qubes-misc.rules`.
- **Checked**: `startup-misc.sh:13` runs `cp /var/lib/qubes/qubes.xml /var/lib/qubes/backup/qubes-"$(date +%F-%T)".xml`. `/var/lib/qubes/backup` is packaged `%attr(2770,root,qubes)` (`rpm_spec/core-dom0.spec.in:560`), and `qubes.xml` is `0660 root:qubes` (copied under systemd umask `0022` -> `0640 root:qubes`), so backups remain inaccessible outside root/`qubes`.
- **Checked**: `startup-misc.sh:25-29` (`bind_to_pciback`) and `startup-misc.sh:67-82` construct sysfs paths only from `basename "$dev"` of kernel-created `/sys/bus/pci/devices/0000:00:*` symlinks (`[ -h "$dev" ] || continue`), preventing path traversal or non-existent glob literals.
- **Result**: Clean.

## d. Protocol framing & escaping
- **Checked**: `startup-misc.sh:6-7` parses `xl list 0` output (`tail -1 | awk '{ print $3 }'`); `startup-misc.sh:9-10` reads `xl info xen_scheduler`; `startup-misc.sh:38-44` reads `qvm-features dom0 suspend-s0ix`; `startup-misc.sh:45-53` parses `/proc/cmdline` with `grep -o 'mem_sleep_default=[^ ]*'` and pipes via `printf '%s' "$kopt" | tail -n 1` (safe against leading `-`); `startup-misc.sh:73` matches `lspci -s "$sbdf" | grep -q Thunderbolt` (reads PCI vendor/device IDs against local `pci.ids`, not untrusted device VPD strings, and only for bus `0000:00:*`).
- **Checked**: No guest-controlled protocol data reaches any parser or escaping step in this chunk.
- **Result**: Clean.

## e. Command & option injection (Shell/C/Python)
- **Checked**: All variable expansions in `startup-misc.sh` are double-quoted: `"$credit"` (line 10), `"$1"` (line 23), `"/sys/bus/pci/devices/$sbdf/driver"` (line 25), `"$sbdf"` (lines 26, 28, 29, 73, 75, 76, 77, 80, 81), `"$suspend_s0ix"` (line 39), `"$suspend_mode"` (lines 45, 54, 62, 86), `"$kopt"` (lines 47, 48, 50), `"$dev"` (lines 68, 69, 70), `"$dev_class"` (lines 72, 78).
- **Checked**: `DOM0_MAXMEM` (line 7) is used only inside `$((...))` and comes strictly from `xl list 0`.
- **Checked**: Neither script uses `eval`, backtick-interpolated untrusted data, or unquoted globs on attacker-controlled directories. Both execute as dom0 root from `qubes-core.service` (`systemd`) or `%triggerin -- xen-runtime` (`rpm`) with trusted dom0 `PATH` and environment.
- **Result**: Clean.

## f. Policy, authorization & state machine
- **Checked**: Boot ordering in `qubes-core-admin/linux/systemd/qubes-core.service`, `qubes-linux-utils/qmemman/qubes-meminfo-writer-dom0.service:4` (`After=qubes-core.service`), `qubes-vm@.service:5` (`After=qubesd.service qubes-meminfo-writer-dom0.service`), and `qubes-preload-dispvm.service:5` (`After=qubesd.service qubes-meminfo-writer-dom0.service`): `startup-misc.sh` completes before autostart VMs and preloaded DispVMs boot.
- **Checked**: Can any untrusted qube modify `dom0` feature `suspend-s0ix` read at `startup-misc.sh:38`? Checked `qubes/api/admin.py:1535-1565` (`admin.vm.feature.Set`), `qubes/api/misc.py:42-80` (`qubes.FeaturesRequest` targets only `self.src`), `qubes-rpc-policy/85-admin-backup-restore.policy:18` (allows `admin.vm.feature.Set` only from `@tag:backup-restore-mgmt` to `@tag:backup-restore-in-progress`, never `dom0`), `90-default.policy`, `91-admin-default-deny.policy`, `admin-local-rwx`, and `admin-global-rwx`. Under default Qubes OS policies, no guest can set `dom0` features.
- **Checked**: `startup-misc.sh:66-83` binds only root-bus (`0000:00:*`) Thunderbolt PCIe root ports (`0x060400`) and USB4/Thunderbolt 4 NHI (`0x0c0340`) to `pciback` when `suspend_mode=s0ix` and `/sys/module/pci_hotplug` is absent. Binding to `pciback` detaches them from dom0 drivers without assigning them to any guest.
- **Checked**: `fix-dir-perms.sh:2-18` grants group `qubes` permissions in dom0 (`/proc/xen/privcmd`, `/proc/xen/xenbus`, `/dev/xen/evtchn`, `/var/run/xenstored/*`, `/etc/xen`, `/var/lib/xen`, `/var/log/xen`), which is intentional for the dom0 admin user and `Group=qubes` dom0 systemd units; dom0 is a single trust domain.
- **Result**: Clean.

## g. Network & firewall
- **Checked**: Neither `fix-dir-perms.sh` nor `startup-misc.sh` configures network interfaces, routing, DNS, proxies, conntrack, iptables, or nftables.
- **Result**: Clean (not applicable).

## h. Error paths & resource exhaustion
- **Checked**: Neither script sets `set -e`, so a missing optional path (e.g., `/var/log/xen/console` before first `xenconsoled` run, `/var/run/xenstored/*` during offline RPM install, or absent `/sys/module/grant_table/parameters/free_per_iteration`) does not abort dom0 startup.
- **Checked**: `startup-misc.sh:15-16` raises `grant_table.free_per_iteration` to `1000` (mitigating grant-table exhaustion), and `startup-misc.sh:10` raises dom0 scheduler weight to `2000` (mitigating guest CPU starvation of dom0).
- **Checked**: `startup-misc.sh:20` (`udevadm trigger --action=change --subsystem-match=block`) runs once at dom0 boot before VMs start to hide mounted dom0 block devices from QubesDB `/qubes-block-devices/`; VM disk volumes are excluded from udev probing by `/usr/lib/udev/rules.d/00-qubes-ignore-devices.rules` (outside this chunk).
- **Checked**: Non-security dom0-only reliability observations (not cross-boundary security defects):
  - `startup-misc.sh:13`: `cp /var/lib/qubes/qubes.xml /var/lib/qubes/backup/qubes-"$(date +%F-%T)".xml` is non-atomic and backups are never pruned across reboots (already noted in prior tracker `wyng-util-qubes` review); no untrusted qube can trigger dom0 reboots.
  - `startup-misc.sh:70`: `read -r dev_class < "$dev/class"` would preserve the prior loop iteration's `dev_class` if a sysfs PCI device lacked a `class` file, but Linux PCI core always exposes `class` on `/sys/bus/pci/devices/*` and no guest controls bus `0000:00:*` sysfs.
- **Result**: Clean (no cross-boundary security issue).

## i. Historical QSB & duplicate check
- **Checked**: Searched `/srv/lanes/qubeswave/history.tsv` and `/srv/lanes/qubeswave/ref/tracker/` for `fix-dir-perms`, `startup-misc`, `qubes-core.service`, `pciback`, `qubes_exp_pm_suspend`, `suspend-s0ix`, `udevadm trigger`, `00-qubes-ignore-devices`, `xenstored`, `privcmd`, `evtchn`, `/var/log/xen`, and `qubes.xml`.
- **Checked**: No historical QSB targets `fix-dir-perms.sh` or `startup-misc.sh`.
- **Checked**: Related prior tracker records verified:
  - `ADV:10-LOW-dom0-libvirt-kernel-stubdom-stability` (`S3-05-K3-xen-pciback-handle-missing-driver-data-in-Qubes-susp.patch` and review `03-gemini-review-s3a-linux-kernel.md:121`) confirmed `startup-misc.sh`'s `new_slot` + `bind` sequence in `bind_to_pciback` does not trigger the kernel `dev_data == NULL` bug.
  - `AUDIT:sd-card-readers-pcie-hot-add-and-firewire-in-dom0-2026-12-14` / `proofs/QubesOS__qubes-issues__2055-sd-udev/` tracks dom0 SD-card udev ignoring in `qubes-core-admin-linux`'s `00-qubes-ignore-devices.rules`, not `startup-misc.sh`.
  - `wyng-util-qubes` review (`fable-5-2-c1-top-community-review.md:33`) already noted the non-atomic, unpruned `cp /var/lib/qubes/qubes.xml` in `startup-misc.sh:13` as a reliability concern for third-party backup tools, not a cross-boundary security issue.
- **Checked**: `r44` vs `r43` diff: both `fix-dir-perms.sh` and `startup-misc.sh` are identical in `r43` and `r44`.
- **Result**: Clean.
