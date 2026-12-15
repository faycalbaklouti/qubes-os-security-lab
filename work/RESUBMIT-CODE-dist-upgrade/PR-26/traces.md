<details><summary>Before, official qubes-dist-upgrade 4.2.5-1: stage 5 adds the volumes of two running qubes to the devices file, and they are still there after a reboot</summary>

```
### official-stages-4-6.txt: between stage 4 and stage 5
## AFTER-STAGE-4-BEFORE-STAGE-5 date=2026-12-14T19:37:50Z host=dom0 boot_id=9ee0aa7d-e596-405e-bb6f-28e621105ee0
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 8
drwx------ 2 root root 4096 Jul 12  2024 .
drwxr-xr-x 7 root root 4096 Dec 14 18:36 ..
cat: /etc/lvm/devices/system.devices: No such file or directory
## lvm-devices-import units: disabled disabled
## global_filter set in the LVM config: no
## effective settings: use_devicesfile=1 scan_lvs=0 global_filter=["a|.*|"]
[...]
## dom0 block devices of those volumes
/dev/mapper/qubes_dom0-vm--sys--firewall--volatile@crypt
/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
/dev/mapper/qubes_dom0-vm--sys--usb--volatile@crypt
/dev/loop6 /var/lib/qubes/appvms/work/volatile.img
/dev/loop4 /var/lib/qubes/appvms/work/private.img
/dev/loop5 /var/lib/qubes/appvms/work/private-cow.img
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID                               
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
## vgs as dom0 uses LVM now
  VG          VG UUID                                #PV #LV
  qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1   1
  qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1   1
  qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1  26
## pvs with no devices file and an accept-all filter (every PV dom0 could scan)
  PV                                                    VG          PV UUID                               
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
## qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes
## stages 5-6 exit status: 0 2026-12-14T19:38:38Z
[...]
---> (STAGE 5) Creating LVM devices cache
  Added 3 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
[...]
## dom0 snapshot left: 0; /boot backup left: 0
## AFTER-STAGE-6 date=2026-12-14T19:38:38Z host=dom0 boot_id=9ee0aa7d-e596-405e-bb6f-28e621105ee0
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 16
drwx------ 3 root root 4096 Dec 14 19:38 .
drwxr-xr-x 7 root root 4096 Dec 14 18:36 ..
drwx------ 2 root root 4096 Dec 14 19:38 backup
-rw------- 1 root root  672 Dec 14 19:38 system.devices
# LVM uses devices listed in this file.
# Created by LVM command vgimportdevices pid 5689 at Mon Dec 14 19:38:28 2026
# HASH=2584194573
HOSTNAME=dom0
VERSION=1.1.1
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img DEVNAME=/dev/loop6 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf

### official-after-reboot.txt: after a reboot
## AFTER-A-REBOOT date=2026-12-14T19:43:32Z host=dom0 boot_id=383bb771-ef45-46ce-a12d-69631aee9313
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
## running qubes: dom0 sys-net sys-usb work
[...]
## /etc/lvm/devices
total 16
drwx------ 3 root root 4096 Dec 14 19:43 .
drwxr-xr-x 7 root root 4096 Dec 14 18:36 ..
drwx------ 2 root root 4096 Dec 14 19:43 backup
-rw------- 1 root root  665 Dec 14 19:43 system.devices
# LVM uses devices listed in this file.
# Created by LVM command lvcreate pid 3362 at Mon Dec 14 19:43:24 2026
# HASH=4043264918
HOSTNAME=dom0
VERSION=1.1.4
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img DEVNAME=/dev/loop6 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID                               
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
## lvmdevices --check
rc=0
## volume groups other than qubes_dom0 in the lvs command that qubesd runs:
  qube_netvg  data                                      -wi-------
  qube_workvg data                                      -wi-------
```

</details>

<details><summary>Before, official 4.2.5-1: sys-net then writes a volume group named qubes_dom0, and starting or creating a qube fails</summary>

