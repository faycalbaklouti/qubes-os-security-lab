# Block and PCI timings for qubes-core-admin #1047

Block listings were nearly eight times faster on #1047 with 30 qubes
running, including dom0. The median warm `qvm-block ls` fell from 2,938 ms
on `main` to 369 ms on #1047. On `main`, `qubesd` scans domain XML for
each block device it lists. #1047 builds one attachment map per block
listing and caches PCI device and attachment lists.

In a separate run, `qvm-ls`
started 100 ms into a block attach and fell from 847 ms to 213 ms.
This measures block devices, not `qvm-usb attach` or GUI responsiveness.

## Test setup

The December 21, 2026 runs used nested Qubes OS 4.4.1 Rdevel (8 vCPUs,
32 GiB, Xen 4.22.0, libvirt 12.8.0). KSM was off on the
[host](raw/ksm-and-host.txt) and [in dom0](raw/dom0-final-rpms.txt).
There were 38 defined qubes, 50 USB storage block devices on `sys-usb`
and 23 PCI devices. The storage was exposed through the block-device
interface. `qvm-usb ls` listed no devices. The raw inventory
counters for block and PCI listings are one low: the commands omitted
headers when redirected, but the counting code skipped the first line.

| Build | `qubes-core-dom0` RPM release | Client and `python3-qubesadmin` RPM release |
|---|---|---|
| A: `main` | `4.4.1-1.r4main` (`fb2b66d8`) | `4.4.3-1.68` |
| B: #1047 | `4.4.1-1.r4pr1047` (`6685ba96`) | `4.4.3-1.68` |
| C: B plus #1046, #1049, #1050 and #1051 | `4.4.1-1.r4armc` (`4ac6a553`) | `4.4.3-1.68` |
| D: C plus client `main` and QubesOS/qubes-core-admin-client#541 | `4.4.1-1.r4armc` | `4.4.3-1.r4c541` (`02fced5e`) |

Both stacks merged without conflicts. See the [source commits](raw/rpms-SOURCE_COMMITS.txt),
[server merge log](raw/git-log-r4armc.txt), [client merge log](raw/git-log-r4c541.txt)
and [RPM checksums](raw/rpms-SHA256SUMS.txt).

## Listing with more PVH qubes

`sys-net` and `sys-usb` were HVM qubes at every level. There were 5, 7,
17 or 27 running PVH qubes, plus dom0. One paused PVH disposable did
not count as running. The main and #1047 builds alternated twice at
each level. For each command and build there were 20 first listings
after restart and 40 later listings. All saved listing outputs matched
byte for byte. The raw files include [the samples and outputs](raw/pvh/),
the [runner](raw/run_pvh.sh) and the [listing script](raw/bench_pvh_listings.py).

First-listing samples are in the `cold` field of each run's JSON.
Warm listings, median (min-max) in ms:

| Running | Command | `main` | #1047 |
|---:|---|---:|---:|
| 8 | `qvm-block ls` | 2,213 (2,117-2,281) | 352 (337-371) |
| 10 | `qvm-block ls` | 2,328 (2,267-2,448) | 364 (340-406) |
| 20 | `qvm-block ls` | 2,605 (2,531-3,493) | 368 (348-387) |
| 30 | `qvm-block ls` | 2,938 (2,804-5,539) | 369 (353-393) |
| 8 | `qvm-pci ls` | 966 (947-1,001) | 770 (742-817) |
| 10 | `qvm-pci ls` | 975 (945-1,030) | 776 (747-811) |
| 20 | `qvm-pci ls` | 991 (959-1,035) | 763 (739-800) |
| 30 | `qvm-pci ls` | 1,003 (972-1,364) | 761 (732-792) |

Neither build checks `virt_mode` for block or PCI listings or block
attach/detach.

## Booted HVM qubes versus qubes waiting at SeaBIOS

The [December 19 run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6154335b472051d98e6456cece1a7d00d4d7d358/proofs/QubesOS__qubes-core-admin__1047-first-listing/README.md)
had 24 HVM qubes (22 with no OS, plus `sys-net` and `sys-usb`), five PVH
qubes and dom0. Its warm block listing on `main` took 7.7 s. A separate
[three-way check](raw/hvm_mech/) held the count at 30 on the same
December 21 boot. Each cell for listing is the median of ten warm calls.

| Running mix, in addition to dom0 | Xen domains | Total guest CPU | `qvm-block ls` on `main` | On #1047 |
|---|---:|---:|---:|---:|
| 27 PVH, 2 HVM | 33 | 116% | 2,963 ms | 392 ms |
| 17 PVH, 12 booted HVM | 43 | 124% | 3,187 ms | 413 ms |
| 17 PVH, 2 booted HVM, 10 at SeaBIOS | 43 | 324% | 4,165 ms | 501 ms |

Replacing ten PVH qubes with booted HVM qubes raised the warm block
median on `main` by 7.5% and on #1047 by 5.4%. The firmware-only qubes
each used 14-15% of one vCPU over a 10 s sample. The comparison points
to that extra CPU load, not `virt_mode` validation, as the main reason
for the December 19 slowdown. See the [same-boot script](raw/check_hvm_mechanism.sh).

## `qvm-ls` during block attach and detach

