# The udev helper for ZFS volumes answers "not a qube volume" when `zvol_id` fails

The udev helper in dom0 answers that a ZFS volume is not a qube volume when it can't look the volume up, and udev then probes the volume like a disk of dom0. A forced failure shows this code path. No failure was shown that a qube or normal use could cause, so no security impact was demonstrated. A search at the default timeout found none, but that negative result is unverified, because the search depends on timing and ran only with KSM on at the host.

Status: downgraded, `bug:low`, kept in this tracker. The verdict is on the [audit page](../../docs/audits/exp-u49-2026-12-14.md).

The helper is `zvol_is_qubes_volume`, from the package `qubes-core-dom0-linux`. The lookup is `zvol_id`, a program from OpenZFS.

## The value that decides

A udev rule first sets the property `QUBES_IS_PART_OF_QVM_POOL` to `1` for every ZFS volume, and then replaces it with the answer of the helper. With `1`, the next rule sets the two flags that make udev ignore the volume. With `0`, udev probes the volume and makes links for it. The rules are printed in [07-inspect-rules.log](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/07-inspect-rules.log), lines 3 to 8.

## Search for a failure at the default timeout

Second lab, packages as shipped, with the ZFS open timeout at its default of 1000 ms. These runs found no failure. They don't show that none can happen, because the search depends on timing and ran only in virtual machines with KSM on at the host.

| Scenario | Volumes | Seen | Log |
|---|---|---|---|
| volumes created one by one | 202 | none with the value `0`, and no `qvm-block` entry. This count looked only for `0`, so a volume with no value wouldn't show | [04-setup.log][l1], lines 76 to 78 |
| pool exported and imported again, with udev debug logging | 202 | all 202 had the value `1`. The helper printed `1` 202 times, and no run of the helper or of `zvol_id` failed | [09-f01-cycle-stock-1.log][l2], line 14, and [15-cycle-journal.log][l3], lines 9 to 14 |
| dom0 boot | 202 | all 202 had the value `1` | [07-after-boot-2.log][l4], line 11 |
| boot that also imports a second pool | 202 | all 202 had the value `1` | [07-after-boot-3-twopool.log][l5], line 11 |
| boot with the pool disk limited to 150 I/O operations per second, where the cache import took 71 seconds | 202 | all 202 had the value `1` | [07-after-boot-4-throttled.log][l6], lines 3, 5 and 11 |

The `SUMMARY` lines come from [obs-f01.sh](scripts/obs-f01.sh). It counts every volume whose value is not `1`, volumes with no value included, and the count was 0 each time. [13-throttle.log](logs/13-throttle.log) is the reply of the virtual machine's monitor to the throttle command, and line 4 has the limit. The commands on the host are not published, because they name the host. [11-twopool-prep.log](logs/11-twopool-prep.log) lists the second pool of boots 3 and 4.

The first lab imported a pool with 44 volumes again at the default timeout. Its log reports 0 leaked volumes and 0 `qvm-block` entries afterwards ([12c-import-and-prep-reboot.log](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/12c-import-and-prep-reboot.log), lines 32 and 33). The script that counted them is not published.

## Forced failure

These are the second lab's runs in [14-f01-injected.log](logs/14-f01-injected.log). For each run, `zvol_id` was made to fail with exit code 1, as an open that times out would. The test volume holds an ext4 filesystem that a qube wrote, with the label `QUBE-WRITTE`.

| Run | Helper | Helper output | What udev did with the volume | Lines |
|---|---|---|---|---|
| 1 | as shipped | `0`, exit code 0 | probed it: `ID_FS_TYPE=ext4`, the qube's label, a link in `/dev/disk/by-label` and an entry in `qvm-block` | 7 to 11 |
| 2 | two lines changed | nothing, exit code 1 | kept it ignored: no filesystem type and no link | 15 to 33 |
| 3 | as shipped again, with `rpm -V` clean | not printed | probed it again and made the link again | 38 to 42 |

