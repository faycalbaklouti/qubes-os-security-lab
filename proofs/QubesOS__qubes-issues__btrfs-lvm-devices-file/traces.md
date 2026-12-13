<details><summary>Arm 1 (clean hints/extend/create/start failure and recovery) and blkid check</summary>

```
## TAG=VB-03B-CLEANUP-CHECKS date=2026-12-13T17:20:39Z host=dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c
=== 0. Check losetup -l -n behavior on an unbound loop ===
bound: /dev/loop0     0     0 0 0 /tmp/ver-lo-test.img 0  512 (lines=1)
detached stdout: [/dev/loop0     0     0 1 0 /tmp/ver-lo-test.img 0  512] rc=0 lines=1
current qvm-block:
dom0:loop0  Block_Storage: hosted by dom0 deleted  
current losetup -l:
=== 1. EXP-U25-03 ARM 1 clean verification (start, extend 2560M, create, recovery) ===
WROTE_GUESTVG
  Physical volume "/dev/mapper/ver-sec2-luks" successfully created.
  Not creating system devices file due to existing VGs.
ls: cannot access '/etc/lvm/devices/system.devices': No such file or directory
  Not creating system devices file due to existing VGs.
  Volume group "ver_secpool" successfully created
  Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
  Logical volume "poolhd0" created.
baseline lvmq start OK
lvmq state after stop: e2e-u25v-lvmq|Halted
-- guest writes colliding ver_secpool VG --
WROTE_SECPOOL
-- /run/lvm/hints before start --
# Created by lvcreate pid 26061 Sun Dec 13 17:21:40 2026
hints_version: 2.1
global_filter:a|.*|
filter:a|.*|
scan_lvs:0
devices_file:.
scan:/dev/mapper/ver-sec2-luks pvid:DuYfkUZf8BLtsmgr2GA8fjAjQFsRp79P devn:252:2 vg:ver_secpool
scan:/dev/loop2 pvid:wQdMHD53hSiCxZsva3SwXjwJ8xhEzPwh devn:7:2 vg:ver_guestvg
devs_hash: 4271374197 13
-- try 1: qvm-start while /run/lvm/hints may be warm --
ARM1_TRY1 start rc=0
-- /run/lvm/hints after try 1 --
# Created empty by lvs pid 26741 Sun Dec 13 17:22:34 2026
# info: duplicate_vgnames
-- try 2: qvm-start again --
Error:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
ARM1_TRY2 start rc=1
-- try qvm-volume extend 2560MiB (2684354560B, multiple of 512) --
Error:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
ARM1 extend rc=1
-- try qvm-create --
app: Error creating VM:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
ARM1 create rc=1
-- try qvm-start after hints invalidated by create --
Error:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and 9fhDlm-rhcK-21mm-S2PX-tn1H-b6sg-TBa7e9.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
ARM1_POST_CREATE start rc=1
-- stop colliding guest -> recovery check --
ARM1 recovery start rc=0
RECOVERY_QREXEC_OK
=== 2. EXP-U25-04 FIXED CHECK (strip [/root], test blkid cache + forged dom0 Btrfs UUID + dracut) ===
dom0 root dev: /dev/mapper/luks-01e76a43-5be7-4527-b3fe-6f36fd0d9517
dom0 root UUID: 3a8c8924-978a-4a62-ba96-ec10d5b4dd93
-- have guest create a Btrfs filesystem with dom0's EXACT root UUID on /dev/xvdc --
FORGED_BTRFS_UUID_OK
-- running qube loops --
/dev/loop1 /var/lib/qubes/appvms/e2e-u25v-bvol/private-dirty.img
/dev/loop2 /var/lib/qubes/appvms/e2e-u25v-bvol/volatile-dirty.img
/dev/loop0 /var/lib/qubes/appvms/e2e-u25v-bvol/root-dirty.img
-- run blkid (default scan, as dracut/libblkid calls without -p) --
/dev/loop1: UUID="e19c9a22-b6ae-433d-9a95-d4ac2f9bb2f7" BLOCK_SIZE="4096" TYPE="ext4"
/dev/mapper/luks-42170fb9-7a98-44f4-92be-f025370d8e15: UUID="db6136d7-7b13-47e3-83b6-7a5fcf770057" TYPE="swap"
/dev/loop4: UUID="76ab34a7-a5e7-416d-9c1f-0a90c01682f1" TYPE="crypto_LUKS"
/dev/loop2: UUID="3a8c8924-978a-4a62-ba96-ec10d5b4dd93" UUID_SUB="a265cf9f-c66f-4f64-8f30-612161dc03b1" BLOCK_SIZE="4096" TYPE="btrfs"
/dev/mapper/ver-sec2-luks: UUID="DuYfkU-Zf8B-Ltsm-gr2G-A8fj-AjQF-sRp79P" TYPE="LVM2_member"
/dev/loop0: PTUUID="f4796a2a-e377-45bd-b539-d6d49e569055" PTTYPE="gpt"
/dev/mapper/luks-01e76a43-5be7-4527-b3fe-6f36fd0d9517: LABEL="qubes_dom0" UUID="3a8c8924-978a-4a62-ba96-ec10d5b4dd93" UUID_SUB="27a0958a-a913-44f7-8ce2-4615f706bdee" BLOCK_SIZE="4096" TYPE="btrfs"
/dev/loop3: UUID="ed07c50a-93b0-4020-9a2b-f5effbcb763e" SEC_TYPE="ext2" BLOCK_SIZE="4096" TYPE="ext3"
-- /run/blkid/blkid.tab contents for loop & luks --
<device DEVNO="0x0701" TIME="1797182775.69436" UUID="e19c9a22-b6ae-433d-9a95-d4ac2f9bb2f7" BLOCK_SIZE="4096" TYPE="ext4">/dev/loop1</device>
<device DEVNO="0xfc01" TIME="1797182775.72701" PRI="45" UUID="db6136d7-7b13-47e3-83b6-7a5fcf770057" TYPE="swap">/dev/mapper/luks-42170fb9-7a98-44f4-92be-f025370d8e15</device>
<device DEVNO="0x0704" TIME="1797182775.94202" UUID="76ab34a7-a5e7-416d-9c1f-0a90c01682f1" TYPE="crypto_LUKS">/dev/loop4</device>
<device DEVNO="0x0702" TIME="1797182775.99761" UUID="3a8c8924-978a-4a62-ba96-ec10d5b4dd93" UUID_SUB="a265cf9f-c66f-4f64-8f30-612161dc03b1" BLOCK_SIZE="4096" TYPE="btrfs">/dev/loop2</device>
<device DEVNO="0xfc02" TIME="1797182775.101542" PRI="40" UUID="DuYfkU-Zf8B-Ltsm-gr2G-A8fj-AjQF-sRp79P" TYPE="LVM2_member">/dev/mapper/ver-sec2-luks</device>
<device DEVNO="0xfc00" TIME="1797182775.110467" PRI="45" LABEL="qubes_dom0" UUID="3a8c8924-978a-4a62-ba96-ec10d5b4dd93" UUID_SUB="27a0958a-a913-44f7-8ce2-4615f706bdee" BLOCK_SIZE="4096" TYPE="btrfs">/dev/mapper/luks-01e76a43-5be7-4527-b3fe-6f36fd0d9517</device>
<device DEVNO="0x0703" TIME="1797182775.128927" UUID="ed07c50a-93b0-4020-9a2b-f5effbcb763e" SEC_TYPE="ext2" BLOCK_SIZE="4096" TYPE="ext3">/dev/loop3</device>
-- check UUID resolution with colliding guest UUID present --
blkid -U: /dev/mapper/luks-01e76a43-5be7-4527-b3fe-6f36fd0d9517
findfs: /dev/mapper/luks-01e76a43-5be7-4527-b3fe-6f36fd0d9517
by-uuid symlink: lrwxrwxrwx 1 root root 10 Dec 13 15:38 /dev/disk/by-uuid/3a8c8924-978a-4a62-ba96-ec10d5b4dd93 -> ../../dm-0
-- check udev properties on the colliding guest loop --
udev /dev/loop2: 
-- check btrfs filesystem show in dom0 --
Label: 'qubes_dom0'  uuid: 3a8c8924-978a-4a62-ba96-ec10d5b4dd93
	Total devices 1 FS bytes used 11.29GiB
	devid    1 size 111.25GiB used 18.02GiB path /dev/mapper/luks-01e76a43-5be7-4527-b3fe-6f36fd0d9517
=== Cleanup VB-03B ===
  Logical volume "poolhd0" successfully removed.
  Volume group "ver_secpool" successfully removed
  Labels on physical volume "/dev/mapper/ver-sec2-luks" successfully wiped.
VB-03B DONE 2026-12-13T17:26:22Z
```
</details>

