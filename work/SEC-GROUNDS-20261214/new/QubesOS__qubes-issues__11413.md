### Qubes OS release

Qubes OS 4.3.2, fresh install from the official ISO with the Btrfs layout

### Brief summary

R4.3 keeps dom0's LVM away from disks that qubes write with the LVM devices file (#9421). The installer fills that file with the devices where LVM is used, so a Btrfs install has none. When the user later adds an LVM thin pool on a second disk, `pvcreate` creates the file only if it sees no volume group at that moment. If it sees one, the system stays without the file, and a qube on the Btrfs pool can then block the new pool by writing a volume group with the same name onto its own volume.

That lets a compromised qube stop dom0 from using the user's new pool: while it runs, qubes in that pool don't start and can't be created or resized. Keeping LVM metadata that qubes write away from dom0's LVM is what the devices file is for (setup (a) of [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt)). The nested 4.3.2 lab run below shows only this denial of service, no access to other qubes' data.

### Steps to reproduce

1. Install 4.3.2 with Btrfs. `/etc/lvm/devices/` has no `system.devices`.
2. In a running qube, as root, write an LVM header with a volume group onto `/dev/xvdc`. I copied 2 MiB of a header made elsewhere with `pvcreate` and `vgcreate`. `sudo pvs` in dom0 now lists that qube's loop device.
3. Add a second disk as in the secondary-storage guide: `cryptsetup luksFormat`, `cryptsetup open`, `pvcreate`, `vgcreate`, `lvcreate -T`, `qvm-pool add … lvm_thin`. `pvcreate` prints `Not creating system devices file due to existing VGs.`
4. Create a qube in the new pool, start it and shut it down. That works.
5. In the qube from step 2, write a header with a volume group named like the one from step 3. Start the qube from step 4, shut it down and start it again, or create another qube in that pool.

### Expected behavior

dom0's LVM ignores disks that qubes control, as it does on an LVM install, and qubes in the second pool start.

### Actual behavior

`Multiple VGs found with the same name: skipping <vg>`. Qubes in the second pool don't start and can't be created or resized until the other qube stops.

### Additional information

Step 2 is not needed if some attached disk already carries a volume group during step 3: the file is not created then either, and step 5 has the same effect. If no volume group is visible, `pvcreate` creates the file with only the new PV.

`sudo lvmdevices --adddev /dev/mapper/luks-<uuid>` next to `pvcreate` prevents it, in either order, and the same command repairs a system that already has the pool.

`qubes-dist-upgrade` already covers this case for upgraded systems: without volume groups, stage 5 runs `lvmdevices --refresh --update`, which leaves an empty devices file. A fresh Btrfs install has no such step. Doing the same at install time would close the gap. I have not built or tested an installer change, only the resulting state. When stage 5 does find volume groups, it also imports a running qube's volume that carries one; QubesOS/qubes-dist-upgrade#26 fixes that.

This is setup (a) of [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) on a fresh install. What is shown is the blocked pool. No access to other qubes' data was shown.

Tested in a nested lab on the 4.3.2 ISO state, lvm2 2.03.25-4.fc41. Full record: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/670b1371eb5669b50d7fdd4b291d1766f0369d12/proofs/QubesOS__qubes-issues__btrfs-lvm-devices-file/README.md

<details><summary>A qube shows a volume group during pvcreate, then one named like the user's</summary>

```
=== 1. ARM 1 clean verification (start, extend 2560M, create, recovery) ===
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
```
</details>

<details><summary>No volume group visible; an empty devices file made first; the file removed again</summary>

```
=== CONTROL B: no guest VG at pvcreate time ===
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
=== ARM 2: FIXED (empty system.devices pre-created at install) ===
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
=== ARM 3: REVERTED (remove system.devices -> fails again) ===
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
```
</details>

<details><summary>lvmdevices --adddev next to pvcreate, in both orders; an attached disk that already carries a volume group</summary>

