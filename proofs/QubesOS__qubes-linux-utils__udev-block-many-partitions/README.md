# A card with 120 partitions kept udev in dom0 busy for 11 minutes in one test

An SD card with 120 partitions kept the udev queue in dom0 busy for about 11 minutes in one emulated test, and udev killed some of its workers along the way. dom0 recovered by itself. This is a reliability bug. No security impact was shown, and it was not sent upstream.

The cause is a Qubes helper script that udev in dom0 runs for every block device. For a partition, the script first runs itself again for the whole disk, and that run checks every partition of the disk. Reading the script shows that the work grows with the square of the partition count.

## What was observed

The card was a GPT disk with 120 partitions of 1 MiB each, inserted into the reader at 10:22:56 UTC while dom0 ran. The kernel created all 120 partitions at once and logged no error.

udev then worked through 121 events, one for the disk and one for each partition. It finished the last one 11 minutes and 24 seconds after the kernel had announced the devices (`logs/1022-c01-gpt-120-partitions/udev-monitor.txt`, timestamps 12954 and 13638).

The record keeps the last 100 journal lines, from 10:28:24 to 10:34:08. They report slow workers, a script timeout and 18 killed workers (`observe.txt` in the same folder). Earlier lines are not in the record, so 18 is a lower bound. `[...]` stands for lines that are left out:

```text
2026-12-14T10:28:24+00:00 dom0 systemd-udevd[1022]: mmcblk0p59: Worker [44545] processing SEQNUM=4011 is taking a long time
[...]
2026-12-14T10:28:42+00:00 dom0 (udev-worker)[20885]: mmcblk0p33: Spawned process '/usr/lib/qubes/udev-block-add-change' [59230] timed out after 645ms, killing.
[...]
2026-12-14T10:28:52+00:00 dom0 systemd-udevd[1022]: mmcblk0p34: Worker [20893] processing SEQNUM=3986 killed
[...]
2026-12-14T10:34:08+00:00 dom0 (udev-worker)[68232]: mmcblk0p96: The event already takes longer (3min 1.360919s) than the timeout (3min), skipping execution of '/usr/lib/qubes/udev-block-add-change'.
```

Audit rules counted the script runs, and how often `lsblk` opened the first device nodes of the card:

```text
   90 lsblk /usr/bin/lsblk /dev/mmcblk0p1
   90 lsblk /usr/bin/lsblk /dev/mmcblk0p2
   90 lsblk /usr/bin/lsblk /dev/mmcblk0p3
   90 lsblk /usr/bin/lsblk /dev/mmcblk0p4
[...]
  177 /usr/bin/bash /usr/lib/qubes/udev-block-add-change
```

The audit rules watched only the disk and its first five partitions, so the later partitions have no count. After the card was pulled, dom0 had no leftover state (`after-removal.txt` in the same folder).

## Why the script does this

The script is [`udev-block-add-change`](https://github.com/QubesOS/qubes-linux-utils/blob/3272160ced6ab83cdb43549c19b9e0c049f52e13/udev/udev-block-add-change) from qubes-linux-utils. Qubes OS uses it to offer block devices to qubes.

- For a partition, the script runs itself again for the parent disk ([lines 85 to 87](https://github.com/QubesOS/qubes-linux-utils/blob/3272160ced6ab83cdb43549c19b9e0c049f52e13/udev/udev-block-add-change#L85-L87)).
- The run for the disk loops over all partitions and asks for each one whether it is in use ([lines 123 to 130](https://github.com/QubesOS/qubes-linux-utils/blob/3272160ced6ab83cdb43549c19b9e0c049f52e13/udev/udev-block-add-change#L123-L130)).
- To answer that, the script calls `lsblk` for each partition ([line 38](https://github.com/QubesOS/qubes-linux-utils/blob/3272160ced6ab83cdb43549c19b9e0c049f52e13/udev/udev-block-add-change#L38)).

One way to fix it would be to refresh the parent disk once for all its partitions. No patch was written.

## Why the impact is low

- Only block devices that dom0 handles are affected. On systems with a USB qube, that qube handles USB disks.
- dom0 recovers when udev has worked through the queue.
- The test system was emulated, with KSM on, so the duration on real hardware is unknown.

Reading the rules shows that this script still runs with the udev rule of the [SD card hardening note](../QubesOS__qubes-issues__2055-sd-udev/README.md): that rule doesn't touch the Qubes rule that starts the script. With the rule, `qvm-block` still offered every card and its partitions in those tests. A card with 120 partitions was not tried with the rule.

## The second run did not reproduce it

The independent second run tried a card with 32 partitions, but dom0 showed that card without partitions. `lsblk` printed two lines, the header and the disk, and the script ran twice:

```text
gpt32 lsblk lines: 2
udev-block-add-change execs: 2
lsblk execs: 3
```

These lines are at the top of `logs/run2/empty-slot-rebuild-and-boot.log` in the [SD card boot record](../QubesOS__qubes-issues__11407-sd-card/README.md). The second pass confirmed the finding from the script and a recount of the first log. It didn't reproduce the delay.

## Setup

Qubes OS 4.3.2, installed in a QEMU/KVM guest. KSM was on in the KVM host and Xen ran inside that guest, so the timing above is not a measurement for real hardware.

| Component | Version |
|---|---|
| dom0 kernel, Xen | `6.18.64-1.qubes.fc41`, 4.19.6 |
| Qubes packages | `qubes-utils-4.3.19-1.fc41`, `qubes-core-dom0-linux-4.3.26-1.fc41` |
| udev | `systemd-256.17-1.fc41` |
| Card reader | QEMU 8.2.2 `sdhci-pci` (PCI class 0805), bound to `sdhci-pci` in dom0 |

## How the run was done

The scripts ran on the KVM host. They insert the card over QMP and run commands in dom0 through a helper, so they need that test setup. They record how the run was done and are not a kit to run elsewhere.

1. `scripts/mkcards.sh` built a first image of the card, but it was blank: dom0 saw no partitions on it at 10:18 UTC (`logs/1018-c01-first-image/observe.txt`). The image was then rebuilt with one `sgdisk` call, and `SHA256SUMS` has the hash of the rebuilt image.
2. `cardseq.sh` inserted the rebuilt card, waited for `udevadm settle` with a timeout of 900 seconds and recorded the state of dom0 at 10:35:00 UTC, after udev had finished. `logs/cardseq-3.log` is its step log.
3. The journal and audit sections of `observe.txt` hold the results above.

`scripts/c01-rebuild-and-run.txt` has the rebuild command with its output and the command line of the run, copied from the record of the session that ran the test. Its comment lines, which start with `#`, were added to say where each command ran. This run used `u32-observe.sh` without its section on mmc card devices, which was added later.

## Not tested

- Real hardware.
- Other partition counts with partitions visible in dom0. The square growth comes from reading the script. Only the 120-partition test produced a result.
- An internal disk or another dom0 block device with many partitions.

## Files

The logs and scripts are as recorded, except for these replacements:

| In the files | Stands for |
|---|---|
| `/lab`, `/work`, `/root/test` | Paths of the test setup |
| `labhost`, `buildhost`, `the lab host` | Host names |
| `run 1` | The internal name of the run |

Names that contain `u32` or `U32` are tags of this audit's test programs and card images.

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, verification by Gemini 4 Neon, review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by Claude Fable 5.2 and Claude Opus 5.5.
