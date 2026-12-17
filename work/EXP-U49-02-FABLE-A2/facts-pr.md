# Fact sheet: pull request for QubesOS/qubes-zfs

One commit on main b6b27b0 (tree 9ace9833c825f3f210bc1726018041f86e544196). It adds one OpenZFS patch file and two spec
lines (`Patch0:`, `%patch -P 0 -p1`); `version` and `rel` are untouched. The commit message is in the diff file.
Every fact below comes from the logs named in brackets; nothing else may be claimed. Placement: V = visible description,
T = inside the bold Testing and verification spoiler, F = the plain folds below it, X = leave out.

## Fixed parts

- Title (fixed, do not change, do not repeat it): Skip qube volumes in zpool import [sec:mid]
- No headings, no bold labels, no bullet lists in the visible part. Plain short paragraphs.
- Placeholders that stay as they are: PROOF_URL (the proof page) and ISSUE in `Fixes QubesOS/qubes-issues#ISSUE`.
- After the folds, these two lines, exactly, as the last two paragraphs:
  `Fixes QubesOS/qubes-issues#ISSUE`
  `Written with AI assistance: Claude Fable 5.2 wrote and built the patch from a first version by Claude Opus 5.5, Claude Opus 5.5 tested it, reworded the commit message and wrote this text, GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 reviewed the patch, GPT 6.3 Astra and Gemini 4 Neon reviewed the text, and nothing was checked by hand.`
  (Sources: patch council rounds 1-2 author claude-opus-5-5, rounds 3-4 author claude-fable-5-2 with critics
  gpt-6.3-astra, gemini-4-neon and claude-opus-5-5 as actual models; commit 75034550 at 14 Dec 19:45Z and the CI build
  19:47-19:49Z fall in EXP-U49-02-FABLE attempt-2, all claude-fable-5-2; the test arms 15 Dec 09:51-10:02Z fall in
  attempt-5, claude-opus-5-5. The text reviewers of this version are added from the A2 council rounds.)

## What goes wrong, with the security grounds (V, first; the first sentence starts with the attacker)

- A compromised qube controls the contents of its own volume and can write a ZFS pool there. When the user runs
  `zpool import -a` in dom0, dom0 imports that pool and mounts its datasets where the qube chooses.
