# finding-02: an HVM can hang or abort its own stubdomain QEMU through IDE bus-master DMA

Two bugs in QEMU's DMA helpers. Status: confirmed on real QEMU builds; two-patch fix written and
tested; kept in the tracker. Not a security issue: the only thing an attacker can stop is its own
qube.

## What breaks

`dma_blk_cb()` in `system/dma-helpers.c` moves a guest's scatter/gather DMA through the block layer
in passes.

1. **A pass that maps only part of the list.** This happens when a target address has no RAM
   behind it and the bounce buffer QEMU uses for such addresses is busy. The mapped size may then
   not be a multiple of the block size. Kevin Wolf's 2014 commit `58f423fbd5` drops the unaligned
   tail, but `99868af3d0` (2016) turned the length around: since then `dma_blk_cb()` drops
   `QEMU_ALIGN_DOWN(size, align)` bytes, the aligned bulk, and keeps the remainder. The dropped
   mappings are never unmapped, and the cursor has already moved past them. When they hold the
   bounce buffer, it stays in use for good. The next pass maps nothing, the request waits for a
   map client that never runs, and the guest's DMA never finishes.
2. **Cancelling a request that waits for the bounce buffer.** `dma_aio_cancel()` deletes the
   bottom half and, since `539343c0a4` (2019), calls the completion callback, but it never frees
   the iovec or drops the request's reference. `bdrv_aio_cancel()` takes an extra reference and
   waits until only that one is left, so the cancel never returns, and the main loop lock stays
   held. `ide_bus_reset()` cancels pending DMA this way on every system reset.

A guest reaches bug 1 with an ATA READ DMA whose PRD table starts with a short RAM entry (174 bytes)
and continues at an address without RAM. On every stock build:

- the transfer never completes: bus-master status stays `0x01` (active), ATA status `0x58` (DRQ);
- a guest reset (`0x06` to port `0xcf9`) hangs QEMU for good, with its main thread in
  `bdrv_aio_cancel()` called from `ide_bus_reset()` (gdb);
- stopping the bus master instead aborts QEMU:
  `ide_cancel_dma_sync: Assertion 's->bus->dma->aiocb == NULL' failed`.

Bug 2 does not need bug 1. When another request legitimately holds the bounce buffer, a reset hangs
just the same (second reproducer below).

## Where

| | |
|---|---|
| Code | QEMU `system/dma-helpers.c`: `dma_blk_cb()` and `dma_aio_cancel()`, used by IDE, AHCI, scsi-disk and NVMe. Upstream code, not a Qubes patch. |
| Qubes R4.3.2 | `xen-hvm-stubdom-linux` 4.3.4: QEMU 9.0.2 with the `release4.3` queue at `45b6b86` |
| Qubes `main` | 4.4.0 at `33cfacf`: QEMU 11.1.3 with the `main` queue |
| Upstream | master `20c0565dea` (v11.2.0-rc4): both code blocks unchanged |
| Reachable from | HVM qubes whose emulated IDE disks are present: StandaloneVM HVMs without PV drivers (QEMU gets three `ide-hd` disks on two channels, `-drive if=ide,index=0..2`), and any HVM before its kernel unplugs the emulated disks. HVMs that boot the dom0-provided kernel, such as the default `sys-net` and `sys-usb`, unplug them at the start of boot (`../devset/`, v4 qtree), so they are not exposed afterwards. ATAPI CD-ROM DMA does not use these helpers. |

## Threat model

As in finding-01: kernel-level code in an HVM attacks its own device model, no boundary is crossed,
and QEMU's policy calls a guest-kernel-triggered assert or abort "a self inflicted denial of
service" and "at most hardening bugs". A permanent hang falls in the same class. If it were ever
filed, the title suffix would be `[bug:low]`.

## How it was found

Every IDE job of the campaign (5 of 5) lost a worker to a hang that libFuzzer's `-timeout` could not
interrupt: QEMU's main thread blocks `SIGALRM` (signalfd). Each job ran until the outer `timeout`
killed it, 600 s after its budget (`campaign-origin/hung-ide-jobs.txt`). The earlier run attached
gdb to the three wave-3 workers at about 04:17 UTC. All three sat in `bdrv_aio_cancel()` called
from `ide_bus_reset()`, with the bounce buffer marked busy (`campaign-origin/gdb-notes-from-campaign.md`,
kept as written, with the model labels of that run). Nobody attached gdb to the wave-1 and wave-2
jobs, so for those two the same cause is likely but not shown. The qtest reproducers were written
in this run from that state.

