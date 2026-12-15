<details><summary>Official 4.3.26-1, the audit's 3-line rule, official again, and normal-use checks</summary>

```
## TAG=VB-02-V2 start 2026-12-13T16:46:04Z boot_id=319377df-d6de-47ea-b738-27d296e2a80c
Qubes release 4.3.2 (R4.3)
6.18.51-1.qubes.fc41.x86_64
qubes-core-dom0-4.3.51-1.fc41.noarch
qubes-utils-4.3.19-1.fc41.x86_64
systemd-udev-256.17-1.fc41.x86_64
util-linux-2.40.4-1.fc41.x86_64
eb50504d53bc16307acd5d6785e66d0128602ddbbc9b459e17d84d2da285df07  /root/ver/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
8a20e2837c63576bedb8326f91480a640bc04b9f9e90d194d62c74f5c2f9f5a9  /root/ver/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm
## official package: signature and install
/root/ver/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm: digests signatures OK
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
rpm -V clean
## the victim writes a marker into its own private volume, then stops
victim start rc=0
victim qrexec ready rc=0
VER-VICTIM-PRIVATE-MARKER
## qvm-block while a Btrfs qube runs (no user loop yet)
dom0:loop1  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
## qvm-block after it stopped
dom0:loop1  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
reader start rc=0
reader qrexec ready rc=0

================ ARM 1 baseline: official qubes-core-dom0-linux-4.3.26-1 ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T16:47:35Z
package: qubes-core-dom0-linux-4.3.26-1.fc41.x86_64   rules sha256: b6379866cb80c2ad   rpm -V: clean
## 1. attach four image files the documented way (losetup -f --show FILE)
loops: /dev/loop4 /dev/loop5 /dev/loop6 /dev/loop7
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
## 2. detach them (losetup -d)
udev properties of /dev/loop4 after detach: DM_UDEV_DISABLE_DISK_RULES_FLAG=1
qvm-block list after detach:
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
## 3. start a qube; its volumes take the lowest free loop numbers
victim start rc=0
victim qrexec ready rc=0
/dev/loop3 /var/lib/qubes/vm-kernels/6.18.51-1.fc41/modules.img
/dev/loop4 /var/lib/qubes/appvms/e2e-u25v-victim/root-dirty.img
/dev/loop5 /var/lib/qubes/appvms/e2e-u25v-victim/private-dirty.img
/dev/loop6 /var/lib/qubes/appvms/e2e-u25v-victim/volatile-dirty.img
/dev/loop7 /var/lib/qubes/vm-kernels/6.18.51-1.fc41/modules.img
qvm-block list now:
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
## 4. the victim's private volume is loop5; try to attach dom0:loop5 to another qube (read-only)
attach rc=0
RESULT [ARM 1 baseline: official qubes-core-dom0-linux-4.3.26-1]: stale entries after losetup -d = 4 of 4; attach of dom0:loop5 rc=0; the other qube read: xvdi    2G 1 VER-VICTIM-PRIVATE-MARKER

================ install the patched package (same tag + 3-line ACTION==change patch) ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T16:48:29Z
package: qubes-core-dom0-linux-4.3.26-1.fc41.x86_64   rules sha256: b6379866cb80c2ad   rpm -V: clean
qubes-core-dom0-linux-4.3.26-1.2.u25ve########################################
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64
rpm -V clean
20a21,23
> # A detached loop device has no backing file; let udev-block-add-change
> # remove it from the exported devices
> ACTION=="change", ENV{DEVTYPE}=="disk", TEST!="loop/backing_file", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1", GOTO="qubes-ignore-devices-end"
  Success: 1
  Fail:    0
## entries left behind by arm 1 before any new event (victim stopped, loops empty):
dom0:loop1  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
## the same after one change event per loop device with the patched rule:
dom0:loop1  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  

================ ARM 2 patched: qubes-core-dom0-linux-4.3.26-1.2.u25ver ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T16:48:36Z
package: qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64   rules sha256: c8bde33a3360f4b8   rpm -V: clean
## 1. attach four image files the documented way (losetup -f --show FILE)
loops: /dev/loop4 /dev/loop5 /dev/loop6 /dev/loop7
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
## 2. detach them (losetup -d)
udev properties of /dev/loop4 after detach: DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
qvm-block list after detach:
(no matching entry)
## 3. start a qube; its volumes take the lowest free loop numbers
victim start rc=0
victim qrexec ready rc=0
/dev/loop3 /var/lib/qubes/vm-kernels/6.18.51-1.fc41/modules.img
/dev/loop4 /var/lib/qubes/appvms/e2e-u25v-victim/root-dirty.img
/dev/loop5 /var/lib/qubes/appvms/e2e-u25v-victim/private-dirty.img
/dev/loop6 /var/lib/qubes/appvms/e2e-u25v-victim/volatile-dirty.img
/dev/loop7 /var/lib/qubes/vm-kernels/6.18.51-1.fc41/modules.img
qvm-block list now:
(no matching entry)
## 4. the victim's private volume is loop5; try to attach dom0:loop5 to another qube (read-only)
qvm-block: error: backend vm dom0 doesn't expose block device 'loop5'
attach rc=1
RESULT [ARM 2 patched: qubes-core-dom0-linux-4.3.26-1.2.u25ver]: stale entries after losetup -d = 0 of 4; attach of dom0:loop5 rc=1; the other qube read: nothing

================ MUST KEEP WORKING, with the patched package ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T16:50:13Z
package: qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64   rules sha256: c8bde33a3360f4b8   rpm -V: clean
-- M1 a user image is listed, attaches, is readable, detaches, and disappears after losetup -d
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
M1 attach rc=0
VER-USER-IMAGE-OK
while attached:
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  e2e-u25v-reader (attached: read-only=yes, frontend-dev=xvdi)
M1 detach rc=0
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
after losetup -d:
(no matching entry)
-- M2 an image mounted in dom0 is not offered (qubes-core-admin#805 test_001)
(no matching entry)
after umount:
(no matching entry)
-- M3 a loop used by device-mapper is hidden, the dm device is listed, both go away (test_010, test_013)
dom0:dm-2   Block_Storage: hosted by dom0 ver-test-dm                 
after dmsetup remove:
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
after losetup -d:
(no matching entry)
-- M4a autoclear: losetup -d while loop is attached to a running qube keeps device until detach, then clears both loop and QubesDB
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
M4a attach rc=0
while still attached after losetup -d: /dev/loop4 1 /root/ver-img/photos-3.img
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  e2e-u25v-reader (attached: read-only=yes, frontend-dev=xvdi)
VER-AUTOCLEAR-IMAGE-OK
M4a detach rc=0
after detach: bound=1
dom0:loop1  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
-- M4b partitioned loop (losetup -P): whole loop exported & cleaned on detach; partition not falsely exported
partition props: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/part.img      
after losetup -d partitioned loop:
(no matching entry)
-- M4c ACTION==add on an empty loop does not set QUBES_EXPORT_BLOCK_DEVICE
empty loop0 props after add: DM_UDEV_DISABLE_DISK_RULES_FLAG=1
-- M5 volumes of a running Btrfs qube stay hidden from udev probing and from qvm-block
  /dev/loop6 volatile-dirty.img: DM_UDEV_DISABLE_DISK_RULES_FLAG=1 UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1
  /dev/loop4 root-dirty.img: DM_UDEV_DISABLE_DISK_RULES_FLAG=1 UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1
  /dev/loop5 private-dirty.img: DM_UDEV_DISABLE_DISK_RULES_FLAG=1 UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1
(no matching entry)
-- M6 a second file-reflink pool outside /var/lib/qubes
pool2 qube start rc=0
/dev/loop6 /srv/ver-pool2/appvms/e2e-u25v-p2q/volatile-dirty.img
/dev/loop5 /srv/ver-pool2/appvms/e2e-u25v-p2q/private-dirty.img
(no matching entry)
after shutdown:
(no matching entry)
-- M7 helper or rule errors in the journal during this run
(end of journal check)
-- M8 qvm-block has no leftover entry of this run:
dom0:loop1  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  

================ put the official package back ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T16:53:59Z
package: qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64   rules sha256: c8bde33a3360f4b8   rpm -V: clean
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
Cleaning up / removing...
qubes-core-dom0-linux-4.3.26-1.2.u25ve########################################
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
rpm -V clean
/root/ver/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm: digests signatures OK

================ ARM 3 reverted: official qubes-core-dom0-linux-4.3.26-1 again ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T16:54:03Z
package: qubes-core-dom0-linux-4.3.26-1.fc41.x86_64   rules sha256: b6379866cb80c2ad   rpm -V: clean
## 1. attach four image files the documented way (losetup -f --show FILE)
loops: /dev/loop4 /dev/loop5 /dev/loop6 /dev/loop7
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
## 2. detach them (losetup -d)
udev properties of /dev/loop4 after detach: DM_UDEV_DISABLE_DISK_RULES_FLAG=1
qvm-block list after detach:
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
## 3. start a qube; its volumes take the lowest free loop numbers
victim start rc=0
victim qrexec ready rc=0
/dev/loop3 /var/lib/qubes/vm-kernels/6.18.51-1.fc41/modules.img
/dev/loop4 /var/lib/qubes/appvms/e2e-u25v-victim/root-dirty.img
/dev/loop5 /var/lib/qubes/appvms/e2e-u25v-victim/private-dirty.img
/dev/loop6 /var/lib/qubes/appvms/e2e-u25v-victim/volatile-dirty.img
/dev/loop7 /var/lib/qubes/vm-kernels/6.18.51-1.fc41/modules.img
qvm-block list now:
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
## 4. the victim's private volume is loop5; try to attach dom0:loop5 to another qube (read-only)
attach rc=0
RESULT [ARM 3 reverted: official qubes-core-dom0-linux-4.3.26-1 again]: stale entries after losetup -d = 4 of 4; attach of dom0:loop5 rc=0; the other qube read: xvdi    2G 1 VER-VICTIM-PRIVATE-MARKER

## cleanup: drop the stale entries arm 3 left, stop reader/victim
removed loop1
removed loop4
removed loop5
removed loop6
removed loop7
(no matching entry)
VB-02-V2 DONE 2026-12-13T16:54:58Z
```
</details>

