# Detached dom0 loop devices stay in `qvm-block` (QubesOS/qubes-issues#7000)

Independent check on a fresh Qubes OS R4.3.2 install on Btrfs, 13 Dec 2026. Target: `system-config/00-qubes-ignore-devices.rules` in QubesOS/qubes-core-admin-linux, the same file on tag `v4.3.26` and on `main` f2120f69. An open draft, QubesOS/qubes-core-admin-linux#246 (head 821b1e47), already fixes the bug. It was built and tested here next to the audit's own patch. Nothing was posted upstream by this check.

## Result

After `sudo losetup -d`, the loop device stays in `qvm-block list` under its old file name. On a Btrfs install every qube volume is a loop device as well, so the next qube that starts takes the freed numbers, and the stale entry then stands for one of its volumes. Attaching that entry gave a second qube read access to the first qube's private volume. Nobody outside dom0 can trigger this: someone in dom0 has to attach the stale entry.

Five builds of qubes-core-dom0-linux 4.3.26 went through the same steps:

| Build | Stale entries after `losetup -d` | Attach of the reused number | dom0 list tests of QubesOS/qubes-core-admin#805 | Partition of an image in a qube's directory | Partition of an image in a `.qubes-exclude-block-devices` directory |
|---|---|---|---|---|---|
| official signed 4.3.26-1, before and again afterwards | 4 of 4 | works; the other qube read the first qube's marker | 7 of 9 pass (test_003, test_020 fail) | not listed | not listed |
| the audit's 3-line rule | 0 | refused | 8 of 9 (test_020 fails) | not listed | not listed |
| draft #246, unchanged | 0 | refused | 9 of 9 | listed | listed |
| #246 with `ENV{DEVTYPE}=="disk"` added to its rule | 0 | refused | 8 of 9 (test_020 fails) | not listed | not listed |
| #246 with that, and `ATTRS` instead of `ATTR` in the existing rule | 0 | refused | 9 of 9 | not listed | listed |

The test counts use one change to test_003 of #805: `udevadm settle` after `losetup -d`. As written, the test failed with every build, fixed or not (`u25vb-vb08.txt` part B, `u25vb-vb09.txt` part 1). The likely reason is that it reads the device list before udev has handled the detach.

What follows from this:

- #246 fixes #7000 and passes all nine tests once test_003 waits for udev. The audit's 3-line rule also fixes #7000, but it duplicates #246 and leaves test_020 failing like the official package.
- #246 has one side effect. A loop partition has no `loop/backing_file` attribute of its own, so its rule marks every loop partition for export, also when the image is in a qube's directory or in a directory marked `.qubes-exclude-block-devices`. With the official package no loop partition was listed in dom0 in these runs.
- The last row keeps the qube-directory exclusion for partitions and still passes all nine tests. The marker-file case stays open in every build that lists partitions, because the helper `udev-block-add-change` (qubes-linux-utils) reads `/sys/block/loopNp1/loop/backing_file`, which does not exist for a partition.

Evidence tier: live runs in a nested Qubes lab (KVM, KSM on at the host, `15-host-ksm.txt`), packages installed as RPMs in dom0.

## Setup