```
### official-collision.txt
## name collision start=2026-12-14T19:47:28Z host=dom0 boot_id=383bb771-ef45-46ce-a12d-69631aee9313
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.fc41.noarch
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
create test-old rc=0
=== A: before sys-net writes anything new
   vgs in dom0:
        VG          VG UUID                                #PV
        qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1
        qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1
        qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/loop6 /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
   before: start of an existing qube rc=0
   before: creating a qube rc=0
=== B: sys-net writes a volume group named qubes_dom0 onto its volatile volume
   | written
   vgs in dom0:
        WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.
        Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
        Device /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt has PVID 9cT0HXidx3SjUNWdLTy8OmNzrQpJap5u (devices file i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa)
        VG          VG UUID                                #PV
        qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1
        qubes_dom0  CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF   1
        qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/loop6 /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
   first attempt: start of an existing qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   first attempt: creating a qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   second attempt: start of an existing qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   second attempt: creating a qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   third attempt: start of an existing qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   third attempt: creating a qube rc=1
      |   Multiple VGs found with the same name: skipping qubes_dom0
      |   Use VG uuid in place of the VG name.
   vgs in dom0:
        WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.
        Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
        VG          VG UUID                                #PV
        qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1
        qubes_dom0  CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF   1
        qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: 
   LVM lines in the journal of qubesd: 3
      | Dec 14 19:48:23 dom0 qubesd[1925]:   Multiple VGs found with the same name: skipping qubes_dom0
      | Dec 14 19:48:23 dom0 qubesd[1925]:   Multiple VGs found with the same name: skipping qubes_dom0
=== C: sys-net writes its first volume group back
   | written
   after the first group is back: start of an existing qube rc=0
   after the first group is back: creating a qube rc=0
   once more: start of an existing qube rc=0
   once more: creating a qube rc=0
   vgs in dom0:
        VG          VG UUID                                #PV
        qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1
        qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1
        qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/loop6 /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
remove test-old rc=0
COLLISION DONE 2026-12-14T19:50:02Z
```

</details>

<details><summary>After, with this change: stage 5 lists the LUKS PV only, also after a reboot</summary>

```
### patched-stages-4-6.txt: between stage 4 and stage 5
## AFTER-STAGE-4-BEFORE-STAGE-5 date=2026-12-14T20:01:48Z host=dom0 boot_id=0b54cc60-7601-443c-846d-838860dabf75
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 8
drwx------ 2 root root 4096 Jul 12  2024 .
drwxr-xr-x 7 root root 4096 Dec 14 18:36 ..
cat: /etc/lvm/devices/system.devices: No such file or directory
## lvm-devices-import units: disabled disabled
## global_filter set in the LVM config: no
## effective settings: use_devicesfile=1 scan_lvs=0 global_filter=["a|.*|"]
[...]
## dom0 block devices of those volumes
/dev/mapper/qubes_dom0-vm--sys--firewall--volatile@crypt
/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
/dev/mapper/qubes_dom0-vm--sys--usb--volatile@crypt
/dev/loop6 /var/lib/qubes/appvms/work/volatile.img
/dev/loop4 /var/lib/qubes/appvms/work/private.img
/dev/loop5 /var/lib/qubes/appvms/work/private-cow.img
## pvs as dom0 uses LVM now
  PV                                                    VG          PV UUID                               
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
## vgs as dom0 uses LVM now
  VG          VG UUID                                #PV #LV
  qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1   1
  qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1   1
  qubes_dom0  qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1  26
## pvs with no devices file and an accept-all filter (every PV dom0 could scan)
  PV                                                    VG          PV UUID                               
  /dev/loop6                                            qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0  T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
  /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
## qubes-dist-upgrade --releasever=4.3 --finalize --check-supported-templates --keep-running work --assumeyes
## stages 5-6 exit status: 0 2026-12-14T20:02:37Z
[...]
---> (STAGE 5) Creating LVM devices cache
  Added 1 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
[...]
## dom0 snapshot left: 0; /boot backup left: 0
## AFTER-STAGE-6 date=2026-12-14T20:02:37Z host=dom0 boot_id=0b54cc60-7601-443c-846d-838860dabf75
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
## running qubes: dom0 sys-firewall sys-net sys-usb work
## /etc/lvm/devices
total 16
drwx------ 3 root root 4096 Dec 14 20:02 .
drwxr-xr-x 7 root root 4096 Dec 14 18:36 ..
drwx------ 2 root root 4096 Dec 14 20:02 backup
-rw------- 1 root root  364 Dec 14 20:02 system.devices
# LVM uses devices listed in this file.
# Created by LVM command vgs pid 5507 at Mon Dec 14 20:02:30 2026
# HASH=4140785851
HOSTNAME=dom0
VERSION=1.1.2
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ

### patched-after-reboot.txt: after a reboot
## AFTER-A-REBOOT date=2026-12-14T20:08:01Z host=dom0 boot_id=42d8442a-1f3d-4c76-b72a-3e063beea4db
Qubes release 4.3.2 (R4.3)
6.18.64-1.qubes.fc41.x86_64
qubes-release-4.3-6.fc41.noarch lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
## running qubes: dom0 sys-net sys-usb work
[...]
## /etc/lvm/devices
total 16
drwx------ 3 root root 4096 Dec 14 20:02 .
drwxr-xr-x 7 root root 4096 Dec 14 18:36 ..
drwx------ 2 root root 4096 Dec 14 20:02 backup
-rw------- 1 root root  364 Dec 14 20:02 system.devices
# LVM uses devices listed in this file.
# Created by LVM command vgs pid 5507 at Mon Dec 14 20:02:30 2026
# HASH=4140785851
HOSTNAME=dom0
VERSION=1.1.2
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 DEVNAME=/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
## pvs as dom0 uses LVM now
  PV                                                    VG         PV UUID                               
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0 T4yurG-AZE7-V79r-yBE9-Nr2B-w9Zi-CH2kHJ
## lvmdevices --check
rc=0
## volume groups other than qubes_dom0 in the lvs command that qubesd runs:
(none)
```