<details><summary>Draft #246, unchanged: the same steps and the partition cases</summary>

```
## TAG=VB-05-PR246 start 2026-12-13T18:11:04Z host=dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c
Qubes release 4.3.2 (R4.3)
6.18.51-1.qubes.fc41.x86_64
qubes-core-dom0-4.3.51-1.fc41.noarch qubes-utils-4.3.19-1.fc41.x86_64 systemd-udev-256.17-1.fc41.x86_64 util-linux-2.40.4-1.fc41.x86_64
eb50504d53bc16307acd5d6785e66d0128602ddbbc9b459e17d84d2da285df07  /root/ver/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
9a2dd2551c05ae6d7a9e8b84f596e8ba0ff43da341dcc3968e13cc3f5eca68f1  /root/ver/qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm
8a20e2837c63576bedb8326f91480a640bc04b9f9e90d194d62c74f5c2f9f5a9  /root/ver/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm
/root/ver/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm: digests signatures OK
## start from the official package
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
rpm -V clean
  Success: 1   Fail:    0
## the victim writes a marker into its own private volume, then stops
victim start rc=0
VER-VICTIM-PRIVATE-MARKER
reader start rc=0
reader qrexec ready rc=0

================ install the build of draft PR #246 (v4.3.26 + its one commit, unchanged) ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T18:12:32Z
package: qubes-core-dom0-linux-4.3.26-1.fc41.x86_64   rules sha256: b6379866cb80c2ad   rpm -V: clean
qubes-core-dom0-linux-4.3.26-1.fc41   ########################################
qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64
rpm -V clean
  Success: 1   Fail:    0
22a23,30
> # An ATTR{loop/backing_file}!="..." will never match when the attr does not
> # exist. However, empty loop devices need to have ENV{QUBES_EXPORT_BLOCK_DEVICE}="1",
> # so that they will be unexported.
> ENV{.LOOP_SETUP}="$attr{loop/backing_file}"
> # Only match on loop devices, just in case non-loop devices come through
> # here in the future.
> KERNEL=="loop*", ENV{.LOOP_SETUP}=="", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"
> 

================ ARM 4: draft PR #246, unchanged: qubes-core-dom0-linux-4.3.26-1.3.pr246 ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T18:12:37Z
package: qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64   rules sha256: 6fde4ff24eecbcda   rpm -V: clean
## 1. attach four image files the documented way (losetup -f --show FILE)
loops: /dev/loop4 /dev/loop5 /dev/loop6 /dev/loop7
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
## 2. detach them (losetup -d)
udev properties of /dev/loop4 after detach: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
qvm-block list after detach:
(no matching entry)
## 3. start a qube; its volumes take the lowest free loop numbers
victim start rc=0
victim qrexec ready rc=0
/dev/loop3 /var/lib/qubes/vm-kernels/6.18.51-1.fc41/modules.img
/dev/loop4 /var/lib/qubes/appvms/e2e-u25v-victim/root-dirty.img
/dev/loop5 /var/lib/qubes/appvms/e2e-u25v-victim/private-dirty.img
/dev/loop6 /var/lib/qubes/appvms/e2e-u25v-victim/volatile-dirty.img
/dev/loop7 /var/lib/qubes/vm-kernels/6.18.51-1.fc41/modules.img
qvm-block list now:
(no matching entry)
## 4. the victim's private volume is loop5; try to attach dom0:loop5 to another qube (read-only)
qvm-block: error: backend vm dom0 doesn't expose block device 'loop5'
attach rc=1
RESULT [ARM 4: draft PR #246, unchanged: qubes-core-dom0-linux-4.3.26-1.3.pr246]: stale entries after losetup -d = 0 of 4; attach of dom0:loop5 rc=1; the other qube read: nothing

================ draft PR #246 (1.3.pr246): cases where the rules differ ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T18:13:28Z
package: qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64   rules sha256: 6fde4ff24eecbcda   rpm -V: clean
-- D1 add event (what every boot sends) on a loop node that has no backing file: /dev/loop4
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   loop nodes on this system: 13
-- D2 partitioned user image (losetup -P): /root/ver-img/part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   qvm-block:
dom0:loop4    Block_Storage: hosted by dom0 /root/ver-img/part.img  
dom0:loop4p1  sub-device of dom0:loop4                              
   after losetup -d:
(no matching entry)
-- D3 the same image in a directory marked .qubes-exclude-block-devices: /root/ver-excl/part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   qvm-block:
dom0:loop4p1  sub-device of dom0:loop4  
   after losetup -d:
(no matching entry)
-- D4 the same image under a qube's directory (path matches */appvms/*/*.img*): /var/lib/qubes/appvms/e2e-u25v-victim/ver-part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   qvm-block:
dom0:loop4p1  sub-device of dom0:loop4  
   after losetup -d:
(no matching entry)

================ install our 3-line variant ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T18:13:39Z
package: qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64   rules sha256: 6fde4ff24eecbcda   rpm -V: clean
qubes-core-dom0-linux-4.3.26-1.3.pr246########################################
qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64
rpm -V clean
  Success: 1   Fail:    0

================ 3-line variant (1.2.u25ver): cases where the rules differ ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T18:13:43Z
package: qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64   rules sha256: c8bde33a3360f4b8   rpm -V: clean
-- D1 add event (what every boot sends) on a loop node that has no backing file: /dev/loop4
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   loop nodes on this system: 13
-- D2 partitioned user image (losetup -P): /root/ver-img/part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   qvm-block:
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/part.img  
   after losetup -d:
(no matching entry)
-- D3 the same image in a directory marked .qubes-exclude-block-devices: /root/ver-excl/part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   qvm-block:
(no matching entry)
   after losetup -d:
(no matching entry)
-- D4 the same image under a qube's directory (path matches */appvms/*/*.img*): /var/lib/qubes/appvms/e2e-u25v-victim/ver-part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   qvm-block:
(no matching entry)
   after losetup -d:
(no matching entry)

================ put the official package back ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T18:13:53Z
package: qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64   rules sha256: c8bde33a3360f4b8   rpm -V: clean
qubes-core-dom0-linux-4.3.26-1.2.u25ve########################################
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
rpm -V clean
  Success: 1   Fail:    0

================ official 4.3.26-1: cases where the rules differ ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T18:13:57Z
package: qubes-core-dom0-linux-4.3.26-1.fc41.x86_64   rules sha256: b6379866cb80c2ad   rpm -V: clean
-- D1 add event (what every boot sends) on a loop node that has no backing file: /dev/loop4
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   loop nodes on this system: 13
-- D2 partitioned user image (losetup -P): /root/ver-img/part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   qvm-block:
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/part.img  
   after losetup -d:
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/part.img  
-- D3 the same image in a directory marked .qubes-exclude-block-devices: /root/ver-excl/part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   qvm-block:
(no matching entry)
   after losetup -d:
(no matching entry)
-- D4 the same image under a qube's directory (path matches */appvms/*/*.img*): /var/lib/qubes/appvms/e2e-u25v-victim/ver-part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   qvm-block:
(no matching entry)
   after losetup -d:
(no matching entry)

## cleanup
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
rpm -V clean
/root/ver/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm: digests signatures OK
no test loop left bound
qvm-block list at the end:
VB-05 DONE 2026-12-13T18:14:12Z
```
</details>