<details><summary>Control B, Arm 2 (lvmdevices --refresh --update + vgextend), and Arm 3 (revert)</summary>

```
## TAG=VB-03-V2-BTRFS-LVM-AND-BLKID date=2026-12-13T17:00:28Z host=dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c
Qubes release 4.3.2 (R4.3)
6.18.51-1.qubes.fc41.x86_64
lvm2-2.03.25-4.fc41.x86_64
qubes-core-dom0-4.3.51-1.fc41.noarch
dracut-103-4.fc41.x86_64
util-linux-2.40.4-1.fc41.x86_64
============================================================
=== EXP-U25-03 ARM 1: BASELINE (fresh Btrfs, no system.devices) ===
============================================================
total 4
drwx------ 1 root root  12 Dec 13 16:41 .
drwxr-xr-x 1 root root 106 Dec 13 15:29 ..
drwx------ 1 root root  70 Dec 13 16:41 backup
GUEST_WROTE_OK
-- dom0 pvs --nohints (before secondary pool) --
  PV         VG          PV UUID                               
  /dev/loop2 ver_guestvg wQdMHD-53hS-iCxZ-sva3-SwXj-wJ8x-hEzPwh
-- secondary storage setup per docs (pvcreate/vgcreate/lvcreate -T) while guest VG visible --
  Physical volume "/dev/mapper/ver-sec-luks" successfully created.
  Not creating system devices file due to existing VGs.
devices file after pvcreate: ls: cannot access '/etc/lvm/devices/system.devices': No such file or directory
  Not creating system devices file due to existing VGs.
  Volume group "ver_secpool" successfully created
  Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
  Logical volume "poolhd0" created.
start lvmq before colliding VG: rc=0
-- guest writes colliding VG named ver_secpool onto its own /dev/xvdc --
GUEST_WROTE_OK
-- dom0 pvs/vgs now --
  WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and jsDr02-JJeq-dEfw-weV6-xIuk-okMy-Wt5409.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  PV                       VG          VG UUID                               
  /dev/loop2               ver_secpool 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI
  /dev/mapper/ver-sec-luks ver_secpool jsDr02-JJeq-dEfw-weV6-xIuk-okMy-Wt5409
  WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and jsDr02-JJeq-dEfw-weV6-xIuk-okMy-Wt5409.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  VG          #PV #LV #SN Attr   VSize  VFree  
  ver_secpool   1   1   0 wz--n- 60.00m  52.00m
  ver_secpool   1   3   0 wz--n-  3.98g 612.00m
-- try qvm-start, qvm-create, qvm-volume extend on secondary pool --
ARM1 start rc=0
app: Error creating VM:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and jsDr02-JJeq-dEfw-weV6-xIuk-okMy-Wt5409.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
ARM1 create rc=1
Error:   Size is not a multiple of 512. Try using 2499999744 or 2500000256.
  Invalid argument for --size: 2500000000B
  Error during parsing of command line.
ARM1 extend rc=1
-- stop guest (volatile discarded) -> secondary pool recovers --
Error: domain e2e-u25v-lvmq is already running
ARM1 start after guest stopped rc=1
  Logical volume "poolhd0" successfully removed.
  Volume group "ver_secpool" successfully removed
  Labels on physical volume "/dev/mapper/ver-sec-luks" successfully wiped.
============================================================
=== EXP-U25-03 CONTROL B: no guest VG at pvcreate time ===
============================================================
  Physical volume "/dev/mapper/ver-sec-luks" successfully created.
  Creating devices file /etc/lvm/devices/system.devices
# LVM uses devices listed in this file.
# Created by LVM command pvcreate pid 22925 at Sun Dec 13 17:09:13 2026
# HASH=1849795951
HOSTNAME=dom0
VERSION=1.1.1
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-133853ebb79b4b6eafa7cbfb8f3a2ff3-ver-sec-luks DEVNAME=/dev/mapper/ver-sec-luks PVID=s27eTHscxhRpUgPDSbWwJIH4EoAYUZls
  Labels on physical volume "/dev/mapper/ver-sec-luks" successfully wiped.
============================================================
=== EXP-U25-03 ARM 2: FIXED (empty system.devices pre-created at install) ===
============================================================
-- check A: empty file via touch --
  HOSTNAME=dom0: add
  Updates needed for devices file.
touch lvmdevices --check rc=5
-- check B: empty file via lvmdevices --refresh --update --
  HOSTNAME=dom0: add
  Updated devices file to version 1.1.1
lvmdevices --refresh --update rc=0
# LVM uses devices listed in this file.
# Created by LVM command lvmdevices pid 22971 at Sun Dec 13 17:09:14 2026
# HASH=1890461836
HOSTNAME=dom0
VERSION=1.1.1
lvmdevices --check rc=0
GUEST_WROTE_OK
-- dom0 pvs with empty system.devices while guest VG present --
-- secondary pool setup while guest VG present --
  Physical volume "/dev/mapper/ver-sec-luks" successfully created.
  Volume group "ver_secpool" successfully created
  Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
  Logical volume "poolhd0" created.
-- /etc/lvm/devices/system.devices after setup --
# LVM uses devices listed in this file.
# Created by LVM command vgcreate pid 23121 at Sun Dec 13 17:10:45 2026
# HASH=3947385836
HOSTNAME=dom0
VERSION=1.1.3
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-133853ebb79b4b6eafa7cbfb8f3a2ff3-ver-sec-luks DEVNAME=/dev/mapper/ver-sec-luks PVID=DQF3IkeBFhZVY7Dn5GYWGS7bbxWg8cWg
-- guest writes colliding VG named ver_secpool --
GUEST_WROTE_OK
-- dom0 pvs/vgs now --
  PV                       VG          VG UUID                               
  /dev/mapper/ver-sec-luks ver_secpool tRlQFg-49Q0-99ld-eI97-NcT2-9D7A-JYQFIZ
  VG          #PV #LV #SN Attr   VSize VFree  
  ver_secpool   1   2   0 wz--n- 3.98g 612.00m
-- qvm-start, qvm-create, qvm-remove on secondary pool while colliding guest VG active --
ARM2 start rc=0
ARM2_LVMQ_OK
ARM2 create rc=0
ARM2 remove rc=0
-- MUST-KEEP-WORKING: extend secondary VG with a second LUKS PV --
  Physical volume "/dev/mapper/ver-sec-luks2" successfully created.
  Volume group "ver_secpool" successfully extended
-- system.devices after vgextend --
# LVM uses devices listed in this file.
# Created by LVM command vgextend pid 24243 at Sun Dec 13 17:13:43 2026
# HASH=863805356
HOSTNAME=dom0
VERSION=1.1.5
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-133853ebb79b4b6eafa7cbfb8f3a2ff3-ver-sec-luks DEVNAME=/dev/mapper/ver-sec-luks PVID=DQF3IkeBFhZVY7Dn5GYWGS7bbxWg8cWg
IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-0cecc1705f3e4e9ca9b65df91f4e7c57-ver-sec-luks2 DEVNAME=/dev/mapper/ver-sec-luks2 PVID=xgvshbl0zKE4NHwWCiPiQu4BZa9G8DIN
lvmdevices --check after vgextend rc=0
  Removed "/dev/mapper/ver-sec-luks2" from volume group "ver_secpool"
  Labels on physical volume "/dev/mapper/ver-sec-luks2" successfully wiped.
============================================================
=== EXP-U25-03 ARM 3: REVERTED (remove system.devices -> fails again) ===
============================================================
-- colliding guest VG still active in e2e-u25v-bvol --
  WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and tRlQFg-49Q0-99ld-eI97-NcT2-9D7A-JYQFIZ.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  PV                       VG          VG UUID                               
  /dev/loop2               ver_secpool 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI
  /dev/mapper/ver-sec-luks ver_secpool tRlQFg-49Q0-99ld-eI97-NcT2-9D7A-JYQFIZ
Error:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and tRlQFg-49Q0-99ld-eI97-NcT2-9D7A-JYQFIZ.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
ARM3 start rc=1
app: Error creating VM:   WARNING: VG name ver_secpool is used by VGs 681gVJ-nuVY-ZgrF-rzvr-arJ6-WgYC-rMHVCI and tRlQFg-49Q0-99ld-eI97-NcT2-9D7A-JYQFIZ.
  Fix duplicate VG names with vgrename uuid, a device filter, or system IDs.
  Multiple VGs found with the same name: skipping ver_secpool
  Use VG uuid in place of the VG name.
ARM3 create rc=1
============================================================
=== EXP-U25-04 CHECK: dracut-style blkid opens running qube loops ===
============================================================
dom0 root dev: /dev/mapper/luks-01e76a43-5be7-4527-b3fe-6f36fd0d9517[/root]
dom0 root UUID: 
-- running qube loop devices --
/dev/loop1 /var/lib/qubes/appvms/e2e-u25v-bvol/private-dirty.img
/dev/loop2 /var/lib/qubes/appvms/e2e-u25v-bvol/volatile-dirty.img
/dev/loop0 /var/lib/qubes/appvms/e2e-u25v-bvol/root-dirty.img
-- blkid.tab before --
ls: cannot access '/run/blkid/blkid.tab': No such file or directory
ls: cannot access '/etc/blkid/blkid.tab': No such file or directory
-- blkid.tab after dracut-style blkid -u filesystem -o export -- /dev/mapper/luks-01e76a43-5be7-4527-b3fe-6f36fd0d9517[/root] --
-- check UUID lookup integrity --
findfs: unable to resolve 'UUID='
=== Cleanup VB-03-V2 ===
  Logical volume "poolhd0" successfully removed.
  Volume group "ver_secpool" successfully removed
  Labels on physical volume "/dev/mapper/ver-sec-luks" successfully wiped.
VB-03-V2 DONE 2026-12-13T17:13:51Z
```
</details>