</details>

<details><summary>After, with this change: the same write by sys-net has no effect</summary>

```
### patched-collision.txt
## name collision start=2026-12-14T20:12:04Z host=dom0 boot_id=42d8442a-1f3d-4c76-b72a-3e063beea4db
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
create test-old rc=0
=== A: before sys-net writes anything new
   vgs in dom0:
        VG         VG UUID                                #PV
        qubes_dom0 qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5
   before: start of an existing qube rc=0
   before: creating a qube rc=0
=== B: sys-net writes a volume group named qubes_dom0 onto its volatile volume
   | written
   vgs in dom0:
        VG         VG UUID                                #PV
        qubes_dom0 qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5
   first attempt: start of an existing qube rc=0
   first attempt: creating a qube rc=0
   second attempt: start of an existing qube rc=0
   second attempt: creating a qube rc=0
   third attempt: start of an existing qube rc=0
   third attempt: creating a qube rc=0
   vgs in dom0:
        VG         VG UUID                                #PV
        qubes_dom0 qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5
   LVM lines in the journal of qubesd: 0
=== C: sys-net writes its first volume group back
   | written
   after the first group is back: start of an existing qube rc=0
   after the first group is back: creating a qube rc=0
   once more: start of an existing qube rc=0
   once more: creating a qube rc=0
   vgs in dom0:
        VG         VG UUID                                #PV
        qubes_dom0 qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T   1
   devices in LVM's hints: /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5
remove test-old rc=0
COLLISION DONE 2026-12-14T20:17:13Z
```

</details>

<details><summary>Change reverted, then applied again: the official stage 5 brings both entries back, this change lists the LUKS PV only</summary>

```
### patched-stage-5-cases.txt
## stage 5 cases start=2026-12-14T20:17:44Z host=dom0 boot_id=42d8442a-1f3d-4c76-b72a-3e063beea4db
Qubes release 4.3.2 (R4.3)
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
running: dom0 sys-firewall sys-net sys-usb work
devices file at the start:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
every PV dom0 could scan: /dev/loop6                                            qube_workvg;/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0 ;/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qube_netvg 

=== 1: devices file removed, official package
   devices file removed
   installed: qubes-dist-upgrade-4.2.5-1.fc41.noarch
clean-log: 91 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 3 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf

=== 2: devices file removed, this change
   devices file removed
   installed: qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
clean-log: 91 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ

[...]
=== 7: sys-net shows a volume group that is also named qubes_dom0 while the import runs
   sys-net wrote vg-qubes_dom0.img
   every PV dom0 could scan: WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.;Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.;/dev/loop6                                            qube_workvg;/dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0 ;/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt   qubes_dom0 
--- 7a: official package
   devices file removed
   installed: qubes-dist-upgrade-4.2.5-1.fc41.noarch
clean-log: 99 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.
   |   Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
   |   WARNING: VG name qubes_dom0 is used by VGs CM2r6P-wHZ6-Necs-I0oP-ORFT-UEZi-O8GfHF and qiaWqp-28lg-czbp-04ph-ah3i-5FPx-Ewkp4T.
   |   Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
   |   Added 3 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=9cT0HXidx3SjUNWdLTy8OmNzrQpJap5u
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
--- 7b: this change
   devices file removed
   installed: qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
clean-log: 91 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   sys-net wrote vg-qube_netvg.img
```