- R4.3.2 from the official ISO (sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`, signature checked, `00-iso-dl-verify.txt`), installer layout Btrfs, default pool `varlibqubes` (`file-reflink`).
- dom0: kernel 6.18.51-1.qubes.fc41, Xen 4.19.5, `qubes-core-dom0-4.3.51-1`, `qubes-utils-4.3.19-1`, `systemd-udev-256.17-1`, `loop.max_part=0` (`u25vb-vb01.txt`, `u25vb-vb08.txt`). This is the ISO state; dom0 was not updated. `qubes-core-dom0-linux-4.3.26-1` and `qubes-utils-4.3.19-1` are the versions in the `current` repository on the test day (`09-repo-versions.txt`).
- Packages, all built from tag `v4.3.26` in a Fedora 41 container except the official one:

| Build | Package release | sha256 |
|---|---|---|
| official, signed (`rpm -K` OK) | 4.3.26-1 | `eb50504d53bc16307acd5d6785e66d0128602ddbbc9b459e17d84d2da285df07` |
| the audit's 3-line rule (`ACTION=="change", ENV{DEVTYPE}=="disk", TEST!="loop/backing_file"`) | 4.3.26-1.2.u25ver | `8a20e2837c63576bedb8326f91480a640bc04b9f9e90d194d62c74f5c2f9f5a9` |
| draft #246, one commit, unchanged | 4.3.26-1.3.pr246 | `9a2dd2551c05ae6d7a9e8b84f596e8ba0ff43da341dcc3968e13cc3f5eca68f1` |
| #246 plus the whole-device check | 4.3.26-1.4.pr246d | `b911b2d161001bcda73d5c87023c3cb43ff1ee20511dfe39aab301668ec1854d` |
| #246 plus the whole-device check and `ATTRS` | 4.3.26-1.5.pr246e | `0ea87c972dbe4f455a9454d6fcba81a181b49427542ed141a4644cb22bfa7bf3` |

## The steps

1. Four image files are attached with `losetup -f --show` and appear in `qvm-block list`.
2. They are detached with `losetup -d`.
3. A qube starts. Its root, private and volatile volumes take the freed loop numbers.
4. The entry with the number of its private volume is attached read-only to a second qube, which tries to read a marker file the first qube wrote.

Official package (`u25vb-vb02v2.txt`):

```
RESULT [ARM 1 baseline: official qubes-core-dom0-linux-4.3.26-1]: stale entries after losetup -d = 4 of 4; attach of dom0:loop5 rc=0; the other qube read: xvdi    2G 1 VER-VICTIM-PRIVATE-MARKER
```

Draft #246 (`u25vb-vb05-pr246.txt`):

```
qvm-block: error: backend vm dom0 doesn't expose block device 'loop5'
RESULT [ARM 4: draft PR #246, unchanged: qubes-core-dom0-linux-4.3.26-1.3.pr246]: stale entries after losetup -d = 0 of 4; attach of dom0:loop5 rc=1; the other qube read: nothing
```

The same four steps for the other builds: 3-line rule and the official package again in `u25vb-vb02v2.txt`, the whole-device variant in `u25vb-vb08.txt` part A, the `ATTRS` variant in `u25vb-vb10.txt`.

## The tests of #805

`qubes/tests/integ/devices_block.py` from the head of #805 (cea12687) was copied next to the installed one and its dom0 class `TC_00_List` was run one test at a time, with qubesd stopped and the device list cleared before each test. Results for four builds are in `u25vb-vb08.txt` part B, for the `ATTRS` variant in `u25vb-vb10.txt`, and test_003 with and without the `settle` in `u25vb-vb09.txt` part 1:

```
================ draft #246 (1.3.pr246) ================
[...]
   test_003_list_loop_detached, as in #805: FAILED (failures=1) (rc=1)
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_003_list_loop_detached, with udevadm settle after losetup -d: OK (rc=0)
```

## Partitions

`u25vb-vb05-pr246.txt`, `u25vb-vb08.txt` part A and `u25vb-vb10.txt` attach the same partitioned image with `losetup -P` from three places: a normal directory, a directory marked `.qubes-exclude-block-devices`, and a qube's directory under `/var/lib/qubes/appvms/`. With #246 the partition was listed in all three:

```
-- D4 the same image under a qube's directory (path matches */appvms/*/*.img*): /var/lib/qubes/appvms/e2e-u25v-victim/ver-part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   qvm-block:
dom0:loop4p1  sub-device of dom0:loop4  
```

This needs a partition scan of such an image in dom0, for example `losetup -P`. The test did that by hand (`loop.max_part=0` here); whether anything on a normal system does it was not checked. #246 also sets the export flag on `add` events of unused loop nodes (case D1 in the same logs).

## Other checks

- The audit's 3-line rule also passed a list of normal-use checks (`u25vb-vb02v2.txt`, "MUST KEEP WORKING"): a user image is listed, attaches, reads back and disappears after detach; an image mounted in dom0 is not offered; a loop under device-mapper is hidden and comes back; a device detached while still attached to a qube is no longer listed once the qube lets go; volumes of running qubes, also in a second pool outside `/var/lib/qubes`, stay hidden; `udevadm verify` passes. These were not repeated for the #246 builds beyond the steps and tests above.
- If the freed loop number is bound to a qube's file before udev handles the detach, the stale entry stays with the 3-line rule and with #246, now pointing at that file (`u25vb-vb07.txt` part 3). This was forced by pausing udev's queue (`udevadm control --stop-exec-queue`) and was not seen otherwise.

## Not covered

- An LVM install. There qube volumes are thin LVs, so a freed loop number can only go to another loop device.
- Real hardware, UEFI.
- The other test classes of that test file, and the tests running under the project's own test runner.
- The helper change in qubes-linux-utils that the marker-file case would need.

## Notes on the raw logs

- `u25vb-vb07.txt` part 4 is a failed first attempt to start the #805 tests (wrong way to select a single test). The results are in `u25vb-vb08.txt` part B.
- `u25vb-vb07.txt` part 2, `u25vb-vb08.txt` parts C to E and `u25vb-vb09.txt` parts 2 and 3 belong to other checks made in the same lab.
- In `u25vb-vb02v2.txt` an entry `dom0:loop1 … photos-3.img` shows up before the first step. It is a stale entry left by an earlier run on the official package, the same bug.

## Files

- Steps and checks: `u25vb-vb01.txt`, `u25vb-vb02v2.txt`, `u25vb-vb05-pr246.txt`, `u25vb-vb07.txt`, `u25vb-vb08.txt`, `u25vb-vb09.txt`, `u25vb-vb10.txt`
- Rules tested: `qubes-core-admin-linux-0001-udev-detached-loop.patch` (the audit's 3-line rule), `qubes-core-admin-linux-pr246-crass.patch` (draft #246 as fetched), `qubes-core-admin-linux-pr246-with-disk-check.diff`, `qubes-core-admin-linux-pr246-partitions-follow-parent.diff` (both against `v4.3.26`), `qubes-core-admin-linux-pr246-suggestion-on-top.diff` (the two changed tokens on top of #246)
- Test file of #805 as run: `devices_block_pr805.py`
- Builds and versions: `00-iso-dl-verify.txt`, `06-mkpatch-build.txt`, `08-build-al-pr246.txt`, `09-build-al-pr246d.txt`, `10-build-al-pr246e.txt`, `09-repo-versions.txt`, `15-host-ksm.txt`
- Scripts: `scripts/`
- `traces.md`: the main runs in folded blocks