## Reproducers

| Script | What it does |
|---|---|
| `poc/dma-control-ram.qtest` | control: READ DMA of 16 sectors into two RAM entries (174 + 8018 bytes) |
| `poc/dma-stall.qtest` | the same transfer with the second entry at `0xe0000000`, where there is no RAM; reads the status registers after it should have finished |
| `poc/dma-reset-hang.qtest` | the stall, then a guest reset (`0x06` to `0xcf9`) |
| `poc/dma-bmstop-assert.qtest` | the stall, then the guest clears the bus-master start bit |
| `poc/dma-race-reset.qtest` | no unaligned entry: the secondary channel's slow read (its disk has 5 s latency) holds the whole bounce buffer, the primary channel's 512-byte READ DMA to another address without RAM has to wait, then a guest reset |
| `poc/dma-race-bmstop.qtest` | the same race, then the primary bus master is stopped |

QEMU arguments: `-machine pc -nodefaults -m 512M -drive file=null-co://,file.read-zeroes=on,if=none,format=raw,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0`,
plus `-drive file=null-co://,file.read-zeroes=on,file.latency-ns=5000000000,if=none,format=raw,id=d1 -device ide-hd,drive=d1,bus=ide.1,unit=0`
for the race. `poc/run-qtest.sh` and `poc/qtest-replay.py` are the same tools as in finding-01. On a
hang, `qtest-replay.py` prints QEMU's main-thread stack with gdb after 20 s without an answer and
exits with 124.

## Results

"Four builds" means R4.3.2 as shipped (9.0.2 + `release4.3` queue), R4.3.2 plus the tracker's
published fixes (`r43fix`), Qubes `main` (11.1.3), and upstream master `20c0565dea`. Every cell held
on all four builds; the single-patch builds were made on master. Per-run detail:
`poc/results-table.md` and `poc/outputs/`.

| Case | stock (4 builds) | both patches (4 builds) | patch 1 only | patch 2 only |
|---|---|---|---|---|
| control, RAM only | completes (`0x04`, `0x50`) | completes | completes | completes |
| stall | stuck (`0x01`, `0x58`) | completes (`0x04`, `0x50`) | completes | stuck |
| reset during the stall | hang (exit 124) | reset returns | returns | returns |
| bus-master stop during the stall | abort (assertion) | clean | clean | abort |
| race: reset while waiting | hang (exit 124) | returns once the slow read ends (5 s) | hang | returns |
| race: bus-master stop while waiting | abort | abort, see "Not fixed" | abort | abort |

Stock master, the reset case:

```
> outb 0xcf9 0x06
  < OK
> clock_step 1000000
!! no reply within 20 s to command 26 (clock_step 1000000): QEMU stopped answering
!! QEMU main thread stack (gdb):
   #4  aio_poll (ctx=0x513000069200, blocking=<optimized out>) at ../util/aio-posix.c:724
   #5  bdrv_aio_cancel (acb=0x50e000002420) at ../block/io.c:3028
   #6  ide_bus_reset (bus=bus@entry=0x52b000001c80, kind=kind@entry=IDE_RESET_HARDWARE) at ../hw/ide/core.c:2574
   #7  piix_ide_reset (dev=<optimized out>) at ../hw/ide/piix.c:114
   #24 qemu_system_reset (reason=reason@entry=SHUTDOWN_CAUSE_GUEST_RESET) at ../system/runstate.c:714
```

Fixed master, same script: the transfer completes (`0x0004`, `0x0050`), and after the reset QEMU
answers again (`0x00ff` from the now unmapped bus-master BAR, `0x0050` from the ATA status port).

## Fix

`patch/0001-system-dma-helpers-keep-whole-blocks-when-only-part-.patch` and
`patch/0002-system-dma-helpers-release-the-request-when-cancelli.patch` are git format-patch on
master `20c0565dea`. Both apply unchanged to 9.0.2 and 11.1.3.

