# LVM in dom0 reads ZFS volumes of qubes when its devices file is switched off

LVM in dom0 listed a volume group that a qube had written to its own ZFS volume, once the LVM devices file was switched off for that command. With the devices file in use, as on a default install, LVM listed only dom0's own physical volume. This is the root cause of [QubesOS/qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413) on another kind of device.

Status: a variant of #11413, tagged `sec:low` like it. Nothing new was sent upstream, because #11413 covers it. The verdict is on the [audit page](../../docs/audits/exp-u49-2026-12-14.md).

The first lab ran these checks on an LVM install, with `--config devices/use_devicesfile=0` on single commands. The verifier compared the logs with the lvm2 configuration without repeating the tests. The configuration suggests the same result on a system without the file, but no such system was tested with ZFS volumes.

## Result

| State | Command in dom0 | Seen | Log |
|---|---|---|---|
| qube running, devices file in use | `pvs` | only dom0's physical volume | [09-plant-hostile-payloads.log][l1], case 1, lines 58 to 60 |
| the same, file switched off | `pvs` | `/dev/zd0` with a volume group named `qubes_dom0`, like dom0's own, and a warning about the duplicate name. `/dev/zd16` with a second volume group | the same log, lines 64 to 70 |
| the same, file switched off | `lvs` | the same warning, and dom0's list with one more `root` volume | the same log, lines 125 to 129 |
| `snapdev=visible` set on the pool by hand, file switched off | `pvs` | a snapshot device carries the same physical volume, and LVM prefers `/dev/zd0` | [10-lifecycle-and-snapdev.log][l2], step 2, line 102 |
| after a reboot of dom0, qube halted, devices file in use | `pvs` | only dom0's physical volume | [12b-post-reboot-1.log][l3], line 85 |
| the same, file switched off | `pvs` | `/dev/zd0` again, with the duplicate name warning | the same log, lines 91 to 96 |

The qube wrote a prepared 2 MiB LVM header to its private volume, and a second one to its volatile volume. The private ZFS volume of a qube stays in dom0 while the qube is halted and after a reboot, as the last two rows show.

## What it looks like

Case 1 of [09-plant-hostile-payloads.log](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log):

```text
# pvs (default config)
  PV                                                    VG         PV UUID                               
  /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e qubes_dom0 s6wpbX-BH5x-KBB0-uo2Z-0kza-VPuA-IKTcIL
[...]
# pvs with the devices file switched off for this one command (what an install without the file sees)
  WARNING: VG name qubes_dom0 is used by VGs j7Fqo7-Gaty-TgMG-avaW-Sekb-2v6r-Ajfvc9 and c81TEJ-QzeZ-QUJ6-1Ye3-iVRB-q9vR-TQi6Kw.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  PV                                                    VG          PV UUID                               
  /dev/mapper/luks-40b2c296-9944-486c-b67c-261fef8c126e qubes_dom0  s6wpbX-BH5x-KBB0-uo2Z-0kza-VPuA-IKTcIL
  /dev/zd0                                              qubes_dom0  0DQZ0J-xIeZ-YT1w-CdsM-Cf7H-MgvN-aPxOKM
  /dev/zd16                                             alt_guestvg TSPUs7-u6Bv-AopN-j1bN-8wvA-y7e0-VoaQcl
```

## The same as #11413

R4.3 relies on the devices file to keep LVM away from disks that qubes write. The setting `scan_lvs = 0` covers only logical volumes, and a ZFS volume is not one. The record for #11413 is [proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file](../QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md). The check and the repair are in [the workarounds page](../../advisories/WORKAROUNDS.md#252-lvm-devices-file-on-upgraded-and-btrfs-installs).

## Setup

First lab of the audit: Qubes OS 4.3.2 in a KVM virtual machine, with the default LVM layout and KSM on at the host. dom0 has kernel 6.18.66-2.qubes.fc41, `lvm2` 2.03.25-4.fc41 and `zfs` 2.4.4-1.fc41. The test qubes are on a ZFS storage pool on a second virtual disk. Nothing here depends on timing or memory accounting.

The devices file of this dom0 lists one device, its own encrypted volume ([07-inspect-rules.log](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/07-inspect-rules.log), lines 350 to 357).

## Not covered

- A system without the devices file, such as a Btrfs install, together with a ZFS storage pool.
- The outage that #11413 shows, where qubes in a second LVM pool don't start. It was not tried with ZFS volumes.
- The fix. Nothing here tests it.

## Files

The logs of these runs are in [the isolation record](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/README.md), which also lists the names used in them:

- `09-plant-hostile-payloads.log`, case 1
- `10-lifecycle-and-snapdev.log`, step 2
- `12b-post-reboot-1.log`

The scripts are not published: they wrote the LVM headers and ran the cases.

[l1]: ../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/09-plant-hostile-payloads.log
[l2]: ../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/10-lifecycle-and-snapdev.log
[l3]: ../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12b-post-reboot-1.log

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