The two changed lines are an experiment, not a reviewed patch:

```text
  @@ -17,10 +17,10 @@
   ret=0
   dataset=$("$zvol_id" "$1") || ret=$?
   # Unclean exit from zvol_id.  Not a zvol.
  -if [ "$ret" != "0" ] ; then echo 0 ; exit ; fi
  +if [ "$ret" != "0" ] ; then exit 1 ; fi
   
   # No dataset corresponding to alleged volume device node.
  -if [ -z "$dataset" ] ; then echo 0 ; exit ; fi
  +if [ -z "$dataset" ] ; then exit 1 ; fi
```

The `qvm-block` entry from run 1 stayed through every later step, including run 2 (lines 14, 34 and 37). A device with the ignore flag is skipped by the udev rule that feeds `qvm-block`, so that rule doesn't take the entry out ([07-inspect-rules.log](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/07-inspect-rules.log), line 68). The change therefore stops the probing, but it doesn't clean up after an earlier failure.

## What the first lab adds

These tests are in [11-helper-failure-modes.log](first-lab/logs/11-helper-failure-modes.log), on the packages as shipped.

- Test 11B forced the same failure on four volumes that hold RAID, LVM, Btrfs and ZFS data, and udev probed all four (lines 97 to 100). One carried the UUID of a Btrfs filesystem that the test had mounted in dom0. The link for that UUID in `/dev/disk/by-uuid` then pointed at the qube's volume (line 121). udev also made a link in `/dev/disk/by-id` for the volume with the LVM data (line 117).
- Test 11A gave a qube volume `volmode=full` by hand. The kernel then created partition devices, and the helper answered `0` for partitions 1 to 9 (lines 11 to 19). The storage driver sets `volmode=dev` on the containers it creates, so their volumes have no partition devices.
- Test 11C created 24 volumes at once with the open timeout set to 1 ms, which is not the default. One volume, `zd304`, ended with no value at all, and `qvm-block` listed nothing (lines 160 to 162). The log calls this "NATURAL FAIL-OPEN", which is the wording of the script for a run at that setting.
- Test 11D shows the opposite error for volumes that belong to dom0 itself. The helper fails on partitions 10 to 15 and on a volume whose dataset name has a space, so dom0 hides them (lines 172 to 186).

Two more logs record a later run of the first lab with three unreviewed prototype changes installed: [13-verify-patches-and-regression.log](first-lab/logs/13-verify-patches-and-regression.log) and [13b-finish-patch3-and-regression.log](first-lab/logs/13b-finish-patch3-and-regression.log). The prototypes are not published. The journal in the second log has `zd304: Failed to process device, ignoring: Unknown error 512` at the time of test 11C (line 12). A processing error and a missing value don't show which rule ran last, so test 11C doesn't show the helper answering `0`. In the first log, a repeat of the burst prints `0 leaked!` in its heading and then reports one volume (lines 35 to 38).

## Source

These points were read on the main branch of qubes-core-admin-linux at commit `f2120f69`. The release branch for 4.3 has the same files.

- `11-qubes-ignore-zvol-devices.rules` first marks every ZFS volume as a qube volume. Its comment says: "If we cannot determine if a zvol is a Qubes volume, assume it is a Qubes volume." The helper then replaces that mark with its answer.
- The helper prints `0` and exits with 0 when `zvol_id` fails, in lines 17 to 20. Line 23 does the same for an empty dataset name.
- The dracut module `90qubes-udev` doesn't install this rule. That matters only with `zfs-dracut`, which the tested systems don't have.