<details><summary>The dom0 list tests of #805 for four builds</summary>

```
################ part B: device-listing tests of draft qubes-core-admin#805, in dom0 ################
91173d50216285c6dd0c47c20ca0ea74beb0059347f477ca8687b62a0bb29f33  /root/ver/devices_block_pr805.py
7f6ffcab23e780879c3092c85b7dcb2cb2736d71661c56c73b492fdd0b751d97  /usr/lib/python3.13/site-packages/qubes/tests/integ/devices_block.py

================ official 4.3.26-1 ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:27:49Z
package: qubes-core-dom0-linux-4.3.26-1.fc41.x86_64   rules sha256: b6379866cb80c2ad   rpm -V: clean
   test_000_list_loop: ? / OK (rc=0)
   test_001_list_loop_mounted: ? / OK (rc=0)
   test_003_list_loop_detached: ? / FAILED (failures=1) (rc=1)
                "Device {} ({}) should not be listed after detaching".format(
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_010_list_dm: ? / OK (rc=0)
   test_011_list_dm_mounted: ? / OK (rc=0)
   test_012_list_dm_delayed: ? / OK (rc=0)
   test_013_list_dm_removed: ? / OK (rc=0)
   test_020_list_loop_partition: ? / FAILED (failures=1) (rc=1)
        AssertionError: 'loop0p1' not found in ['loop0']
   test_021_list_loop_partition_mounted: ? / OK (rc=0)
   qubesd: active

================ 3-line rule (1.2.u25ver) ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:28:09Z
package: qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64   rules sha256: c8bde33a3360f4b8   rpm -V: clean
   test_000_list_loop: ? / OK (rc=0)
   test_001_list_loop_mounted: ? / OK (rc=0)
   test_003_list_loop_detached: ? / FAILED (failures=1) (rc=1)
                "Device {} ({}) should not be listed after detaching".format(
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_010_list_dm: ? / OK (rc=0)
   test_011_list_dm_mounted: ? / OK (rc=0)
   test_012_list_dm_delayed: ? / OK (rc=0)
   test_013_list_dm_removed: ? / OK (rc=0)
   test_020_list_loop_partition: ? / FAILED (failures=1) (rc=1)
        AssertionError: 'loop0p1' not found in ['loop0']
   test_021_list_loop_partition_mounted: ? / OK (rc=0)
   qubesd: active

================ draft #246 (1.3.pr246) ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:28:29Z
package: qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64   rules sha256: 6fde4ff24eecbcda   rpm -V: clean
   test_000_list_loop: ? / OK (rc=0)
   test_001_list_loop_mounted: ? / OK (rc=0)
   test_003_list_loop_detached: ? / FAILED (failures=1) (rc=1)
                "Device {} ({}) should not be listed after detaching".format(
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_010_list_dm: ? / OK (rc=0)
   test_011_list_dm_mounted: ? / OK (rc=0)
   test_012_list_dm_delayed: ? / OK (rc=0)
   test_013_list_dm_removed: ? / OK (rc=0)
   test_020_list_loop_partition: ? / OK (rc=0)
   test_021_list_loop_partition_mounted: ? / OK (rc=0)
   qubesd: active

================ draft #246 plus the whole-disk check (1.4.pr246d) ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:28:48Z
package: qubes-core-dom0-linux-4.3.26-1.4.pr246d.fc41.x86_64   rules sha256: 375df012c602921d   rpm -V: clean
   test_000_list_loop: ? / OK (rc=0)
   test_001_list_loop_mounted: ? / OK (rc=0)
   test_003_list_loop_detached: ? / FAILED (failures=1) (rc=1)
                "Device {} ({}) should not be listed after detaching".format(
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_010_list_dm: ? / OK (rc=0)
   test_011_list_dm_mounted: ? / OK (rc=0)
   test_012_list_dm_delayed: ? / OK (rc=0)
   test_013_list_dm_removed: ? / OK (rc=0)
   test_020_list_loop_partition: ? / FAILED (failures=1) (rc=1)
        AssertionError: 'loop0p1' not found in ['loop0']
   test_021_list_loop_partition_mounted: ? / OK (rc=0)
   qubesd: active
test copy removed: 0 left
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
  Success: 1   Fail:    0
```
</details>