- Shown on Qubes OS 4.3.2 (QubesOS/qubes-issues#ISSUE has the steps): a dataset of a halted qube on the default LVM pool
  was mounted over `/usr/local/bin`, and the dom0 user's next `qvm-ls` ran the qube's script [logs/20-arm-1-stock.log
  section 1; verification/logs/10-issue-repro.log]. Do not repeat the issue reference inline; the Fixes line links it.
- Precondition: ZFS installed in dom0, which is opt-in, and the user running `zpool import -a` there, for example for a
  backup pool.
- Even a plain `zpool import` lists the qube's pool, and the dom0 kernel loads that pool's configuration to do so
  [20-arm-1-stock.log line 33, for the halted qubes].

## Cause (V, one or two sentences, behaviour terms)

- The Qubes OS udev rules already set `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` on qube volumes, so that udev doesn't probe
  them. `zpool import` doesn't look at that mark.
- X since A2 round 1 (the reader skimmed these sentences; the change paragraph names every search path the check
  covers): where the candidates come from: in the default search libblkid picks the block devices that hold a ZFS
  label; with `-d` or `-s` every device in the scanned directories is a candidate. In both cases `zpool_open_func()`
  opens and reads each candidate.

## The change (V)

- The carried patch makes `zpool import` skip a block device, before opening it, when its udev entry has that flag set
  to 1, when udev hasn't processed the device yet, or when the udev lookup fails. It covers the default search, `-d`,
  `-s` and device paths stored in pool labels. Regular files aren't affected.

## Why this design (V, one or two sentences; a maintainer would ask)

- The check reads the mark the udev rules already keep, instead of a second list of allowed devices; lvm2's list (the
  QSB-078 fix, qubes-lvm2 2a17e61, an allow-list patched into lvm2's default in the package) broke legitimate setups
  and needed follow-up fixes (8fd2d2a, "broke legitimate uses", QubesOS/qubes-issues#7344).
- X since A2 round 1 (the reader skimmed it; the reader took the reason from the sentence above): "Like the lvm2 fix
  for QSB-078 (qubes-lvm2 2a17e61), the fix lives in the package."

## Costs and limits (V, the rule first, then its consequences; split long sentences)

- The check follows the udev mark, not who owns a device. The rules also mark every loop device and every LV named
  `vm-*`, so pools on those aren't found any more, also with `-d`. A pool in an image file can still be imported with
  `zpool import -d <dir>` [logs/22-arm-2-patched.log section 4].
- A device whose udev lookup fails is skipped, so without the udev database (for example in a chroot) a scan skips every
  block device.
- In the default search, libblkid still probes block devices, qube volumes included, to find the ZFS labels; the patch
  stops the label reading, the kernel load and the mount, not that probe.
- End the visible part with one direct question: should the default search in dom0 scan `/dev` instead of using
  libblkid? This patch already filters that scan, but `zpool import` would then name devices like `sdc` and `dm-67`
  instead of `scsi-0QEMU_QEMU_HARDDISK_EXTDISK` and `qubes_dom0/zfsdata` [20-arm-1-stock.log section 1, the default
  listing against `-d /dev`].

## Testing and verification (T: put all of this in `<details><summary><strong>Testing and verification</strong></summary>`, a blank line after the summary; three to five short paragraphs or one small table plus sentences)

- Built: this branch and main, each with the repository's CI scripts for host-fc41 (builderv2); the patch applies as
  `Patch #0` and no compiler warning names the patched file [build/ci-build-pr.log]. The tested tree is
  9ace9833c825f3f210bc1726018041f86e544196, the tree of this PR.
- Where: dom0 of Qubes OS 4.3.2 (kernel 6.18.66-2, qubes-core-dom0 4.3.53) running in a VM with QEMU disks, not on real
  hardware [logs/14-state.log].
- Test volumes, each holding a pool written to it: two halted qubes (one on the default LVM pool, one on a ZFS storage
  pool), three running ones (the LVM qube, a qube with an encrypted volatile volume, and a qube on a file-reflink pool,
  which is a loop device in dom0), and a new LV named `vm-*` that udev hadn't processed yet.
- Three arms (a table of three rows works well):
  | Packages | Pools on those volumes | `zpool import -a` |
  | zfs 2.4.5-1 from current-testing | all listed; for the halted qubes the kernel loaded them for the listing | imported them; a qube dataset on `/usr/local/bin`, and `qvm-ls` ran the qube's script |
  | this branch | none listed, none loaded by the kernel for the listing | imported only the user's pools; `qvm-ls` was the real one |
  | main built the same way | all listed again | as with 2.4.5-1 |
  Scope: the kernel-load check ran for the halted qubes' listing; for the running qubes the runs record listing and
  import; for the unprocessed LV the listing only.
- Normal use with this branch: the user's pools on a disk, a LUKS mapping (also opened read-only and imported read-only),
  an ordinary LV and a zvol outside the qube pool were listed and imported; a pool imported from a cache file; a pool in
  a regular file imported with `-d <dir>`; a disk without device links and a LUKS mapping set read-only with
  `blockdev --setro` were still listed; a qube on the ZFS storage pool started. The one change: the same image file
  attached as a loop device was no longer listed [22-arm-2-patched.log section 4, 23-nolinks-patched.log,
  24-setro-patched.log].
- Not tested: real hardware (NVMe, md, multipath), root on ZFS, and a device-mapper table reloaded read-only (its change
  event sets the flag, so such a device would be skipped).
- Proof page with the full logs, scripts, build logs and the sha256 of every installed RPM: PROOF_URL

## Folds (F: after the spoiler, in this order, each `<details><summary>TEXT</summary>`, a blank line, the code block exactly as given, a blank line, `</details>`; plain summary text, not bold; do not change a character inside the code blocks)

1. Summary: `Before: zfs 2.4.5-1 from current-testing (logs/20-arm-1-stock.log)`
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
2. Summary: `With this branch (logs/22-arm-2-patched.log)`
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
3. Summary: `main built the same way (logs/26-arm-3-reverted.log)`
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
4. Summary: `Normal use with this branch (logs/22-arm-2-patched.log section 4, 23-nolinks-patched.log, 24-setro-patched.log)`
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
5. Summary: `Build and install (build/ci-build-pr.log, logs/21-install-pr.log)`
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
(In fold 5 the build log shows the commit before its message was reworded; the tree, 9ace9833c825, is the same. A short plain sentence above the code blocks may say so.)

## Leave out (X)

- How the bug was found, the audit, the lab or host names, KSM, "nested", other runs, the council.
- A `rel` bump note, upstream plans or promises, the alternatives that were rejected (environment variable, allow-list),
  line-by-line narration of the diff.
