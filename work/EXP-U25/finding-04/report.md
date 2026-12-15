# EXP-U25 finding 04 (tracker only): dom0 kernel updates make libblkid read every running qube's disk on loop-backed pools

Hardening note, no security impact demonstrated. Found by testing, no user report, so it stays in the tracker (qubes-devel steer for non-security findings).

## What happens

Qubes keeps dom0's udev from probing qube volumes (`00-qubes-ignore-devices.rules` sets `DM_UDEV_DISABLE_DISK_RULES_FLAG` and `UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG` on every `loop*` device). That holds: on the Btrfs lab no udev event for a qube's loop device got `ID_FS_TYPE` (`A-03c-start-observe.txt`).

A dom0 kernel update bypasses it. The `kernel` package's install scriptlets run dracut, and dracut calls high-level `blkid` on dom0's own devices (`blkid -u filesystem -o export -- /dev/dm-0`, `blkid /dev/disk/by-uuid/<luks> -s UUID -o value`). Each of those calls refreshes libblkid's cache, which probes every block device in `/proc/partitions`, including every running qube's loop device. With audit watches on the loop device nodes (`A-04c-kernel-install-under-audit.txt`, `A-04d-who-ran-blkid.txt`):

```
   19 u25dev blkid: blkid -u filesystem -o export -- /dev/dm-0 | parents: ppid=82895
[...]
   19 u25dev blkid: blkid -u filesystem -o export -- /dev/sda2 | parents: ppid=82960
[...]
   19 u25dev blkid: blkid /dev/disk/by-uuid/eb2aedac-7fa4-4e39-b0f4-f6b7a8abbf63 -s UUID -o value | parents: ppid=82635
```

(3 of the 17 blkid runs; each made 19 opens of the watched loop device nodes, 323 opens in one `rpm -ivh kernel-6.18.66-2...` transaction, `A-04c` lines 41-52.) The superblocks the qubes wrote end up in dom0's cache (`A-04e-uuid-lookups.txt`):

```
<device ... LABEL="u25guest" UUID="a84b599f-0fe8-4b94-bff8-c72be0f26a13" ... TYPE="btrfs">/dev/loop29</device>
<device ... LABEL="u25guest:u25guest" TYPE="linux_raid_member">/dev/loop25</device>
<device ... TYPE="LVM2_member">/dev/loop21</device>
```

`a84b599f-...` is dom0's own root filesystem UUID, copied by the qube. Lookups that matter still resolve to dom0's real device (`blkid -U`, `findfs`, `/dev/disk/by-uuid`); only `blkid -t UUID=...` lists both. No md array was assembled, no Btrfs device registered, no LV activated.

On the fresh LVM lab the same blkid call left only dom0's root in the cache; qube thin volumes were not added (`F-02-lvm-controls.txt`). So this concerns loop-backed pools: Btrfs installs (default `file-reflink`) and `file` pools.

## Why it is only a note

libblkid is built to probe untrusted media, and nothing in dom0 acted on the cached entries. It is still dom0 code parsing qube-written superblocks during routine updates, which the udev rules try to avoid. A possible hardening is a libblkid configuration that keeps loop devices out of cache refreshes, or dracut/kernel-install calling `blkid -p` on the one device it asks about. Not tested.