<details><summary>test_003 with and without udevadm settle after losetup -d</summary>

```
################ part 1: the detach test of draft qubes-core-admin#805, with and without waiting for udev ################
the one line changed in the second copy:
   137c137
   <             "losetup -d $loopdev".format(path=self.img_path),
   ---
   >             "losetup -d $loopdev; udevadm settle".format(path=self.img_path),

================ official 4.3.26-1 ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:47:45Z
package: qubes-core-dom0-linux-4.3.26-1.fc41.x86_64   rules sha256: b6379866cb80c2ad   rpm -V: clean
   test_003_list_loop_detached, as in #805: FAILED (failures=1) (rc=1)
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_003_list_loop_detached, with udevadm settle after losetup -d: FAILED (failures=1) (rc=1)
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   qubesd: active

================ 3-line rule (1.2.u25ver) ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:47:53Z
package: qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64   rules sha256: c8bde33a3360f4b8   rpm -V: clean
   test_003_list_loop_detached, as in #805: FAILED (failures=1) (rc=1)
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_003_list_loop_detached, with udevadm settle after losetup -d: OK (rc=0)
   qubesd: active

================ draft #246 (1.3.pr246) ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:48:02Z
package: qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64   rules sha256: 6fde4ff24eecbcda   rpm -V: clean
   test_003_list_loop_detached, as in #805: FAILED (failures=1) (rc=1)
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_003_list_loop_detached, with udevadm settle after losetup -d: OK (rc=0)
   qubesd: active

================ draft #246 plus the whole-disk check (1.4.pr246d) ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:48:11Z
package: qubes-core-dom0-linux-4.3.26-1.4.pr246d.fc41.x86_64   rules sha256: 375df012c602921d   rpm -V: clean
   test_003_list_loop_detached, as in #805: FAILED (failures=1) (rc=1)
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_003_list_loop_detached, with udevadm settle after losetup -d: OK (rc=0)
   qubesd: active
test copies removed: 0 left
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
  Success: 1   Fail:    0
```
</details>