</details>

<details><summary>Must keep working with this change: normal use of the default pool, a second LUKS volume group, a global_filter set in lvm.conf, repeated runs</summary>

```
### patched-normal-use.txt
## normal use start=2026-12-14T20:08:38Z host=dom0 boot_id=42d8442a-1f3d-4c76-b72a-3e063beea4db
Qubes release 4.3.2 (R4.3)
lvm2-2.03.25-4.fc41.x86_64 qubes-core-dom0-4.3.53-1.fc41.noarch qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
running: dom0 sys-firewall sys-net sys-usb work
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
=== 1: create, start, use and shut down a qube on the default pool
   create rc=0
   start rc=0
   | it-runs
   | /dev/xvdb ext4
   |  2.0G
   run rc=0
   state: test-app Halted
=== 2: grow its private volume to 3 GiB
   extend rc=0
   start rc=0
   | size of /rw now:  2.9G
=== 3: clone it and remove the clone
   clone rc=0
   | test-clone: Cloning private volume
   remove of the clone rc=0
=== 4: back it up and verify the backup
   backup rc=0
   | 
   | 
   verify-only rc=0
   | qubesadmin.backup: -> Verifying test-app...
   | qubesadmin.backup: -> Done.
=== 5: a disposable (gets a new ephemeral volatile volume)
   | disposable-runs
   disposable rc=0
=== 6: remove the qube
   remove rc=0
=== 7: LVM and qubesd afterwards
   lvmdevices --check rc=0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   LVM lines in the journal of qubesd since the start: 0
NORMAL USE DONE 2026-12-14T20:11:24Z

### patched-stage-5-cases.txt
=== 3: this change again, on the file it has just written
clean-log: 91 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   lines that mention global_filter in the output of that run: 0

=== 4: this change on an empty devices file
   devices file emptied
clean-log: 91 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ

=== 5: a second LUKS volume group exists when the import runs
     Physical volume "/dev/mapper/second-luks" successfully created.
     Volume group "second_vg" successfully created
     WARNING: Logical volume second_vg/data not zeroed.
     Logical volume "data" created.
   devices file removed
clean-log: 91 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 2 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-01b452c8de9444b2b07babf205b973a1-second-luks PVID=PijTNnmeZu6f6oJwRqPR4VBUmqaFjJSL
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ

=== 6: a volume group on a device the R4.2 default rejects (a plain loop device)
     Physical volume "/dev/loop10" successfully created.
     Volume group "plain_vg" successfully created
     WARNING: Logical volume plain_vg/data not zeroed.
     Logical volume "data" created.
--- 6a: no global_filter in lvm.conf
   devices file removed
clean-log: 91 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 2 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-01b452c8de9444b2b07babf205b973a1-second-luks PVID=PijTNnmeZu6f6oJwRqPR4VBUmqaFjJSL
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
--- 6b: lvm.conf sets a global_filter that accepts LUKS devices and that loop device
   lvm.conf now has: 	global_filter=["a|^/dev/disk/by-id/dm-uuid-CRYPT-LUKS[12]-|","a|^/dev/loop10$|","r|.*|"]
   devices file removed
clean-log: 93 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 3 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-01b452c8de9444b2b07babf205b973a1-second-luks PVID=PijTNnmeZu6f6oJwRqPR4VBUmqaFjJSL
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/root/t/plain.img PVID=HDtkqufTMoqM2RRDCihkzddsRX5Upy28
   lvm.conf put back: global_filter set: 0
     Volume group "plain_vg" successfully removed
     Labels on physical volume "/dev/loop10" successfully wiped.
     Volume group "second_vg" successfully removed
     Labels on physical volume "/dev/mapper/second-luks" successfully wiped.

=== end state
   devices file removed
clean-log: 91 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   lvmdevices --check rc=0
     PV                                                    VG        
     /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0
STAGE 5 CASES DONE 2026-12-14T20:21:13Z
```

