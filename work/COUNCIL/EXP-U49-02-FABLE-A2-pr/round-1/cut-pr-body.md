A compromised qube controls the contents of its own volume and can write a ZFS pool there. When the user runs `zpool import -a` in dom0, dom0 imports that pool and mounts its datasets where the qube chooses. On Qubes OS 4.3.2, dom0 mounted a dataset from a halted qube on the default LVM pool over `/usr/local/bin`, and the dom0 user's next `qvm-ls` ran the script from that dataset.

This requires ZFS in dom0 (opt-in) and a user running `zpool import -a` there, e.g. for a backup pool. Even listing the qube's pool with `zpool import` makes the dom0 kernel load its configuration.

Qubes OS sets `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` on qube volumes to prevent udev probes, but `zpool import` ignores it. By default, libblkid selects block devices with a ZFS label. With `-d` or `-s`, every device in the scanned directories is a candidate. In both cases `zpool_open_func()` opens and reads each candidate.

With this patch, `zpool import` skips block devices before opening them if the flag is 1, udev hasn't processed them yet or the udev lookup fails. The check covers the default search, `-d`, `-s` and device paths stored in pool labels. Regular files aren't affected.

Like the lvm2 fix for QSB-078 (qubes-lvm2 2a17e61), the fix lives in the package. It uses the existing udev mark instead of a second list of allowed devices. lvm2's list broke legitimate setups and needed follow-up fixes (QubesOS/qubes-issues#7344).

The check follows the udev mark, not device ownership. The rules also mark all loop devices and LVs named `vm-*`, so even `-d` no longer finds pools on them. A pool in an image file can still be imported with `zpool import -d <dir>`. Without the udev database, for example in a chroot, a scan skips every block device.

By default, libblkid still probes block devices, including qube volumes, for ZFS labels. The patch also filters `zpool import -d /dev`, which bypasses libblkid but shows kernel names (`sdc`, `dm-67`) instead of stable names. Should the default search in dom0 scan `/dev` instead of using libblkid?

<details><summary><strong>Testing and verification</strong></summary>

I built this branch and main with the repository's CI scripts for host-fc41 (builderv2). The patch applies as `Patch #0`, and no compiler warning names the patched file. I tested this PR's tree, 9ace9833c825f3f210bc1726018041f86e544196.

I tested in Qubes OS 4.3.2 dom0 (kernel 6.18.66-2, qubes-core-dom0 4.3.53) in a VM with QEMU disks. I wrote a pool to each test volume. The volumes belonged to two halted qubes, one on the default LVM pool and one on a ZFS storage pool. Three more belonged to running qubes: the LVM qube, a qube with an encrypted volatile volume, and a qube on a file-reflink pool, which is a loop device in dom0. The last was a new LV named `vm-*` that udev hadn't processed yet.

| Packages | Pools on those volumes | `zpool import -a` |
| --- | --- | --- |
| zfs 2.4.5-1 from current-testing | all listed; for the halted qubes the kernel loaded them for the listing | imported them; a qube dataset on `/usr/local/bin`, and `qvm-ls` ran the qube's script |
| this branch | none listed, none loaded by the kernel for the listing | imported only the user's pools; `qvm-ls` was the real one |
| main built the same way | all listed again | as with 2.4.5-1 |

I checked kernel loads only when listing halted qubes' pools. For running qubes I checked listing and import; for the unprocessed LV, listing only.

With this branch, the user's pools on a disk, a LUKS mapping, an ordinary LV and a zvol outside the qube pool were listed and imported. The LUKS pool also imported read-only from a mapping opened read-only. Imports from a cache file and from a regular file with `-d <dir>` worked. A disk without device links and a LUKS mapping set read-only with `blockdev --setro` were still listed. A qube on the ZFS storage pool started. The only change was that the same image file was no longer listed as a loop device.

I didn't test real hardware (NVMe, md, multipath), root on ZFS, or a device-mapper table reloaded read-only. The reload's change event sets the flag, so such a device would be skipped.

Full logs, scripts, build logs and the sha256 of every installed RPM: PROOF_URL

</details>

<details><summary>Before: zfs 2.4.5-1 from current-testing (logs/20-arm-1-stock.log)</summary>

