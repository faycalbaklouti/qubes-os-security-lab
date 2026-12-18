# Detached dom0 loop devices stay in `qvm-block` (QubesOS/qubes-issues#7000)

A dom0 loop device that was detached stays in the block device list under its old file name. After `sudo losetup -d`, `qvm-block list` still shows it. On a Btrfs install every qube volume is a loop device as well, so the next qube that starts takes the freed numbers, and the stale entry then stands for one of its volumes. In this check on a fresh Qubes OS R4.3.2 install on Btrfs, attaching that entry gave a second qube read access to the first qube's private volume. Nobody outside dom0 can trigger this: someone in dom0 has to attach the stale entry. The runs were on 13 December 2026, and the main logs are [`u25vb-vb02v2.txt`](u25vb-vb02v2.txt) and [`u25vb-vb08.txt`](u25vb-vb08.txt).

The target is `system-config/00-qubes-ignore-devices.rules` in QubesOS/qubes-core-admin-linux, the same file on tag `v4.3.26` and on `main` f2120f69. An open draft, [QubesOS/qubes-core-admin-linux#246](https://github.com/QubesOS/qubes-core-admin-linux/pull/246) (head 821b1e47), already fixes the bug. It was built and tested here next to the audit's own patch. On 14 December 2026 the audit posted these results as [a review on #246](https://github.com/QubesOS/qubes-core-admin-linux/pull/246#pullrequestreview-6324499544), with [an inline suggestion](https://github.com/QubesOS/qubes-core-admin-linux/pull/246#discussion_r4908161024) that makes the two changes of the last build below. #246 was still an open draft on 18 December 2026.

## Result

Five builds of qubes-core-dom0-linux 4.3.26 went through the same steps:

| Build | Package release |
|---|---|
| official, signed (`rpm -K` OK), before and again afterwards | 4.3.26-1 |
| the audit's 3-line rule | 4.3.26-1.2.u25ver |
| draft #246, one commit, unchanged | 4.3.26-1.3.pr246 |
| #246 with `ENV{DEVTYPE}=="disk"` added to its rule | 4.3.26-1.4.pr246d |
| #246 with that, and `ATTRS` instead of `ATTR` in the existing rule | 4.3.26-1.5.pr246e |

The audit's 3-line rule is `ACTION=="change", ENV{DEVTYPE}=="disk", TEST!="loop/backing_file"`.

| Build | Stale entries | Attach | #805 tests |
|---|---|---|---|
| official | 4 of 4 | works: the other qube read the first qube's marker | 7 of 9 |
| 3-line rule | 0 | refused | 8 of 9 |
| #246 | 0 | refused | 9 of 9 |
| #246 + disk check | 0 | refused | 8 of 9 |
| #246 + disk check + ATTRS | 0 | refused | 9 of 9 |

"Stale entries" counts the entries left in `qvm-block list` after `losetup -d`, and "Attach" is the attach of the reused number. The #805 tests are the dom0 list tests of QubesOS/qubes-core-admin#805. With the official package test_003 and test_020 fail. With the 3-line rule, and with #246 plus the disk check, test_020 fails.

Partitions listed in dom0 by image location:

| Build | In a qube's directory | In an excluded directory |
|---|---|---|
| official | not listed | not listed |
| 3-line rule | not listed | not listed |
| #246 | listed | listed |
| #246 + disk check | not listed | not listed |
| #246 + disk check + ATTRS | not listed | listed |

The excluded directory is one marked `.qubes-exclude-block-devices`.

The test counts use one change to test_003 of #805: `udevadm settle` after `losetup -d`. As written, the test failed with every build, fixed or not ([`u25vb-vb08.txt`](u25vb-vb08.txt) part B, [`u25vb-vb09.txt`](u25vb-vb09.txt) part 1). The likely reason is that it reads the device list before udev has handled the detach.

- #246 fixes #7000 and passes all nine tests once test_003 waits for udev. The audit's 3-line rule also fixes #7000, but it duplicates #246 and leaves test_020 failing like the official package.
- #246 has one side effect. A loop partition has no `loop/backing_file` attribute of its own, so its rule marks every loop partition for export, also when the image is in a qube's directory or in a directory marked `.qubes-exclude-block-devices`. With the official package no loop partition was listed in dom0 in these runs.
- The last build keeps the qube-directory exclusion for partitions and still passes all nine tests. The marker-file case stays open in every build that lists partitions, because the helper `udev-block-add-change` (qubes-linux-utils) reads `/sys/block/loopNp1/loop/backing_file`, which does not exist for a partition.

These were live runs on Qubes OS 4.3.2 as a KVM guest, and the packages were installed as RPMs in dom0. KSM was on in the host ([`15-host-ksm.txt`](15-host-ksm.txt)), which can change timing and memory use but not the device lists checked here. The one race in this record was forced by pausing udev's queue, not timed.

## The steps

1. Four image files are attached with `losetup -f --show` and appear in `qvm-block list`.
2. They are detached with `losetup -d`.
3. A qube starts. Its root, private and volatile volumes take the freed loop numbers.
4. The entry with the number of its private volume is attached read-only to a second qube, which tries to read a marker file the first qube wrote.

Official package ([`u25vb-vb02v2.txt`](u25vb-vb02v2.txt)):

```text
RESULT [ARM 1 baseline: official qubes-core-dom0-linux-4.3.26-1]: stale entries after losetup -d = 4 of 4; attach of dom0:loop5 rc=0; the other qube read: xvdi    2G 1 VER-VICTIM-PRIVATE-MARKER
```

Draft #246 ([`u25vb-vb05-pr246.txt`](u25vb-vb05-pr246.txt)):

```text
qvm-block: error: backend vm dom0 doesn't expose block device 'loop5'
RESULT [ARM 4: draft PR #246, unchanged: qubes-core-dom0-linux-4.3.26-1.3.pr246]: stale entries after losetup -d = 0 of 4; attach of dom0:loop5 rc=1; the other qube read: nothing
```

The same four steps for the other builds: the 3-line rule and the official package again in [`u25vb-vb02v2.txt`](u25vb-vb02v2.txt), the whole-device variant in [`u25vb-vb08.txt`](u25vb-vb08.txt) part A, and the `ATTRS` variant in [`u25vb-vb10.txt`](u25vb-vb10.txt).

## The tests of #805

`qubes/tests/integ/devices_block.py` from the head of #805, cea12687, was copied next to the installed one ([`devices_block_pr805.py`](devices_block_pr805.py)). Its dom0 class `TC_00_List` was run one test at a time, with qubesd stopped and the device list cleared before each test. The results for four builds are in [`u25vb-vb08.txt`](u25vb-vb08.txt) part B, for the `ATTRS` variant in [`u25vb-vb10.txt`](u25vb-vb10.txt), and test_003 with and without the `settle` in [`u25vb-vb09.txt`](u25vb-vb09.txt) part 1:

```text
================ draft #246 (1.3.pr246) ================
[...]
   test_003_list_loop_detached, as in #805: FAILED (failures=1) (rc=1)
        AssertionError: Device dom0:loop0::0 (/tmp/test.img) should not be listed after detaching
   test_003_list_loop_detached, with udevadm settle after losetup -d: OK (rc=0)
```

## Partitions

[`u25vb-vb05-pr246.txt`](u25vb-vb05-pr246.txt), [`u25vb-vb08.txt`](u25vb-vb08.txt) part A and [`u25vb-vb10.txt`](u25vb-vb10.txt) attach the same partitioned image with `losetup -P` from three places: a normal directory, a directory marked `.qubes-exclude-block-devices`, and a qube's directory under `/var/lib/qubes/appvms/`. With #246 the partition was listed in all three:

```text
-- D4 the same image under a qube's directory (path matches */appvms/*/*.img*): /var/lib/qubes/appvms/e2e-u25v-victim/ver-part.img
   /dev/loop4: DEVTYPE=disk DM_UDEV_DISABLE_DISK_RULES_FLAG=1
   /dev/loop4p1: DEVTYPE=partition DM_UDEV_DISABLE_DISK_RULES_FLAG=1 QUBES_EXPORT_BLOCK_DEVICE=1
   qvm-block:
dom0:loop4p1  sub-device of dom0:loop4  
```

This needs a partition scan of such an image in dom0, for example `losetup -P`. The test did that by hand (`loop.max_part=0` here). Whether anything on a normal system does it was not checked. #246 also sets the export flag on `add` events of unused loop nodes (case D1 in the same logs).

## Other checks

- The audit's 3-line rule also passed a list of normal-use checks ([`u25vb-vb02v2.txt`](u25vb-vb02v2.txt), "MUST KEEP WORKING"). A user image is listed, attaches, reads back and disappears after detach. An image mounted in dom0 is not offered. A loop under device-mapper is hidden and comes back. A device detached while still attached to a qube is no longer listed once the qube lets go. Volumes of running qubes, also in a second pool outside `/var/lib/qubes`, stay hidden. `udevadm verify` passes. These were not repeated for the #246 builds beyond the steps and tests above.
- The freed loop number can be bound to the file of a qube before udev handles the detach. Then the stale entry stays with the 3-line rule and with #246, and it now points at that file ([`u25vb-vb07.txt`](u25vb-vb07.txt) part 3). This was forced by pausing udev's queue (`udevadm control --stop-exec-queue`) and was not seen otherwise.

## Setup

- R4.3.2 from the official ISO, with the installer layout Btrfs and the default pool `varlibqubes` (`file-reflink`). The ISO has sha256 `13bc750b4635939acf68e37994c57e200e2a0035e6ad43fc917d239fdc726776`, and its signature was checked ([`00-iso-dl-verify.txt`](00-iso-dl-verify.txt)).
- dom0: kernel 6.18.51-1.qubes.fc41, Xen 4.19.5, `qubes-core-dom0-4.3.51-1`, `qubes-utils-4.3.19-1`, `systemd-udev-256.17-1`, `loop.max_part=0` ([`u25vb-vb01.txt`](u25vb-vb01.txt), [`u25vb-vb08.txt`](u25vb-vb08.txt)). This is the ISO state, and dom0 was not updated. `qubes-core-dom0-linux-4.3.26-1` and `qubes-utils-4.3.19-1` are the versions in the `current` repository on the test day ([`09-repo-versions.txt`](09-repo-versions.txt)).
- All packages except the official one were built from tag `v4.3.26` in a Fedora 41 container ([`06-mkpatch-build.txt`](06-mkpatch-build.txt), [`08-build-al-pr246.txt`](08-build-al-pr246.txt), [`09-build-al-pr246d.txt`](09-build-al-pr246d.txt), [`10-build-al-pr246e.txt`](10-build-al-pr246e.txt)).

<details><summary>sha256 of the five packages, as the logs print them</summary>

From [`u25vb-vb08.txt`](u25vb-vb08.txt), lines 7 to 10, and [`u25vb-vb10.txt`](u25vb-vb10.txt), line 6:

```text
eb50504d53bc16307acd5d6785e66d0128602ddbbc9b459e17d84d2da285df07  /root/ver/qubes-core-dom0-linux-4.3.26-1.fc41.x86_64.rpm
8a20e2837c63576bedb8326f91480a640bc04b9f9e90d194d62c74f5c2f9f5a9  /root/ver/qubes-core-dom0-linux-4.3.26-1.2.u25ver.fc41.x86_64.rpm
9a2dd2551c05ae6d7a9e8b84f596e8ba0ff43da341dcc3968e13cc3f5eca68f1  /root/ver/qubes-core-dom0-linux-4.3.26-1.3.pr246.fc41.x86_64.rpm
b911b2d161001bcda73d5c87023c3cb43ff1ee20511dfe39aab301668ec1854d  /root/ver/qubes-core-dom0-linux-4.3.26-1.4.pr246d.fc41.x86_64.rpm
0ea87c972dbe4f455a9454d6fcba81a181b49427542ed141a4644cb22bfa7bf3  /root/ver/qubes-core-dom0-linux-4.3.26-1.5.pr246e.fc41.x86_64.rpm
```

</details>

## Not covered

- An LVM install. There qube volumes are thin LVs, so a freed loop number can only go to another loop device.
- Real hardware, and UEFI.
- The other test classes of that test file, and the tests running under the project's own test runner.
- The helper change in qubes-linux-utils that the marker-file case would need.

## Notes on the raw logs

- [`u25vb-vb07.txt`](u25vb-vb07.txt) part 4 is a failed first attempt to start the #805 tests, with a wrong way to select a single test. The results are in [`u25vb-vb08.txt`](u25vb-vb08.txt) part B.
- `u25vb-vb07.txt` part 2, `u25vb-vb08.txt` parts C to E and `u25vb-vb09.txt` parts 2 and 3 belong to other checks made on the same test system.
- In `u25vb-vb02v2.txt` an entry `dom0:loop1 … photos-3.img` shows up before the first step. It is a stale entry left by an earlier run on the official package, the same bug.

## Files

| File | What it holds |
|---|---|
| `u25vb-vb01.txt`, `u25vb-vb02v2.txt`, `u25vb-vb05-pr246.txt`, `u25vb-vb07.txt`, `u25vb-vb08.txt`, `u25vb-vb09.txt`, `u25vb-vb10.txt` | the steps and checks |
| [qubes-core-admin-linux-0001-udev-detached-loop.patch](qubes-core-admin-linux-0001-udev-detached-loop.patch) | the audit's 3-line rule |
| [qubes-core-admin-linux-pr246-crass.patch](qubes-core-admin-linux-pr246-crass.patch) | draft #246 as fetched |
| [qubes-core-admin-linux-pr246-with-disk-check.diff](qubes-core-admin-linux-pr246-with-disk-check.diff), [qubes-core-admin-linux-pr246-partitions-follow-parent.diff](qubes-core-admin-linux-pr246-partitions-follow-parent.diff) | the two variants, both against `v4.3.26` |
| [qubes-core-admin-linux-pr246-suggestion-on-top.diff](qubes-core-admin-linux-pr246-suggestion-on-top.diff) | the two changed tokens on top of #246 |
| [devices_block_pr805.py](devices_block_pr805.py) | the test file of #805 as run |
| `00-iso-dl-verify.txt`, `06-mkpatch-build.txt`, `08-build-al-pr246.txt`, `09-build-al-pr246d.txt`, `10-build-al-pr246e.txt`, `09-repo-versions.txt`, `15-host-ksm.txt` | builds and versions |
| [scripts/](scripts/) | the scripts |
| [traces.md](traces.md) | the main runs in folded blocks |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