</details>

<details><summary>No LVM in dom0 (R4.2.4 on Btrfs, upgraded the same way): the official stage 5 adds the volumes of two running qubes, this change adds none</summary>

```
### btrfs-official-stages-4-6.txt: between stage 4 and stage 5
## pvs as dom0 uses LVM now
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  PV          VG          PV UUID                               
  /dev/loop10 qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
  /dev/loop17 qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
## vgs as dom0 uses LVM now
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  VG          VG UUID                                #PV #LV
  qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1   1
  qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1   1
## pvs with no devices file and an accept-all filter (every PV dom0 could scan)
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  PV          VG          PV UUID                               
  /dev/loop10 qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
  /dev/loop17 qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
[...]
---> (STAGE 5) Creating LVM devices cache
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  Cannot update volume group qube_netvg with duplicate PV devices.
  Failed to write device ids in VG metadata.
  Added 2 devices to devices file.
---> (STAGE 5) Updating PCI device IDs
[...]
## /etc/lvm/devices
total 4
drwx------ 1 root root  40 Dec 14 22:47 .
drwxr-xr-x 1 root root 136 Dec 14 21:58 ..
drwx------ 1 root root  70 Dec 14 22:47 backup
-rw------- 1 root root 423 Dec 14 22:47 system.devices
# LVM uses devices listed in this file.
# Created by LVM command vgimportdevices pid 3636 at Mon Dec 14 22:47:00 2026
# HASH=2876838074
HOSTNAME=dom0
VERSION=1.1.1
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile-dirty.img DEVNAME=/dev/loop17 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/sys-net/volatile-dirty.img DEVNAME=/dev/loop10 PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa

### btrfs-official-after-reboot.txt: after a reboot
## /etc/lvm/devices
total 4
drwx------ 1 root root  40 Dec 14 22:50 .
drwxr-xr-x 1 root root 136 Dec 14 21:58 ..
drwx------ 1 root root 210 Dec 14 22:50 backup
-rw------- 1 root root 411 Dec 14 22:50 system.devices
# LVM uses devices listed in this file.
# Created by LVM command pvs pid 2656 at Mon Dec 14 22:50:43 2026
# HASH=3613159118
HOSTNAME=dom0
VERSION=1.1.3
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile-dirty.img DEVNAME=/dev/loop17 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/sys-net/volatile-dirty.img DEVNAME=/dev/loop10 PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
## pvs as dom0 uses LVM now
  PV          VG          PV UUID                               
  /dev/loop10 qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
  /dev/loop17 qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
## vgs as dom0 uses LVM now
  VG          VG UUID                                #PV #LV
  qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1   1
  qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1   1

### btrfs-patched-stages-4-6.txt: between stage 4 and stage 5
## pvs as dom0 uses LVM now
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  PV          VG          PV UUID                               
  /dev/loop10 qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
  /dev/loop18 qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
## vgs as dom0 uses LVM now
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  VG          VG UUID                                #PV #LV
  qube_netvg  gq0qZI-HHB9-5NvA-kq33-lAEt-pvMS-AsiMAc   1   1
  qube_workvg ZdtZaw-AJ6X-f3c7-kvTc-YdKi-rGhw-aXSjuV   1   1
## pvs with no devices file and an accept-all filter (every PV dom0 could scan)
  WARNING: Not using device /dev/loop14 for PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa.
  WARNING: PV i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa prefers device /dev/loop10 because device was seen first.
  PV          VG          PV UUID                               
  /dev/loop10 qube_netvg  i8BFRG-JF0p-FCLb-wfA3-Q5MK-6kRG-utjGwa
  /dev/loop18 qube_workvg nu4oCu-MreR-OFOB-VVMF-eRdZ-PMQX-4299vf
[...]
---> (STAGE 5) Creating LVM devices cache
  HOSTNAME=dom0: add
  Updated devices file to version 1.1.1
---> (STAGE 5) Updating PCI device IDs
[...]
## /etc/lvm/devices
total 4
drwx------ 1 root root  40 Dec 14 22:47 .
drwxr-xr-x 1 root root 136 Dec 14 21:58 ..
drwx------ 1 root root  70 Dec 14 22:47 backup
-rw------- 1 root root 159 Dec 14 22:47 system.devices
# LVM uses devices listed in this file.
# Created by LVM command lvmdevices pid 3587 at Mon Dec 14 22:47:25 2026
# HASH=1890461836
HOSTNAME=dom0
VERSION=1.1.1

### btrfs-patched-after-reboot.txt: after a reboot
## /etc/lvm/devices
total 4
drwx------ 1 root root  40 Dec 14 22:47 .
drwxr-xr-x 1 root root 136 Dec 14 21:58 ..
drwx------ 1 root root  70 Dec 14 22:47 backup
-rw------- 1 root root 159 Dec 14 22:47 system.devices
# LVM uses devices listed in this file.
# Created by LVM command lvmdevices pid 3587 at Mon Dec 14 22:47:25 2026
# HASH=1890461836
HOSTNAME=dom0
VERSION=1.1.1
## pvs as dom0 uses LVM now
## vgs as dom0 uses LVM now
```