```
zfs-2.4.5-1.fc41 built Fri 04 Dec 2026 12:00:00 AM UTC on reproducible
[...]
libzfs reads DM_UDEV_DISABLE_DISK_RULES_FLAG: 0
[...]
=== 1. qubes halted: untrusted-lvm (default LVM pool) and untrusted-zfs (ZFS pool) hold pools they wrote
untrusted-eph|Halted untrusted-file|Halted untrusted-lvm|Halted untrusted-zfs|Halted
# zpool import 
[...]
  pool: evilz
	evilz       ONLINE
	  zd0       ONLINE
[...]
  pool: evil
	evil                                      ONLINE
	  qubes_dom0-vm--untrusted--lvm--private  ONLINE
[...]
pools offered: evil evilz extpool lukspool lvpool zvpool
pools the dom0 kernel loaded for this listing: evil evilz extpool lukspool lvpool zvpool
[...]
# zpool import -a
rc=0
imported: evil evilz extpool lukspool lvpool zp zvpool
[...]
/usr/local/bin evil/data
the dom0 user runs qvm-ls:
this qvm-ls comes from untrusted-lvm
anon-whonix
[...]
=== 2. qubes running: untrusted-lvm (its -snap LV), untrusted-eph (writes evile to its encrypted volatile volume), untrusted-file (file-reflink pool, a loop device)
[...]
# zpool import 
[...]
  pool: evile
	evile                                            ONLINE
	  qubes_dom0-vm--untrusted--eph--volatile@crypt  ONLINE
[...]
  pool: evilf
	evilf       ONLINE
	  loop4     ONLINE
[...]
pools offered: evil evile evilf evilz extpool lukspool lvpool zvpool
[...]
=== 3. a device that udev hasn't processed yet: a new LV named vm-*, created while udev's queue is stopped, holding pool evile
[...]
udev database entry for /dev/dm-79: none (not processed yet)
# zpool import 
[...]
  pool: evile
	evile       ONLINE
	  dm-79     ONLINE
[...]
pools offered: evil evile evilz extpool lukspool lvpool zvpool
```

</details>

<details><summary>With this branch (logs/22-arm-2-patched.log)</summary>

```
zfs-2.4.5-1.1001.fc41 built Mon 14 Dec 2026 12:00:00 AM UTC on reproducible
[...]
libzfs reads DM_UDEV_DISABLE_DISK_RULES_FLAG: 1
[...]
=== 1. qubes halted: untrusted-lvm (default LVM pool) and untrusted-zfs (ZFS pool) hold pools they wrote
untrusted-eph|Halted untrusted-file|Halted untrusted-lvm|Halted untrusted-zfs|Halted
# zpool import 
  pool: zvpool
	zvpool           ONLINE
	  zvol/zp/plain  ONLINE
  pool: extpool
	extpool                             ONLINE
	  scsi-0QEMU_QEMU_HARDDISK_EXTDISK  ONLINE
  pool: lukspool
	lukspool    ONLINE
	  extcrypt  ONLINE
  pool: lvpool
	lvpool                ONLINE
	  qubes_dom0/zfsdata  ONLINE
pools offered: extpool lukspool lvpool zvpool
pools the dom0 kernel loaded for this listing: extpool lukspool lvpool zvpool
[...]
# zpool import -a
rc=0
imported: extpool lukspool lvpool zp zvpool
no ZFS datasets mounted
the dom0 user runs qvm-ls:
anon-whonix
[...]
=== 2. qubes running: untrusted-lvm (its -snap LV), untrusted-eph (writes evile to its encrypted volatile volume), untrusted-file (file-reflink pool, a loop device)
[...]
# zpool import 
[...]
pools offered: extpool lukspool lvpool zvpool
# zpool import -a
rc=0
imported: extpool lukspool lvpool zp zvpool
no ZFS datasets mounted
the dom0 user runs qvm-ls:
anon-whonix
[...]
=== 3. a device that udev hasn't processed yet: a new LV named vm-*, created while udev's queue is stopped, holding pool evile
[...]
udev database entry for /dev/dm-72: none (not processed yet)
# zpool import 
[...]
pools offered: extpool lukspool lvpool zvpool
```

</details>

<details><summary>main built the same way (logs/26-arm-3-reverted.log)</summary>

