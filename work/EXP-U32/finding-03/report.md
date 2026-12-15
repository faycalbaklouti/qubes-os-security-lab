# Finding 03: a card with 120 partitions keeps dom0's udev busy for about 11 minutes

Status: reliability only (dom0 slowdown, no security impact), `tracker-only`: found in the lab, no user report.
Component: QubesOS/qubes-linux-utils `udev/udev-block-add-change` (main `a760ba7`), run for every dom0 block device
by `udev-qubes-block.rules`.

## What happens

The script is run once for each partition. For a partition it first re-runs itself for the parent disk
(`refresh_another`), and the parent run checks every partition of the disk (`lsblk` and a sysfs walk per partition).
So a disk with N partitions costs about N x N `lsblk` calls. A GPT card with 120 one-MiB partitions (`c01`) in the
SD reader made dom0 run `udev-block-add-change` 177 times and open the card's first partitions about 90 times each
(`lsblk`), keep the udev queue busy from 10:23 to about 10:34, and kill workers after the event timeout
(`Worker [...] processing SEQNUM=... killed`, `Spawned process '/usr/lib/qubes/udev-block-add-change' ... timed out
..., killing`). The kernel itself created all 120 partitions without errors.

Evidence: `poc/1022-c01-gpt-120-partitions/observe.txt` (nested lab, KSM on at L0; the emulated SD controller is slow,
so the 11 minutes overstate what real hardware would take, and the quadratic count is the point).

Why it's low: it only affects block devices in dom0 (USB disks are in sys-usb), the system recovers, and a user
would have to insert such a card. With the finding 02 rule the card still reaches this script (it's needed for
qvm-block), so finding 02 does not change this.

Possible fix (not written): refresh the parent once per batch, or have the parent run skip the per-partition
`is_used`/`is_attached` loop when it was started by `refresh_another`.
