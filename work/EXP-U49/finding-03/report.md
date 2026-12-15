# EXP-U49-03: On non-devicesfile dom0 installs, LVM scans persistent and snapshot Qubes zvols (`/dev/zd*`)

Security grounds: the attacker is a compromised qube on an opt-in ZFS storage pool writing LVM Physical Volume and Volume Group metadata (including `VG qubes_dom0`) into its own `private` or `volatile` zvol (`/dev/xvdb` or `/dev/xvdc`). The boundary crossed is untrusted qube disk contents into dom0 `lvm2` metadata parsers and VG namespace (`pvs`, `vgs`, `lvs`, and secondary LVM pool administration). The precondition is a Qubes OS 4.3.2 dom0 without `/etc/lvm/devices/system.devices` (for example, a fresh Btrfs R4.3.2 install with a secondary ZFS pool, or an R4.2-to-R4.3 upgraded system before stage 5 creates `system.devices`, as documented in `EXP-U2-02` and `EXP-U25-03`; standard fresh LVM R4.3.2 installs with `system.devices` are not affected). Live testing on nested Qubes OS 4.3.2 lab `u49` showed that dom0 `pvs` and `lvs` directly open and parse `/dev/zd*` zvols, emit duplicate `qubes_dom0` VG warnings, return guest LVs (`qubes_dom0/root`) in `qubesd`-style `lvs` queries, and continue scanning halted qubes' `private` zvols across reboots because ZFS zvol block devices remain present in `/proc/partitions` while qubes are powered off.

## Relationship to prior audit findings (duplicate avoidance)

`EXP-U2-02` identified from configuration inspection that `lvm2-2.03.25-4.fc41` ships `global_filter = [ "a|.*|" ]` and `scan_lvs = 0`, relying solely on `/etc/lvm/devices/system.devices` (`use_devicesfile = 1`) to hide non-LV qube block devices (`/dev/loop*`, `/dev/zd*`, `/dev/mapper/vm-volatile-*`). `EXP-U25-01` and `EXP-U25-03` demonstrated the missing `system.devices` file live on Btrfs (`file-reflink`) and R4.2-upgraded installs using loop devices.

This report records the ZFS-specific live verification and differences (`EXP-U49`), without queueing a duplicate upstream submission (`JUDGE-QUEUE/items/EXP-U25-btrfs-devices-file.json` and `EXP-U25-upgrade-devices-file.json` already track the `system.devices` fix).

## ZFS-specific amplifies verified live

Unlike `lvm_thin` logical volumes (which `scan_lvs = 0` excludes even without `system.devices`) and unlike `file-reflink` loop devices (which exist in dom0 only while a qube is running):

1. `/dev/zd*` zvols are top-level kernel block devices (major `230`), not device-mapper LVs, so `scan_lvs = 0` never excludes them.
2. Persistent `private` (and TemplateVM / StandaloneVM `root`) zvols remain active as `/dev/zd*` block devices in dom0 even when their owning qube is halted and immediately after a fresh dom0 reboot (`09-plant-hostile-payloads.log` Case 6, `12b-post-reboot-1.log`). A single write inside a qube followed by `qvm-shutdown` leaves its LVM metadata permanently visible to every dom0 LVM command on a non-devicesfile host.
3. If the parent zpool has `snapdev=visible` (which `qubes/storage/zfs.py` does not override to `hidden`), every `@qubes-clean-*` and `@qubes:before-start:*` snapshot also appears as an additional `/dev/zd*` device scanned by `lvm` (`10-lifecycle-and-snapdev.log` Step 2).

## Live evidence (`nested-lab-u49-on-e2e1`, KSM on at L0)

Environment: `dom0`, kernel `6.18.66-2.qubes.fc41.x86_64`, `zfs-2.4.4-1.fc41.x86_64`, `lvm2-2.03.25-4.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, `boot_id=ebcde5a3-e346-4404-83e4-7813705abd8e` (`09-plant-hostile-payloads.log`) and post-reboot `boot_id=71545496-04e3-48e1-97dc-82641965d979` (`12b-post-reboot-1.log`).

While AppVM `u49-att` wrote `pv-qubes_dom0.img` to `/dev/xvdb` (`zp/qubes/u49-att/private` -> `/dev/zd0`) and `pv-u25-guestvg.img` to `/dev/xvdc` (`zp/qubes/u49-att/volatile` -> `/dev/zd16`):

```text
# pvs (default config, /etc/lvm/devices/system.devices present)
  PV                                                    VG         PV UUID
  /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e qubes_dom0 s6wpbX-BH5x-KBB0-uo2Z-0kza-VPuA-IKTcIL

# pvs --config devices/use_devicesfile=0 (what an install without system.devices sees)
  WARNING: VG name qubes_dom0 is used by VGs j7Fqo7-Gaty-TgMG-avaW-Sekb-2v6r-Ajfvc9 and c81TEJ-QzeZ-QUJ6-1Ye3-iVRB-q9vR-TQi6Kw.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  PV                                                    VG          PV UUID
  /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e qubes_dom0  s6wpbX-BH5x-KBB0-uo2Z-0kza-VPuA-IKTcIL
  /dev/zd0                                              qubes_dom0  0DQZ0J-xIeZ-YT1w-CdsM-Cf7H-MgvN-aPxOKM
  /dev/zd16                                             u25_guestvg TSPUs7-u6Bv-AopN-j1bN-8wvA-y7e0-VoaQcl
```

After rebooting dom0 with `u49-lvm` halted (`12b-post-reboot-1.log`):

```text
# pvs --config devices/use_devicesfile=0
  WARNING: VG name qubes_dom0 is used by VGs j7Fqo7-Gaty-TgMG-avaW-Sekb-2v6r-Ajfvc9 and c81TEJ-QzeZ-QUJ6-1Ye3-iVRB-q9vR-TQi6Kw.
  PV                                                    VG         PV UUID
  /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e qubes_dom0 s6wpbX-BH5x-KBB0-uo2Z-0kza-VPuA-IKTcIL
  /dev/zd0                                              qubes_dom0 0DQZ0J-xIeZ-YT1w-CdsM-Cf7H-MgvN-aPxOKM
```

## Mitigation & verification check

1. Am I affected? Run `ls -l /etc/lvm/devices/system.devices` in dom0. If the file exists and lists only your host PVs, `lvm` ignores `/dev/zd*`.
2. Workaround / fix on non-LVM dom0 installs (same as `EXP-U25-03`, plus `global_filter` defense in depth): create `/etc/lvm/devices/system.devices` (`touch /etc/lvm/devices/system.devices` when no host LVM VG is used, or `vgimportdevices <host_vg>` before starting untrusted qubes) and optionally reject zvols in `/etc/lvm/lvm.conf` (`global_filter = [ "r|^/dev/zd|", "r|^/dev/zvol/|" ]`).