</details>

<details><summary>On a system the official package already upgraded, this change keeps the two entries; how to check for them and remove them</summary>

```
### official-then-this-change.txt
## limit start=2026-12-14T19:50:25Z host=dom0 boot_id=383bb771-ef45-46ce-a12d-69631aee9313
devices file after the official upgrade:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
qubes-dist-upgrade-4.2.5-1.fc41       ########################################
qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch
=== the patched package, stage 5 again
clean-log: 91 lines kept, 0 progress lines dropped
   | ---> (STAGE 5) Creating LVM devices cache
   |   Added 1 devices to devices file.
   | ---> (STAGE 5) Updating PCI device IDs
   --finalize exit status: 0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
   IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
=== the check and the removal that the description gives
$ grep -E "@crypt|IDTYPE=loop_file" /etc/lvm/devices/system.devices
IDTYPE=crypt_uuid IDNAME=CRYPT-PLAIN-qubes_dom0-vm--sys--net--volatile@crypt DEVNAME=/dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt PVID=i8BFRGJF0pFCLbwfA3Q5MK6kRGutjGwa
IDTYPE=loop_file IDNAME=/var/lib/qubes/appvms/work/volatile.img DEVNAME=/dev/loop6 PVID=nu4oCuMreROFOBVVMFeRdZPMQX4299vf
$ lvmdevices --deldev /dev/mapper/qubes_dom0-vm--sys--net--volatile@crypt
   rc=0
$ lvmdevices --deldev /dev/loop6
   rc=0
devices file:
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-885b4913d70d49dc8525e29fda3865a5-luks-885b4913-d70d-49dc-8525-e29fda3865a5 PVID=T4yurGAZE7V79ryBE9Nr2Bw9ZiCH2kHJ
  PV                                                    VG        
  /dev/mapper/luks-885b4913-d70d-49dc-8525-e29fda3865a5 qubes_dom0
LIMIT DONE 2026-12-14T19:50:46Z
```

</details>

<details><summary>Package build and lint: same package apart from the changed script, same shellcheck findings as main</summary>

