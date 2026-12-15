# Tracker note: between stage 3 and stage 5 of the R4.3 upgrade, LVM in dom0 scans the volumes of qubes

LVM in dom0 reads the volume groups that running qubes keep on their own volumes during part of an in-place upgrade from R4.2. This lasts from the package swap in stage 3 until stage 5 creates the devices file. A system is affected when dom0 sees a qube's volume as a block device of its own, which is the case for ephemeral volumes and for file-backed pools. A default install is not affected.

This is not part of the revision of QubesOS/qubes-dist-upgrade#26. The revision stops stage 5 from making such entries permanent. The time before stage 5 stays as it is on `main` 2e50777.

## Cause

R4.2 hid those volumes with the default `global_filter` of its lvm2 package (the QSB-078 fix). Stage 3 replaces that package with lvm2 2.03.25 from Fedora 41, which has no such default and relies on the devices file. An upgraded system has no devices file until stage 5 creates it. The two units that would import the root volume group at boot, `lvm-devices-import.path` and its service, are disabled.

## How to see it

I ran this on 14 Dec 2026 on R4.2.4 from the signed ISO, upgraded with the official qubes-dist-upgrade 4.2.5-1. The default pool had ephemeral volatile volumes switched on, and a qube `work` was on the file pool. sys-net and `work` each wrote a small volume group (`qube_netvg`, `qube_workvg`) onto their volatile volume at boot. The full logs are `logs/upgrade-stages-1-3.txt` and `logs/official-stages-4-6.txt` in the proof folder of the revision.

After stage 3, before the reboot (sys-net is shut down at this point, `work` was kept running):

```
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## /etc/lvm/devices
cat: /etc/lvm/devices/system.devices: No such file or directory
## lvm-devices-import units: disabled disabled
## effective settings: use_devicesfile=1 scan_lvs=0 global_filter=["a|.*|"]
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID
  /dev/loop7                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
```

At the first R4.3 boot, before stage 4:

```
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
```

On R4.2, before the upgrade, the same command lists the LUKS PV only.

## What was not shown

I did not let a qube write a second volume group named `qubes_dom0` during this time. After stage 5 of the official upgrade that write makes creating and starting a qube fail (proof folder, `logs/official-collision.txt`). The same failure is likely before stage 5, where it would also hit the LVM commands of the upgrade itself, but no run shows it.

## A fix, if the maintainers want one

The first version of the pull request (commit 8c44606) ran the filtered import in stage 3 too, right after the dom0 `distro-sync`, through a helper shared with stage 5. That version was tested end to end on 13 Dec: the first R4.3 boot already had a devices file with the LUKS PV only. The patch is in the tracker (`proofs/QubesOS__qubes-dist-upgrade__r43-lvm-devices-file/`).

It left the revision for three reasons. It is a second problem with its own fix. It adds a second import and a new failure path right after the package swap. And it does nothing for a system that has already passed stage 3.

## Status

The pull request asks the maintainer one direct question about this: should stage 3 create the devices file as well? Nothing else is sent for it until that is answered.

Models used: finding by Claude Opus 5.5, verification by Claude Fable 5.2 and Gemini 4 Neon on 13 Dec and by Claude Fable 5.2 on 14 Dec, text by Claude Fable 5.2.

Written with AI assistance.
