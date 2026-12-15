# EXP-U25: Btrfs installs and systems upgraded from R4.2

Lane EXP-U25, 13 Dec 2026. Question: do the dom0 isolation properties verified on fresh LVM installs of Qubes OS R4.3.2 also hold on (A) a fresh R4.3.2 install on Btrfs and (B) an R4.2 system upgraded in place with `qubes-dist-upgrade`?

Short answer: the udev rules hold on both (no qube data is probed, assembled or activated by udev). The LVM side does not: the protection R4.3 relies on, the LVM devices file, is missing on Btrfs installs and gets a qube's disk added on upgraded systems with ephemeral volatile volumes, and a long-standing `qvm-block` bug (#7000) turns into cross-qube disk exposure on Btrfs. Nothing was posted anywhere.

All results come from nested labs on aws4 (KSM on at L0): u25b (fresh R4.3.2 Btrfs from the signed ISO), u25u (R4.2.4 from the signed ISO, upgraded to R4.3.2 with stock `qubes-dist-upgrade` 4.2.5), u25u2 (the same R4.2.4 snapshot, upgraded with the patched package) and u25f (the shared fresh R4.3.2 LVM base image). Log names below are files in `raw/logs/`; scripts are in `raw/bin/` and `raw/logs-gen/`; each `finding-NN/poc/` holds copies of its logs and scripts. ISO checks: `raw/verify-4.2.4.log` and `raw/verify-4.3.2.log` (script `raw/verify-iso.sh`, keys in `raw/keys/`): good signatures from the R4.2 and R4.3 release keys, both certified by the Qubes Master Signing Key; for 4.2.4 the script's DIGESTS parser printed `SHA256_MISMATCH` with an empty expected value, and the re-check at the end of that log shows the ISO's sha256 on line 7 of the signed DIGESTS file. This lane ran on anthropic/claude-opus-5-5 throughout; no step was refused or rerun on another model.

## Findings, ranked

| # | Severity (proposed) | Component | Boundary | Configuration | Evidence tier | Result |
|---|---|---|---|---|---|---|
| 01 | medium, QSB-078 class | `qubes-dist-upgrade` 4.2.5, `scripts/qubes-dist-upgrade-r4.3.sh` | qube (sys-net, sys-usb, sys-firewall) to dom0 LVM | R4.2 to R4.3 in-place upgrade with ephemeral volatile volumes (QSB-078 config b, opt-in) | live, nested lab; stock vs patched upgrade | stock: no LVM filter at the first R4.3 boot, then stage 5 adds sys-net's volatile volume to the devices file; dom0 lvm reads sys-net's VG at the first R4.3 boot, after stage 5 and after the final reboot, and the `lvs` command qubesd runs returned its LV at the first two points (`B-04c`, `B-05a`, `B-05b`, `B-05d`, `B-11`). Fresh install, same setup: hidden (`F-02`). Patched (`qubes-dist-upgrade` with the R4.2 filter on the import, also run in stage 3): devices file with only the LUKS PV from stage 3 on; sys-net's VG hidden at the first R4.3 boot, after stage 5 and after the final reboot; both upgrade runs rc=0 (`U2-03`, `U2-05`, `U2-07`, `U2-10`, regression `U2-08`) |
| 02 | medium (user action needed) | `qubes-core-admin-linux` 4.3.26, `system-config/00-qubes-ignore-devices.rules` | one qube's disk offered as a dom0 image to another qube | Btrfs/file pools, image detached with `losetup -d` | live, nested lab; official signed RPM vs patched RPM | official 4.3.26-1: stale entry, after loop reuse another qube read the victim's private volume (`A-08a`); patched: no entry, attach refused (`A-08b`); regression OK (`A-10`). Existing report QubesOS/qubes-issues#7000 |
| 03 | medium/low, QSB-078 class | installer defaults (no devices file on non-LVM installs), lvm2 2.03.25 | qube to dom0 LVM; blocks the user's secondary pool | Btrfs install plus a secondary LVM pool set up per the docs | live, nested lab, three variants | a qube VG visible during `pvcreate` stops lvm from creating the devices file; a VG named like the user's then breaks qube start and creation in that pool (`A-07c`); controls protect (`A-07d`) |
| 04 | tracker only | dracut/libblkid during kernel updates | qube superblocks parsed and cached in dom0 | Btrfs/file pools | live, audit watches | 17 blkid runs opened qube loops 323 times during one kernel install; no consumer misled (`A-04c`, `A-04d`, `A-04e`); LVM control clean (`F-02`) |
| 05 | tracker only | upgraded RPM keyring | UpdateVM to dom0 package trust | upgraded systems | live config dump | R4.2, R4.2 Unstable, R4.2 Community and Fedora 37 keys stay trusted (`B-08` vs `F-01`) |