```
### package-build.txt
## where: host=build-host boot_id=e8ad5338-df7d-4ce8-b79d-67546ebeb636 date=2026-12-14T17:04:36Z
base=2e5077735aaba6dd9bdceba331f6406ff14805f5 head=2826c7a0256a9d01c977a78ab26cdc0acd8659a8 tree=d307e4e6be6561c3fb69ec0aad12f11683dbfa6b
MASTER_KEY_FPR_OK 427F11FD0FAA4B080123F01CDDFA1A3E36879494
pub   rsa4096 2022-10-04 [SC]
uid           [  full  ] Qubes OS Release 4.2 Signing Key
sig!3        E022E58F8E34D89F 2022-10-04  [self-signature]
sig!         DDFA1A3E36879494 2023-06-03  Qubes Master Signing Key
pub   rsa4096 2024-04-10 [SC]
uid           [  full  ] Qubes OS Release 4.3 Signing Key
sig!3        1C3D9B627F3FADA4 2024-04-10  [self-signature]
sig!         DDFA1A3E36879494 2024-04-16  Qubes Master Signing Key
total 56
drwxr-xr-x 2 root root  4096 Dec 14 15:56 .
drwxr-xr-x 7 root root  4096 Dec 14 17:04 ..
-rw-r--r-- 1 root root 23055 Dec 14 15:56 qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm
-rw-r--r-- 1 root root 23183 Dec 14 15:56 qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm
## container: Fedora release 41 (Forty One) FC=41
rpm-build-4.20.1-1.fc41.x86_64 ShellCheck-0.10.0-3.fc41.x86_64
/work/official/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm: digests signatures OK
rpmbuild 1.0.main.fc41: ok, warning lines: 2
rpmbuild 1.1.pr26.fc41: ok, warning lines: 2
--- official fc41 package against the rebuild of main (same procedure as the patched build):
identical payload
--- official fc41 package against the patched build:
Files usr/lib/qubes/qubes-dist-upgrade-r4.3.sh and usr/lib/qubes/qubes-dist-upgrade-r4.3.sh differ
--- the differing file:
[...]
--- file list and requires:
same file list
same requires
--- bash -n and shellcheck on the packaged r4.3 script:
bash -n ok
shellcheck -S warning findings: official=2 patched=2
shellcheck -S style findings: official=5 patched=5
official: 34add1372ba46aaf9aff555c105b614d7f2d3c7583671db454119f7f203cfcb9  usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
patched:  6ce54ecadf599d94488f3f2001c19248146ea3d4766d20d976aeb8928058a3d3  usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
## container: Fedora release 37 (Thirty Seven) FC=37
rpm-build-4.18.2-1.fc37.x86_64 ShellCheck-0.8.0-3.fc37.x86_64
/work/official/qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm: digests signatures OK
rpmbuild 1.0.main.fc37: ok, warning lines: 2
rpmbuild 1.1.pr26.fc37: ok, warning lines: 2
--- official fc37 package against the rebuild of main (same procedure as the patched build):
identical payload
--- official fc37 package against the patched build:
Files usr/lib/qubes/qubes-dist-upgrade-r4.3.sh and usr/lib/qubes/qubes-dist-upgrade-r4.3.sh differ
--- the differing file:
[...]
--- file list and requires:
same file list
same requires
--- bash -n and shellcheck on the packaged r4.3 script:
bash -n ok
shellcheck -S warning findings: official=2 patched=2
shellcheck -S style findings: official=5 patched=5
official: 34add1372ba46aaf9aff555c105b614d7f2d3c7583671db454119f7f203cfcb9  usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
patched:  6ce54ecadf599d94488f3f2001c19248146ea3d4766d20d976aeb8928058a3d3  usr/lib/qubes/qubes-dist-upgrade-r4.3.sh
### built
total 88
drwxr-xr-x 2 root root  4096 Dec 14 15:57 .
drwxr-xr-x 7 root root  4096 Dec 14 17:04 ..
-rw-r--r-- 1 root root 17725 Dec 14 17:05 qubes-dist-upgrade-4.2.5-1.0.main.fc37.noarch.rpm
-rw-r--r-- 1 root root 17852 Dec 14 17:04 qubes-dist-upgrade-4.2.5-1.0.main.fc41.noarch.rpm
-rw-r--r-- 1 root root 18033 Dec 14 17:05 qubes-dist-upgrade-4.2.5-1.1.pr26.fc37.noarch.rpm
-rw-r--r-- 1 root root 18161 Dec 14 17:04 qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch.rpm
dcb7c3ee6d2e3e9891824a0979c150f2b5dd0b814878b616b0736810198acd9d  /work/build/out/qubes-dist-upgrade-4.2.5-1.0.main.fc37.noarch.rpm
a357df87779cad5a67a3a70960237c56a556400bd8d2fef1ab1ef1c8118fe3ae  /work/build/out/qubes-dist-upgrade-4.2.5-1.0.main.fc41.noarch.rpm
d67038482a65cb5138105e78487e62a427b25c4b024ef4f7e6d4d67a442b778c  /work/build/out/qubes-dist-upgrade-4.2.5-1.1.pr26.fc37.noarch.rpm
e9eb2e580a46be07c5cedce0e9dea76641138c3106702f408616f9520c2875d4  /work/build/out/qubes-dist-upgrade-4.2.5-1.1.pr26.fc41.noarch.rpm
241e61bc6255eadc01596587ba81819b1a97a0c59610fa2304de4d5abe8da6aa  /work/build/official/qubes-dist-upgrade-4.2.5-1.fc37.noarch.rpm
b20ac919747d712c9a44acbd581fea9db98f905c09a40d36f9830299ad747c5d  /work/build/official/qubes-dist-upgrade-4.2.5-1.fc41.noarch.rpm
BUILD_DONE
BUILD_EXIT=0

### shellcheck.txt
## 2026-12-14T23:12:34Z host=build-host shellcheck version: 0.9.0
## command of the repository guide: shellcheck qubes-dist-upgrade.sh scripts/*.sh
## branch 6974a16 tree d307e4e6be6561c3fb69ec0aad12f11683dbfa6b
exit status 1  findings: 8
## main 2e50777 tree 47a368be5d9cf127a2f96c89bd5b3fe41fa9ef1b
exit status 1  findings: 8
## findings on main
scripts/qubes-dist-upgrade-r4.2.sh:310:31: note: Double quote to prevent globbing and word splitting. [SC2086]
scripts/qubes-dist-upgrade-r4.2.sh:389:23: warning: Use "${array[@]}" (with quotes) to prevent whitespace problems. [SC2048]
scripts/qubes-dist-upgrade-r4.2.sh:445:21: warning: Use "${array[@]}" (with quotes) to prevent whitespace problems. [SC2048]
scripts/qubes-dist-upgrade-r4.3.sh:379:31: note: Double quote to prevent globbing and word splitting. [SC2086]
scripts/qubes-dist-upgrade-r4.3.sh:409:27: note: Double quote to prevent globbing and word splitting. [SC2086]
scripts/qubes-dist-upgrade-r4.3.sh:446:38: note: Double quote to prevent globbing and word splitting. [SC2086]
scripts/qubes-dist-upgrade-r4.3.sh:485:23: warning: Use "${array[@]}" (with quotes) to prevent whitespace problems. [SC2048]
scripts/qubes-dist-upgrade-r4.3.sh:553:23: warning: Use "${array[@]}" (with quotes) to prevent whitespace problems. [SC2048]
## findings on the branch
scripts/qubes-dist-upgrade-r4.2.sh:310:31: note: Double quote to prevent globbing and word splitting. [SC2086]
scripts/qubes-dist-upgrade-r4.2.sh:389:23: warning: Use "${array[@]}" (with quotes) to prevent whitespace problems. [SC2048]
scripts/qubes-dist-upgrade-r4.2.sh:445:21: warning: Use "${array[@]}" (with quotes) to prevent whitespace problems. [SC2048]
scripts/qubes-dist-upgrade-r4.3.sh:379:31: note: Double quote to prevent globbing and word splitting. [SC2086]
scripts/qubes-dist-upgrade-r4.3.sh:409:27: note: Double quote to prevent globbing and word splitting. [SC2086]
scripts/qubes-dist-upgrade-r4.3.sh:446:38: note: Double quote to prevent globbing and word splitting. [SC2086]
scripts/qubes-dist-upgrade-r4.3.sh:485:23: warning: Use "${array[@]}" (with quotes) to prevent whitespace problems. [SC2048]
scripts/qubes-dist-upgrade-r4.3.sh:553:23: warning: Use "${array[@]}" (with quotes) to prevent whitespace problems. [SC2048]
## the two lists without line and column numbers
identical: the change adds no finding
## bash -n
ok qubes-dist-upgrade.sh
ok scripts/qubes-dist-upgrade-r4.2.sh
ok scripts/qubes-dist-upgrade-r4.3.sh
ok scripts/qubes-dist-upgrade-r4.3-vm.sh
ok scripts/upgrade-template-standalone.sh
```

</details>