<details><summary>Draft #246 with ATTRS and the whole-device check: steps, partition cases, tests</summary>

```
## TAG=VB-10-PARTITIONS-FOLLOW-PARENT start 2026-12-13T19:50:57Z host=dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c
Qubes release 4.3.2 (R4.3)
6.18.51-1.qubes.fc41.x86_64
qubes-core-dom0-4.3.51-1.fc41.noarch qubes-core-dom0-linux-4.3.26-1.fc41.x86_64 qubes-utils-4.3.19-1.fc41.x86_64 systemd-udev-256.17-1.fc41.x86_64
eb50504d53bc16307acd5d6785e66d0128602ddbbc9b459e17d84d2da285df07  /root/ver/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
0ea87c972dbe4f455a9454d6fcba81a181b49427542ed141a4644cb22bfa7bf3  /root/ver/qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64.rpm
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
  Success: 1   Fail:    0
victim start rc=0
VER-VICTIM-PRIVATE-MARKER
reader start rc=0

================ install draft #246 with the two tokens changed (1.5.pr246e) ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:52:21Z
package: qubes-core-dom0-linux-4.3.26-1.fc41.x86_64   rules sha256: b6379866cb80c2ad   rpm -V: clean
qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64
  Success: 1   Fail:    0
21c21,29
< ATTR{loop/backing_file}!="*/appvms/*/*.img*|*/vm-templates/*/*.img*", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"
---
> ATTRS{loop/backing_file}!="*/appvms/*/*.img*|*/vm-templates/*/*.img*", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"
> 
> # An ATTR{loop/backing_file}!="..." will never match when the attr does not
> # exist. However, empty loop devices need to have ENV{QUBES_EXPORT_BLOCK_DEVICE}="1",
> # so that they will be unexported.
> ENV{.LOOP_SETUP}="$attr{loop/backing_file}"
> # Only match on loop devices, just in case non-loop devices come through
> # here in the future.
> KERNEL=="loop*", ENV{DEVTYPE}=="disk", ENV{.LOOP_SETUP}=="", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"

================ PoC with 1.5.pr246e ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:52:26Z
package: qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64   rules sha256: b80dcb57e7e43ee8   rpm -V: clean
loops: /dev/loop4 /dev/loop5 /dev/loop6 /dev/loop7
dom0:loop4  Block_Storage: hosted by dom0 /root/ver-img/photos-1.img  
dom0:loop5  Block_Storage: hosted by dom0 /root/ver-img/photos-2.img  
dom0:loop6  Block_Storage: hosted by dom0 /root/ver-img/photos-3.img  
dom0:loop7  Block_Storage: hosted by dom0 /root/ver-img/photos-4.img  
qvm-block list after losetup -d:
(no matching entry)
victim start rc=0
/dev/loop4 /var/lib/qubes/appvms/e2e-u25v-victim/root-dirty.img
/dev/loop5 /var/lib/qubes/appvms/e2e-u25v-victim/private-dirty.img
/dev/loop6 /var/lib/qubes/appvms/e2e-u25v-victim/volatile-dirty.img
qvm-block: error: backend vm dom0 doesn't expose block device 'loop5'
RESULT [1.5.pr246e]: stale entries after losetup -d = 0 of 4; attach of dom0:loop5 (the victim's private volume) rc=1

================ 1.5.pr246e: cases where the rules differ ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:53:09Z
package: qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64   rules sha256: b80dcb57e7e43ee8   rpm -V: clean
-- D1 add event on a loop node that has no backing file: /dev/loop4
   /dev/loop4: DEVTYPE=disk MAJOR=7 DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
-- D2 partitioned user image (losetup -P): /root/ver-img/part.img
   /dev/loop4: DEVTYPE=disk MAJOR=7 DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   /dev/loop4p1: DEVTYPE=partition MAJOR=259 DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   qvm-block:
dom0:loop4    Block_Storage: hosted by dom0 /root/ver-img/part.img  
dom0:loop4p1  sub-device of dom0:loop4                              
   after losetup -d:
(no matching entry)
-- D3 the same image in a directory marked .qubes-exclude-block-devices: /root/ver-excl/part.img
   /dev/loop4: DEVTYPE=disk MAJOR=7 DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   /dev/loop4p1: DEVTYPE=partition MAJOR=259 DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   qvm-block:
dom0:loop4p1  sub-device of dom0:loop4  
   after losetup -d:
(no matching entry)
-- D4 the same image under a qube's directory (path matches */appvms/*/*.img*): /var/lib/qubes/appvms/e2e-u25v-victim/ver-part.img
   /dev/loop4: DEVTYPE=disk MAJOR=7 DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   /dev/loop4p1: DEVTYPE=partition MAJOR=259 DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   qvm-block:
(no matching entry)
   after losetup -d:
(no matching entry)

================ 1.5.pr246e: dom0 list tests of draft qubes-core-admin#805 ================
where: dom0 boot_id=319377df-d6de-47ea-b738-27d296e2a80c 2026-12-13T19:53:22Z
package: qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64   rules sha256: b80dcb57e7e43ee8   rpm -V: clean
   test_000_list_loop: OK (rc=0)
   test_001_list_loop_mounted: OK (rc=0)
   test_003_list_loop_detached: FAILED (failures=1) (rc=1)
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_010_list_dm: OK (rc=0)
   test_011_list_dm_mounted: OK (rc=0)
   test_012_list_dm_delayed: OK (rc=0)
   test_013_list_dm_removed: OK (rc=0)
   test_020_list_loop_partition: OK (rc=0)
   test_021_list_loop_partition_mounted: OK (rc=0)
   test_003_list_loop_detached (with udevadm settle after losetup -d): OK (rc=0)
   qubesd: active

## cleanup
test copies removed: 0 left
qubes-core-dom0-linux-4.3.26-1.fc41.x86_64
  Success: 1   Fail:    0
rpm -V qubes-core-dom0-linux clean
/root/ver/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm: digests signatures OK
no test loop left bound
qubes left: 
VB-10 DONE 2026-12-13T19:53:44Z
```
</details>