The helper came with [QubesOS/qubes-core-admin-linux#118](https://github.com/QubesOS/qubes-core-admin-linux/pull/118) in 2023. In that review the maintainer asked for `set -e` and [explained](https://github.com/QubesOS/qubes-core-admin-linux/pull/118#discussion_r1126991925): "The point of `set -e` is about unexpected errors, not expected ones. For example if getting the dataset fails for some reason." The explicit branch for a failed `zvol_id` undoes that for this one error.

## Setup

| | |
|---|---|
| System | second lab: Qubes OS 4.3.2 in a KVM virtual machine, with KSM on at the host |
| dom0 | kernel 6.18.66-2.qubes.fc41, Xen 4.19.6-7, `qubes-core-dom0-linux` 4.3.26-1, `systemd-udev` 256.17-1 ([04-setup.log][l1], lines 14 to 28) |
| ZFS | `zfs` 2.4.4-1.fc41 from `qubes-dom0-current` |
| Volumes | the private volumes of two test qubes on the ZFS pool, and 200 small stand-in volumes (the same log, lines 66 to 75) |

The stand-in volumes are laid out like the private volumes of qubes, and each has an ext4 filesystem. The boot and cycle logs print the same hash of the installed helper as the setup log.

First lab: Qubes OS 4.3.2. Its failure-mode tests ran in the same boot as the isolation checks, whose logs print the same package versions. One example is line 571 of [08-create-qube-and-baseline.log](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/logs/08-create-qube-and-baseline.log).

The search for a natural failure depends on timing. It ran only in KVM virtual machines with KSM on at the host, so its negative result is unverified, and a system without KSM or real hardware could come out differently.

## Not covered

- Real hardware, and a system without KSM for the search that depends on timing.
- Other ZFS versions. Both labs had 2.4.4.
- The system of [QubesOS/qubes-issues#10013](https://github.com/QubesOS/qubes-issues/issues/10013), whose `qvm-block` list shows many ZFS volumes. The numbers in its device names aren't multiples of 16, and those of every tested volume were, so that system probably differs from the tested ones. The cause of that report is not established.
- A system with `zfs-dracut`.

## Names in these files

The second lab's files use the role names listed in [the import record](../QubesOS__qubes-issues__zpool-import-qube-volumes/README.md#names-in-these-files). The first lab's files use the names listed in [the isolation record](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/README.md#names-in-these-files). Nothing else in the logs is changed.

## Files

- [07-after-boot-2.log](logs/07-after-boot-2.log), [07-after-boot-3-twopool.log](logs/07-after-boot-3-twopool.log) and [07-after-boot-4-throttled.log](logs/07-after-boot-4-throttled.log): the three boots of the second lab
- [07-after-boot.sh](scripts/07-after-boot.sh) and [obs-f01.sh](scripts/obs-f01.sh): the scripts that wrote the boot logs
- [09-f01-cycle-stock-1.log](logs/09-f01-cycle-stock-1.log): the export and import cycle
- [15-cycle-journal.log](logs/15-cycle-journal.log) and [15-cycle-journal.sh](scripts/15-cycle-journal.sh): the journal count of that cycle
- [11-twopool-prep.log](logs/11-twopool-prep.log): the second pool
- [13-throttle.log](logs/13-throttle.log): the reply to the throttle command
- [14-f01-injected.log](logs/14-f01-injected.log): the forced failure
- [first-lab/logs](first-lab/logs/): the failure modes, and the run with prototypes installed

The published scripts only print state. The scripts that set up the volumes, made `zvol_id` fail, changed the helper or installed the prototypes are not published, and neither are the prototypes. The run with prototypes also replaced installed files, such as the sudo configuration. The second lab's setup log is in [the import record](../QubesOS__qubes-issues__zpool-import-qube-volumes/README.md). For the first lab, the rules are in log `07` and the import of 44 volumes is in log `12c`, both in [the isolation record](../QubesOS__qubes-core-admin__zfs-pool-isolation-checks/README.md).

[l1]: ../QubesOS__qubes-issues__zpool-import-qube-volumes/logs/04-setup.log
[l2]: logs/09-f01-cycle-stock-1.log
[l3]: logs/15-cycle-journal.log
[l4]: logs/07-after-boot-2.log
[l5]: logs/07-after-boot-3-twopool.log
[l6]: logs/07-after-boot-4-throttled.log

Models used: finding by Claude Fable 5.2, Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