```
################ part D: the secondary-storage steps with one extra command ################
-- D1: a qube shows a VG; pvcreate, then 'lvmdevices --adddev', then the rest of the guide
GUEST_WROTE_PV
   Physical volume "/dev/mapper/ver-sec4-luks" successfully created.
   Not creating system devices file due to existing VGs.
   $ sudo lvmdevices --adddev /dev/mapper/ver-sec4-luks
   rc=0
   Volume group "ver_secpool" successfully created
   Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
   Logical volume "poolhd0" created.
   devices file: IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-17959ea994ae4b649f9945925c9957a4-ver-sec4-luks PVID=ssmUccKNl85ZSHJMNwFiko8ZOdoysJB9
   start of a qube in the second pool rc=0
GUEST_WROTE_COLLIDING_VG
   start with the colliding VG present, attempt 1: rc=0
   start with the colliding VG present, attempt 2: rc=0
   creating a qube in the second pool: rc=0
  Volume group "ver_secpool" successfully removed
  Labels on physical volume "/dev/mapper/ver-sec4-luks" successfully wiped.
-- D2: a qube shows a VG; 'lvmdevices --adddev' before pvcreate
GUEST_WROTE_PV
   $ sudo lvmdevices --adddev /dev/mapper/ver-sec4-luks
   rc=0
   Physical volume "/dev/mapper/ver-sec4-luks" successfully created.
   Volume group "ver_secpool" successfully created
   Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
   Logical volume "poolhd0" created.
   devices file: IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-58c0b4fc360b4715a8c05b499d624151-ver-sec4-luks PVID=1p1VFu8d0YEGmLq5kK15EchLKAgcl6wb
   start of a qube in the second pool rc=0
GUEST_WROTE_COLLIDING_VG
   start with the colliding VG present, attempt 1: rc=0
   start with the colliding VG present, attempt 2: rc=0
   creating a qube in the second pool: rc=0
  Volume group "ver_secpool" successfully removed
  Labels on physical volume "/dev/mapper/ver-sec4-luks" successfully wiped.
-- D3: no qube VG; a disk that already carries a VG (made as on another machine) is attached; then the guide's steps, unchanged
   devices file before: absent; VGs dom0 sees:   ver_olddata
   Physical volume "/dev/mapper/ver-sec4-luks" successfully created.
   Not creating system devices file due to existing VGs.
   Not creating system devices file due to existing VGs.
   Volume group "ver_secpool" successfully created
   Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
   Logical volume "poolhd0" created.
   devices file: absent
   start of a qube in the second pool rc=0
GUEST_WROTE_COLLIDING_VG
     Multiple VGs found with the same name: skipping ver_secpool
   start with the colliding VG present, attempt 1: rc=1
     Multiple VGs found with the same name: skipping ver_secpool
   start with the colliding VG present, attempt 2: rc=1
   creating a qube in the second pool: rc=1
  Use --select vg_uuid=<uuid> in place of the VG name.
  Cannot use /dev/mapper/ver-sec4-luks: <redacted> has a signature
Device ver-sec4-luks is still in use.
```
</details>

<details><summary>Repair of a system that already has the pool and no devices file</summary>

```
################ part 1: a system that already has its second LVM pool and no devices file ################
devices directory at the start: backup
   create of e2e-u25v-g rc=0
   start rc=0
GUEST_WROTE_PV
   Physical volume "/dev/mapper/ver-sec3-luks" successfully created.
   Not creating system devices file due to existing VGs.
   Not creating system devices file due to existing VGs.
   Volume group "ver_secpool" successfully created
   Thin pool volume with chunk size 64.00 KiB can address at most <15.88 TiB of data.
   Logical volume "poolhd0" created.
   devices file after the setup: absent
   start of a qube in the second pool rc=0
-- the other qube writes a VG named ver_secpool onto its volatile volume
GUEST_WROTE_COLLIDING_VG
   start, attempt 1: rc=0
     Multiple VGs found with the same name: skipping ver_secpool
   start, attempt 2: rc=1
-- repair: put the real PV into a devices file
   $ sudo lvmdevices --adddev /dev/mapper/ver-sec3-luks
   rc=0; devices file: present
   IDTYPE=crypt_uuid IDNAME=CRYPT-LUKS2-acf9767ef9d046cb8e431f74658fe100-ver-sec3-luks PVID=QJoY0Ns96Fg6B5uYLeRYxX635m60Vgln
   lvmdevices --check rc=0
   pvs --nohints:
     PV                        VG          VG UUID                               
     /dev/mapper/ver-sec3-luks ver_secpool tJGgeq-SWdL-6uDQ-0oeh-fwyd-6ese-K3WldT
   start after the repair, attempt 1: rc=0
   start after the repair, attempt 2: rc=0
   creating a qube in the second pool after the repair: rc=0
-- cleanup of part 1
  Volume group "ver_secpool" successfully removed
  Labels on physical volume "/dev/mapper/ver-sec3-luks" successfully wiped.
```
</details>

Written with AI assistance.
