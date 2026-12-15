# EXP-U25 finding 02: a detached dom0 loop device stays in `qvm-block`, and on file-backed pools it can later stand for another qube's disk

Existing user report: QubesOS/qubes-issues#7000 ("`qvm-block ls` shows deleted loop devices", open since 2021, `P: default`, "needs diagnosis", affects 4.1, 4.2 and 4.3). marmarek's draft QubesOS/qubes-core-admin#805 adds a test for it and says "The actual bug is not fixed yet".

## What happens

The documented way to give a qube an image file is `sudo losetup -f --show FILE` in dom0, then `qvm-block attach`. After `sudo losetup -d`, the device stays in `qvm-block list` (and the devices widget) with the old file name. That is #7000.

On a Btrfs install (default pool `varlibqubes`, driver `file-reflink`), every qube volume is itself a dom0 loop device. The next qube that starts takes the lowest free loop numbers, so the stale entry now points at that qube's root or private volume while still showing the old file name. A user who attaches "their image" again gets the other qube's disk.

Live result on a fresh R4.3.2 Btrfs install, official `qubes-core-dom0-linux-4.3.26-1` (log `A-08a-stale-export-stock-4.3.26.txt`):

```
attached /dev/loop0 /dev/loop1
dom0:loop0        Block_Storage: hosted by dom0 /home/user/u25img/photos-1.img
dom0:loop1        Block_Storage: hosted by dom0 /home/user/u25img/photos-2.img
## 2. detach them (sudo losetup -d)
qvm-block list after detach:
dom0:loop0        Block_Storage: hosted by dom0 /home/user/u25img/photos-1.img
dom0:loop1        Block_Storage: hosted by dom0 /home/user/u25img/photos-2.img
## 3. start a qube; it takes the lowest free loop numbers
/dev/loop1  /var/lib/qubes/appvms/e2e-u25-victim/private-dirty.img
/dev/loop0  /var/lib/qubes/appvms/e2e-u25-victim/root-dirty.img
## 4. a user attaches what qvm-block calls photos-2.img to another qube (read-only)
attach rc=0
xvdi        2G  1 disk
U25-VICTIM-SECRET 1797129536
```

The reader qube got the victim's 2 GiB private volume instead of a 64 MiB image and read a marker the victim had written. No attacker is involved; the user is misled by a stale entry in dom0's own device list.

## Cause

`00-qubes-ignore-devices.rules` (qubes-core-admin-linux, `system-config/`) decides whether a loop device is exported:

```
ATTR{loop/backing_file}!="*/appvms/*/*.img*|*/vm-templates/*/*.img*", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"
```

On `losetup -d` the kernel sends a change event in which `loop/backing_file` no longer exists. udev's `ATTR{}` test never matches a missing attribute, so `QUBES_EXPORT_BLOCK_DEVICE` stays unset, `99-qubes-block.rules` (qubes-linux-utils) skips the device because `DM_UDEV_DISABLE_DISK_RULES_FLAG` is set, and `udev-block-add-change` never reaches its existing "empty loop device" branch, which would remove the QubesDB entry. The stock log shows the event properties after detach: `DM_UDEV_DISABLE_DISK_RULES_FLAG=1` and no export flag. The check-export lines came in 2021 (5912fea, 436618a), which matches the reporter's "does not occur on Qubes 4.0".

## Fix

Three lines in `system-config/00-qubes-ignore-devices.rules` (patch `patch/0001-udev-drop-the-export-of-a-loop-device-when-it-is-det.patch`, applies to `main` f2120f6 and `v4.3.26`):

```
 LABEL="qubes-devices-check-export"
+# A detached loop device has no backing file; let udev-block-add-change
+# remove it from the exported devices
+ENV{DEVTYPE}=="disk", TEST!="loop/backing_file", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1", GOTO="qubes-ignore-devices-end"
 ATTR{loop/backing_file}!="*/appvms/*/*.img*|*/vm-templates/*/*.img*", ENV{QUBES_EXPORT_BLOCK_DEVICE}="1"
```

It only lets an unbound whole loop device through to the existing cleanup code. Qube volumes in any pool directory are still never exported; partitions are unchanged.

## Test (nested lab, KSM on at L0)

Fresh R4.3.2 install from the signed ISO on Btrfs (lab u25b on aws4), dom0 kernel 6.18.66-2, `qubes-utils-4.3.19-1`, `systemd-udev-256.17-1`. Packages built in `fedora:41` from tag v4.3.26 with `rpmbuild` (`patch/build.sh`, `patch/build.log`, hashes in `patch/README.md`). Logs and scripts: `poc/`.

| Run | Package | After `losetup -d` | After a qube reuses the loop | Attach of the stale entry |
|---|---|---|---|---|
| before | official `4.3.26-1` (signed, `rpm -V` clean) | still listed | listed with the old file name | succeeds, reader sees the victim's data |
| after | `4.3.26-1.1.u25` (patch only) | not listed | not listed | refused: "backend vm dom0 doesn't expose block device 'loop1'" |

Regression with the patch (`A-10-regression-patched.txt`): an image attached with `losetup` is listed with its file name, attaches read-only to a qube and reads back `U25-USER-IMAGE-OK`, detaches, and disappears after `losetup -d`; starting and stopping a qube on file-reflink volumes exports none of its volumes; no `udev-block-add-change` errors; `udevadm verify` passes. The official package was restored afterwards (`rpm -V` clean).

Not tested: an LVM install (there qube volumes are not loop devices, so the stale entry can only be reused by another user loop or a read-only kernel-modules loop), UEFI, and marmarek's integration test from qubes-core-admin#805 itself (its dom0 variant runs the same losetup/detach sequence that the before/after table covers).