Reports: `finding-01/report.md` to `finding-05/report.md`. Machine-readable list: `findings.json`. Surfaces that held: `covered-clean.md`.

## Setup A: fresh R4.3.2 on Btrfs, compared with a fresh LVM install

| Property | Fresh R4.3.2 LVM (u25f) | Fresh R4.3.2 Btrfs (u25b) | Evidence |
|---|---|---|---|
| Default pool, qube volume in dom0 | `vm-pool` (lvm_thin), thin LV | `varlibqubes` (file-reflink), loop device on `*-dirty.img` | `F-01` (pools), `A-01` (pools, losetup) |
| `/etc/lvm/devices/system.devices` | present, LUKS PV only | absent | `F-02`, `A-01` |
| `lvmconfig` use_devicesfile / scan_lvs / global_filter | 1 / 0 / `a\|.*\|` | 1 / 0 / `a\|.*\|` | `F-02`, `A-01` |
| dom0 `pvs` with a PV written by a qube | hidden | listed, also a qube VG named `qubes_dom0` | `F-02`, `A-03c` |
| udev flags on qube volumes | `DM_UDEV_DISABLE_DISK_RULES_FLAG` on thin LVs | the same plus `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG` and `UDISKS_IGNORE` on loops; no `ID_FS_*` | EXP-U2 `covered-clean.md` section 1, `A-03c` |
| md / Btrfs / LVM auto-assembly from qube data | none | none at qube start, while running, after a reboot, after a kernel install | EXP-U2, `A-03c`, `A-04c`, `A-05b` |
| Kernel update reads qube volumes | libblkid cache got no qube LVs | libblkid probes every running qube's loop (finding 04) | `F-02`, `A-04c`, `A-04d`, `A-04e` |
| Btrfs header with dom0's root UUID in a qube | n/a | not registered; UUID lookups resolve dom0's device | `A-03c`, `A-04e` |
| Second file-reflink pool outside `/var/lib/qubes` | n/a | same flags, volumes not exported | `A-06` |
| `qvm-block` after `losetup -d` (#7000) | not run; qube volumes are thin LVs, so only other loop devices can reuse the number | stale entry stands for another qube's private volume (finding 02) | `A-08a` |
| Secondary LVM pool per the docs | not run; lvm adds new PVs to an existing devices file (variant c on Btrfs) | no devices file if a qube shows a VG; that qube can then block the pool (finding 03) | `A-07c`, `A-07d` |
| dom0 initramfs | lvm module (root on LVM; it ignores the devices file, EXP-U9 L-01) | btrfs, crypt, dm; no lvm or mdraid | EXP-U9, `A-04c`, `A-05b` |
| os-prober / GRUB | not installed / `GRUB_DISABLE_OS_PROBER="true"` | the same | `F-01`, `A-01` |

## Setup B: R4.2.4 upgraded to R4.3.2, compared with a fresh install

| Property | Fresh R4.3.2 (u25f) | Upgraded R4.2.4 to R4.3.2 (u25u, stock tool) | Evidence |
|---|---|---|---|
| lvm2 | 2.03.25-4.fc41 | 2.03.25-4.fc41; R4.2 had Qubes' 2.03.09-6.fc37 with a default `global_filter` that hid sys-net's volume | `F-02`, `B-03`, `B-05d` |
| Devices file | LUKS PV only | none at the first R4.3 boot; after stage 5 LUKS PV plus `CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt` | `F-02`, `B-04c`, `B-05a` |
| dom0 `pvs` with sys-net's PV on an ephemeral volatile volume | hidden | listed at the first R4.3 boot, after stage 5 and after the final reboot; the `lvs` command qubesd's thin-pool driver runs returned sys-net's LV at the first two points (after the final reboot it returned no LV outside `qubes_dom0`, not explained) | `F-02`, `B-04c`, `B-05b`, `B-05d` |
| Duplicate VG name `qubes_dom0` from sys-net | n/a | lvm warns and keeps using sys-net's device; qube start and creation on the default pool still worked | `B-07` |
| `/etc/lvm/lvm.conf` | Fedora file | R4.2 file kept, R4.3 one as `.rpmnew` (`obtain_device_list_from_udev=1`, autoextend threshold 90) | `B-08`, `B-09` |
| RPM keyring | 4.3, 4.3 Unstable, 4.3 Community, Devel Host, Fedora 41 | 4.3, 4.3 Unstable, 4.2, 4.2 Unstable, 4.2 Community, Fedora 37, Fedora 41 (finding 05) | `F-01`, `B-08` |
| Repository files | | identical | `F-01`, `B-08` |
| `.rpmnew` / `.rpmsave` leftovers | none | `dnf.conf.rpmnew`, `lvm.conf.rpmnew`, two XScreenSaver files | `F-01`, `B-08`, `B-09` |
| `/etc/qubes/policy.d`, effective Input/USB/UpdatesProxy/admin policy | | identical (lab files aside) | `F-01`, `B-08` |
| Legacy `/etc/qubes-rpc/policy` | `include/` only | `include/` only | `F-01`, `B-08` |
| GRUB and Xen command lines | lab console settings | the same plus `xen_privcmd.unrestricted`, which comes from `grub.qubes-kernel-vm-support` (installed on both) | `F-01`, `F-03`, `B-08`, `B-09` |
| Enabled dom0 units | | the same plus `systemd-networkd-wait-online` | `F-01`, `B-08` |
| usbguard, dracut config | | identical | `F-03`, `B-08`, `B-09` |
| Firewall back end in sys-net / sys-firewall | nftables `qubes-firewall` | nftables `qubes-firewall` | `F-01`, `B-08` |
| Default qube properties and features | | the same apart from lab settings, template version and IPs | `F-01`, `B-08` |
| Disposable preloading | not enabled at 14 GiB | stage 5 skipped it ("below 15GB RAM") | `B-11` |

## Cleanup

Labs u25u and u25u2 stopped and their directories deleted, the R4.2.4 and R4.3.2 ISO copies and the kernel packages deleted on aws4 (`raw/logs/Z-cleanup.txt`); u25b and u25f were removed earlier. The LVM metadata archives that the blob builder left on aws4 for `u25_guestvg`, `u25data` and today's `qubes_dom0` entries were removed. Nothing was posted anywhere.

## Open items

- Every finding still needs the adversarial verifier lane (Fable + Gemini) and the priority judge before any public text goes out. Planned texts are in `planned/`; judge-queue manifests in `judge/` (copied to `JUDGE-QUEUE/items/`).
- Finding 03: the installer change is proposed but not built; only the resulting state (empty devices file) was tested.
- Not covered: an upgrade of an R4.2 Btrfs install, UEFI, real hardware, Whonix, disposable preloading (needs 15 GB), a full networked `qubes-dom0-update` on the Btrfs lab (qrexec vchan timeouts in the nested lab; the kernel update used signed RPMs installed with rpm).