- Patch 1 gives the unaligned tail back properly. A new helper, `dma_blk_unmap_tail()`, unmaps the
  mappings that are dropped entirely, shortens the one that is kept in part (released later by
  `dma_blk_unmap()` as usual), and moves the cursor back so the next pass maps those bytes again.
  When less than one block could be mapped, the request goes out as it is, as the code does today,
  so every pass still makes progress and nothing loops.
- Patch 2 makes `dma_aio_cancel()` finish a waiting request with `dma_complete()`, which is what
  the other cancellation path ends up doing through `dma_blk_cb()`. It also stops an asynchronous
  cancel from leaking the request. 3 lines.

The single-patch columns above show that each patch fixes its own half and that both are needed.
`poc/dma-helpers-fix.py` is the script that applied the two changes to each tree.

## Not fixed: stopping the bus master while waiting for another request's bounce buffer

With both patches, `dma-race-bmstop` still aborts in `ide_cancel_dma_sync()`. That function drains
the channel's drives and then asserts that the DMA is gone. A request that waits for a bounce buffer
has no I/O in flight on its own channel, so the drain returns at once while the other channel's
request still holds the buffer. The IDE code would need to choose here: wait for that other request,
or cancel the waiting one and accept the partial transfer that the function's comment wants to
avoid. That is a design decision for the IDE maintainers, so no patch is proposed. It is the same
class of bug (guest self-DoS in its own stubdomain) and needs real I/O latency to hit.

## Regression check

QEMU's own `tests/qtest/ide-test` gives the same result on each stock and fixed build:
13 of 13 (9.0.2 and r43fix), 19 of 19 (11.1.3), 28 of 28 with 1 skip (master, both stock and
fixed; the skipped case needs `QTEST_QEMU_IMG` for a qcow2 snapshot). The run includes
`bmdma/simple_rw`, `bmdma/trim`, `bmdma/trim_reset`, `bmdma/various_prdts`, `bmdma/no_busmaster`
and the CD-ROM DMA cases: `regression/ide-test.on-*.txt`.

## Duplicate check

- Tracker (`0552b45`): no finding for `dma_blk_cb`, `dma_aio_cancel` or `qemu_iovec_discard_back`;
  the only hit lists these functions as an audited entry point
  (tracker file `verification/full-tcb-proof-2026-12-10/entry_points/track-02-entry-points.json`).
- Upstream: both blocks unchanged on master; `git log -S` shows `58f423fbd5` (2014),
  `99868af3d0` (2016) and `539343c0a4` (2019) as the only changes to them
  (`../verification/upstream-history.md`).
- Web search: no report of either bug. Launchpad 1878255 (2020) was a different abort in
  `bdrv_aio_cancel()`, for ENOMEDIUM requests, fixed by "block: fix bdrv_aio_cancel() for ENOMEDIUM
  requests". The 2023 fix that cancels IDE DMA before resetting state (CVE-2023-5088) is in all four
  builds.
- The IDE NULL-AddressSpace crashes from the same campaign are a different, already published bug
  (advisory 46; see `../SUMMARY.md`).

## Where it belongs, and why it is not sent

The bugs and the fix belong to upstream QEMU, not to Qubes' patch queue. They are not sent, for the
same reasons as finding-01: not security under the Qubes or QEMU policy, found by fuzzing with no
user report, and QEMU's `docs/devel/llm-usage.rst` requires a human to file the report and write the
commit messages.

## Evidence tier and limits

Real QEMU binaries built with ASan and UBSan (shipped 9.0.2 + Qubes `release4.3` queue, 11.1.3 +
`main` queue, upstream master), driven with qtest on aws2 (boot_id
`03c1f25f-f96a-42fc-a8fb-568056a3ad7b`), plus the earlier run's live gdb inspection of three hung
fuzzer workers. The 9.0.2 runs use the campaign's UBSan suppression file (`function:*`,
`alignment:*`) because that clang flags QEMU 9.0.2's lock wrappers at startup. Not run inside a live
Qubes HVM, where the disk is a real block device in the stubdomain rather than `null-co`. By the
same code path, a dropped mapping that is guest RAM instead of the bounce buffer would leak a
mapping reference and skip data instead of hanging; that case was not tested.