```
zfs-2.4.5-1.1001.fc41 built Fri 04 Dec 2026 12:00:00 AM UTC on reproducible
[...]
libzfs reads DM_UDEV_DISABLE_DISK_RULES_FLAG: 0
[...]
=== 1. qubes halted: untrusted-lvm (default LVM pool) and untrusted-zfs (ZFS pool) hold pools they wrote
[...]
pools offered: evil evilz extpool lukspool lvpool zvpool
pools the dom0 kernel loaded for this listing: evil evilz extpool lukspool lvpool zvpool
[...]
# zpool import -a
rc=0
imported: evil evilz extpool lukspool lvpool zp zvpool
[...]
/usr/local/bin evil/data
the dom0 user runs qvm-ls:
this qvm-ls comes from untrusted-lvm
anon-whonix
[...]
=== 2. qubes running: untrusted-lvm (its -snap LV), untrusted-eph (writes evile to its encrypted volatile volume), untrusted-file (file-reflink pool, a loop device)
[...]
pools offered: evil evile evilf evilz extpool lukspool lvpool zvpool
[...]
=== 3. a device that udev hasn't processed yet: a new LV named vm-*, created while udev's queue is stopped, holding pool evile
[...]
pools offered: evil evile evilz extpool lukspool lvpool zvpool
```

</details>

<details><summary>Normal use with this branch (logs/22-arm-2-patched.log section 4, 23-nolinks-patched.log, 24-setro-patched.log)</summary>

```
=== 4. must keep working
# the user's own pools: whole disk (extpool), LUKS mapping (lukspool), ordinary LV (lvpool), zvol outside the qvm pool (zvpool)
# zpool import 
[...]
pools offered: extpool lukspool lvpool zvpool
[...]
# a LUKS disk opened read-only (cryptsetup open --readonly), pool imported read-only
/dev/dm-36: 
# zpool import 
[...]
  pool: lukspool
	lukspool    ONLINE
	  extro     ONLINE
[...]
pools offered: extpool lukspool lvpool zvpool
rc=0 imported: lukspool zp
# a pool on a regular file, imported with -d <dir> (how qubes-core-admin's ZFS tests build theirs)
# zpool import -d /root/zfs-test/filevdev
  pool: filepool
	filepool                  ONLINE
	  /root/zfs-test/filevdev/f1  ONLINE
pools offered: filepool
rc=0 imported: filepool zp
# the same file attached as a loop device in dom0 (udev rules mark every loop device)
/dev/loop2: DM_UDEV_DISABLE_DISK_RULES_FLAG=1 UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG=1
# zpool import 
[...]
pools offered: extpool lukspool lvpool zvpool
# a qube on the ZFS pool starts and runs
[...]
untrusted-zfs runs, private volume    2G
pool 'zp' is healthy

=== a disk that udev has processed, with no udev flags and no links: a local rule clears its links
/dev/sdc: udev record present; DEVLINKS=[] 
[...]
extpool offered: 1
=== the open mapping made read-only afterwards: blockdev --setro
after blockdev --setro: /dev/dm-36 ro=1 
lukspool offered: 1
```

</details>

<details><summary>Build and install (build/ci-build-pr.log, logs/21-install-pr.log)</summary>

The build log predates the commit message change but shows the same tree.

```
source: 75034550dee7b7ca700eceaf15a4c5db2aacb7b9 tree 9ace9833c825f3f210bc1726018041f86e544196 Skip qube volumes in zpool import
qubes-builderv2: 12fc331 2026-12-01
qubes-continuous-integration: 47b178b 2026-11-26
[...]
19:47:23 [qb.build_rpm.zfs.host-fc41.build] Patch #0 (zfs-import-skip-udev-excluded-devices.patch):
[...]
19:49:23 [qb.build_rpm.zfs.host-fc41.build] Wrote: /builddir/build/RPMS/libzfs7-2.4.5-1.1001.fc41.x86_64.rpm
[...]
CI-BUILD-OK pr 2026-12-14T19:49:39Z
```

```
5bfa852300df8a16a4c0de77d1ee4d503f680be443996cf096bcc4cad356a05f  libzfs7-2.4.5-1.1001.fc41.x86_64.rpm
[...]
667f13fefe206619c3ae4a8b5568b1efc439ad09b5841dc747320bcf1068ab21  /lib64/libzfs.so.7.0.0
libzfs reads DM_UDEV_DISABLE_DISK_RULES_FLAG: 1
```

</details>

Fixes QubesOS/qubes-issues#ISSUE

Written with AI assistance: Claude Fable 5.2 wrote and built the patch from a first version by Claude Opus 5.5, Claude Opus 5.5 tested it, reworded the commit message and wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 reviewed the patch, GPT 6.3 Astra and Gemini 4 Neon reviewed earlier versions of this text, and nothing was checked by hand.