On December 19 a background thread looped `qvm-ls --raw-list` while the
main thread attached and detached a block device, with 5 s pauses
between operations. The probe log pooled all calls and had no per-probe
timestamps. Aligning probe durations with the operation schedule puts
both peaks in the third detach: 3,335 ms on `main` and 3,209 ms on #1047.
They line up with the synchronous `detachDevice` call, but that run
did not profile libvirt directly.

On December 21 the [runner](raw/run_concurrent.sh) used the 27-PVH setup
above. It interleaved two rounds with at most three attach/detach cycles
per frontend boot. In method 2a the [client script](raw/bench_concurrent_m2.py)
started a single `qvm-ls` probe after 100 ms. In method 2b it probed in a loop
while the operation ran. Both methods tested default output and `--raw-list`.
All six single-shot probes for
each arm, operation and variant overlapped. The loop results are the
median of the highest overlapping call per operation.

| Probe, medians in ms | A: `main` | B: #1047 | C: server stack | D: server and client stack |
|---|---:|---:|---:|---:|
| Idle `qvm-ls` (12 samples) | 156.5 | 163.2 | 171.6 | 157.1 |
| 2a `qvm-ls` during attach | 847.2 | 212.6 | 199.1 | 199.7 |
| 2a `qvm-ls` during detach | 918.3 | 234.8 | 223.4 | 244.8 |
| 2a `qvm-ls --raw-list` during attach | 723.2 | 153.1 | 149.3 | 157.1 |
| 2a `qvm-ls --raw-list` during detach | 723.7 | 186.1 | 193.8 | 178.1 |
| 2b `qvm-ls` peak per attach | 923.5 | 269.0 | 261.0 | 291.4 |
| 2b `qvm-ls` peak per detach | 957.8 | 303.8 | 286.3 | 267.2 |
| 2b `qvm-ls --raw-list` peak per attach | 934.1 | 162.0 | 127.5 | 152.4 |
| 2b `qvm-ls --raw-list` peak per detach | 839.3 | 187.8 | 174.6 | 221.9 |

For the single-shot `qvm-ls`, attach ranged from 816.0 to 2,583.8 ms on
`main` and 196.1 to 416.5 ms on #1047. Detach ranged from 837.1 to
2,686.8 ms on `main` and 217.7 to 561.7 ms on #1047. Every arm's
sample counts, ranges and block operation times are in the
[summary](raw/concurrent-summary.json) and [raw samples](raw/concurrent/).

The four additional server PRs reduced the `qubesd` restart median from
778 ms on #1047 to 658 ms (1,346 ms on `main`, eight restarts per build).
This timed the restart until the Admin API answered. The interleaved
concurrency runs collected their own warm listing baselines, separate
from the scaling run. In A through D, warm block listings took
2,951, 400, 376 and 390 ms. PCI listings took 987, 779, 767 and 770 ms. #1047 accounts
for most of the gains in listings and concurrent calls. Adding the
new client did not show a clear gain for one-shot `qvm-ls`.
See the [restart samples](raw/hvm_mech/restart_armABC.json).

## What blocked `qubesd`

The [separate profile runs](raw/profile/) record the Admin API calls,
libvirt calls and event-loop delays. Values below are the ranges in
the [profile breakdown](raw/profile-breakdown.txt), not the client
medians above.

| During the block operation | A: `main` | B: #1047 | D: full stack |
|---|---:|---:|---:|
| `XMLDesc` calls, attach | 1,514 | 64 | 64 |
| `XMLDesc` calls, detach | 1,504 | 33 | 33 |
| `admin.vm.device.block.Available`, attach | 793-834 ms | 47-70 ms | 49-50 ms |
| `admin.vm.device.block.Available`, detach | 748-870 ms | 55-88 ms | 55-69 ms |
| Synchronous `attachDevice` | 38-62 ms | 43-46 ms | 48-50 ms |
| Synchronous `detachDevice` | 91-132 ms | 72-74 ms | 81-107 ms |
| Largest event-loop delay, attach | 796-839 ms | 71-76 ms | 75 ms |
| Largest event-loop delay, detach | 749-878 ms | 77-94 ms | 86-112 ms |

`admin.vm.List` took 1.2-3.0 ms in the profiles once it could run.
The client still asks `sys-usb` for all available block devices before
attaching or detaching one. That scan and the synchronous libvirt calls
can still delay the event loop. These tests do not establish that the
USB or GUI freeze in QubesOS/qubes-issues#9902 is fixed.

From this proof directory, replay the summaries without touching a VM:

```sh
python3 raw/summarize_concurrent.py raw/concurrent
python3 raw/analyze_profile.py raw/profile
```

The replay scripts and logs use anonymized qube names and paths.
The benchmark runners change RPMs and restart `qubesd`. Use a disposable
test system if rerunning them.

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Code inspection, December 19 trace reconstruction, RPM builds, benchmark harnesses, live measurements, `qubesd` profiling and collection of `FACTS-1047-BEN-R4.md` | `ai-gateway/gemini/gemini-4-neon` |
| Raw-sample cross-check, redaction, reply and proof page | `openai/gpt-6.2-sol` |
| Cross-family council review | `ai-gateway/gemini/gemini-4-neon` |

</details>

Written with AI assistance: the models built, ran and checked the benchmarks and wrote and reviewed this page. No manual testing was done.
