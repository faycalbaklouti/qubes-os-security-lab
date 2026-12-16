# QEMU DMA helpers: a partly mapped IDE DMA never completes, and a reset during it hangs QEMU for good

Two bugs in QEMU's scatter/gather DMA helpers, reached through IDE bus-master DMA. A guest kernel that starts a READ DMA whose descriptor table begins with a short RAM entry and continues at an address without RAM leaves that transfer stuck forever. A guest reset while it is stuck hangs QEMU with the main loop lock held, and stopping the bus master instead aborts it. A reset also hangs while a request waits for the bounce buffer that another request holds, with no short entry involved.

In Qubes OS this QEMU runs inside the qube's own Linux stubdomain, so a qube that runs kernel code can stop its own emulated hardware this way, and nothing else. Only HVMs whose emulated IDE disks are present are exposed: standalone HVMs without PV drivers, and any HVM before its kernel unplugs the emulated disks (HVMs that boot the dom0-provided kernel, such as the default `sys-net` and `sys-usb`, unplug them at the start of boot). That is a self-inflicted denial of service, outside the Qubes threat model and outside QEMU's own security policy. It is tracked as `bug:low` on the [audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md) and wasn't sent upstream, for the reasons given in the [EHCI proof](../qemu-project__qemu__ehci-invalid-qtd-pid-abort/README.md).

## What goes wrong

`dma_blk_cb()` in `system/dma-helpers.c` moves a guest's scatter/gather list through the block layer in passes.

1. A pass that maps only part of the list. This happens when a target address has no RAM behind it and the bounce buffer QEMU uses for such addresses is busy. The mapped size may then not be a multiple of the block size. Commit `58f423fbd5` (2014) drops the unaligned tail in that case, but `99868af3d0` (2016) turned the length around: since then the aligned bulk is dropped and the unaligned remainder kept. The dropped mappings are never unmapped and the cursor has already moved past them. When they hold the bounce buffer, it stays in use for good. The next pass maps nothing, the request waits for a map client that never runs, and the guest's DMA never finishes.
2. Cancelling a request that waits for the bounce buffer. `dma_aio_cancel()` deletes the bottom half and, since `539343c0a4` (2019), calls the completion callback, but it never frees the request's iovec or drops its reference. `bdrv_aio_cancel()` takes an extra reference and waits until only that one is left, so the cancel never returns. `ide_bus_reset()` cancels pending DMA this way on every system reset.

| | |
|---|---|
| Code | `system/dma-helpers.c`, `dma_blk_cb()` and `dma_aio_cancel()`: upstream QEMU code used by IDE, AHCI, scsi-disk and NVMe; not a Qubes patch |
| Qubes OS 4.3.2 | `xen-hvm-stubdom-linux` 4.3.4: QEMU 9.0.2 with the `release4.3` patch queue at `45b6b8687b08` |
| Qubes `main` | 4.4.0 at `33cfacfd50a1`: QEMU 11.1.3 with the `main` patch queue |
| Upstream | master `20c0565dea` (v11.2.0-rc4): both code blocks unchanged |

## How it was found

Every IDE job of the 13 December campaign (5 of 5) lost a worker to a hang that libFuzzer's timeout couldn't interrupt, because QEMU's main thread blocks the alarm signal. Each job ran until an outer timeout killed it, 600 s after its budget ([`campaign-origin/hung-ide-jobs.txt`](campaign-origin/hung-ide-jobs.txt)). At about 04:17 UTC, gdb showed that all three hung wave 3 workers sat in `bdrv_aio_cancel()` called from `ide_bus_reset()`, with the bounce buffer marked busy ([`campaign-origin/gdb-notes-from-campaign.md`](campaign-origin/gdb-notes-from-campaign.md), the triage note of that pass, kept as written with its model label). Waves 1 and 2 lacked gdb traces, so the same cause is likely but unproven.

## Reproducers

Six qtest scripts in [`poc/`](poc/), run with [`poc/run-qtest.sh`](poc/run-qtest.sh) and [`poc/qtest-replay.py`](poc/qtest-replay.py), which prints QEMU's main-thread stack with gdb after 20 s without an answer and exits with 124.

| Script | What it does |
|---|---|
| `dma-control-ram.qtest` | control: a READ DMA of 16 sectors into two RAM entries (174 + 8018 bytes) |
| `dma-stall.qtest` | the same transfer with the second entry at `0xe0000000`, where there is no RAM; then reads the status registers |
| `dma-reset-hang.qtest` | the stall, then a guest reset (`0x06` to port `0xcf9`) |
| `dma-bmstop-assert.qtest` | the stall, then the guest clears the bus-master start bit |
| `dma-race-reset.qtest` | no short entry: the secondary channel's slow read (its disk has 5 s of latency) holds the whole bounce buffer, the primary channel's 512-byte READ DMA to an address without RAM has to wait, then a guest reset |
| `dma-race-bmstop.qtest` | the same race, then the primary bus master is stopped |

QEMU arguments: `-machine pc -nodefaults -m 512M -drive file=null-co://,file.read-zeroes=on,if=none,format=raw,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0`, plus a second `null-co` drive with `file.latency-ns=5000000000` on `ide.1` for the race.

## Results

"Four builds" means Qubes OS 4.3.2 as shipped (9.0.2 + `release4.3` queue), 4.3.2 plus the tracker's published fixes (`r43fix`), Qubes `main` (11.1.3) and upstream master `20c0565dea`, each built with ASan and UBSan. Every cell held on all four builds. Single-patch builds used master. Per-run detail: [`poc/results-table.md`](poc/results-table.md) and [`poc/outputs/`](poc/outputs/).

| Case | stock (4 builds) | both patches (4 builds) | patch 1 only | patch 2 only |
|---|---|---|---|---|
| control, RAM only | completes (status `0x04`, `0x50`) | completes | completes | completes |
| stall | stuck (`0x01`, `0x58`) | completes (`0x04`, `0x50`) | completes | stuck |
| reset during the stall | hang (exit 124) | reset returns | returns | returns |
| bus-master stop during the stall | abort (assertion) | clean | clean | abort |
| race: reset while waiting | hang (exit 124) | returns once the slow read ends (5 s) | hang | returns |
| race: bus-master stop while waiting | abort | abort, see below | abort | abort |

Stock master, reset case:

```text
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

The bus-master stop case on stock builds ends in `ide_cancel_dma_sync: Assertion 's->bus->dma->aiocb == NULL' failed`.

## Fix

Two `git format-patch` files on master `20c0565dea` in [`patch/`](patch/). Both apply unchanged to 9.0.2 and 11.1.3. Patch 1 gives the unaligned tail back properly: a new helper unmaps the mappings that are dropped entirely, shortens the one that is kept in part, and moves the cursor back so the next pass maps those bytes again. When less than one block could be mapped, the request goes out as it is, as the code does today, so every pass still makes progress. Patch 2 makes `dma_aio_cancel()` finish a waiting request through `dma_complete()`, which is what the other cancellation path ends up doing, and stops an asynchronous cancel from leaking the request. It changes 3 lines. The single-patch results show both fixes are needed. [`poc/dma-helpers-fix.py`](poc/dma-helpers-fix.py) applied the two changes to each tree. Drop the `Co-authored-by` trailer added by the export tool.

QEMU's own `tests/qtest/ide-test` gives the same result on each stock and fixed build: 13 of 13 on 9.0.2 and `r43fix`, 19 of 19 on 11.1.3, and 28 of 28 with 1 skip on master. The skipped case needs `QTEST_QEMU_IMG` for a qcow2 snapshot ([`regression/`](regression/)). The run includes the bus-master read/write, TRIM, TRIM-with-reset, descriptor-table and no-bus-master cases and the CD-ROM DMA cases.

## Not fixed: stopping the bus master while waiting for another request's bounce buffer

With both patches, `dma-race-bmstop` still aborts in `ide_cancel_dma_sync()`. That function drains the channel's drives and then asserts that the DMA is gone. A request that waits for a bounce buffer has no I/O in flight on its own channel, so the drain returns at once while the other channel's request still holds the buffer. The IDE maintainers must decide whether to wait for the other request or cancel the waiting one and accept the partial transfer the function's comment warns against. No patch is proposed. The 14 December round found the same abort still reachable ([its IDE proof](../qemu-project__qemu__ide-trim-reset-abort/README.md#other-results-of-the-ide-fuzzing)).

## Duplicate check

The tracker had no finding for these functions. One file lists them as an audited entry point. Upstream, both blocks are unchanged on master, and `git log -S` shows `58f423fbd5`, `99868af3d0` and `539343c0a4` as the only changes to them ([upstream history](../QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-13/verification/upstream-history.md)). A web search found no report of either bug. Launchpad bug 1878255 (2020) was a different abort in `bdrv_aio_cancel()`, for requests without a medium, fixed that year. The 2023 fix that cancels IDE DMA before resetting state (CVE-2023-5088) is in all four builds. The NULL-address-space crashes of the same campaign are a different, already published bug (advisory 46).

## Evidence tier and limits

Real QEMU binaries built with ASan and UBSan, driven with qtest on an Ubuntu build host, plus the campaign pass's gdb inspection of three hung fuzzer workers. Whether KSM was on at the host wasn't recorded, and no result here depends on timing or memory. The 9.0.2 runs use the campaign's UBSan suppression file (`function:*`, `alignment:*`), because that clang flags QEMU 9.0.2's lock wrappers at startup. Nothing ran inside a live Qubes HVM, where the disk is a real block device in the stubdomain rather than `null-co`. By the same code path, a dropped mapping that is guest RAM instead of the bounce buffer would leak a mapping reference and skip data instead of hanging. That case wasn't tested. The audit alone wrote and tested the fix. No independent review.

## Files

| Path | What |
|---|---|
| `patch/` | the two fixes, as `git format-patch` on master |
| `poc/` | the six qtest scripts, the replay tool and wrapper, the script that applied the fixes, every output and the per-run results table |
| `regression/` | QEMU's `ide-test` on every stock and fixed build |
| `campaign-origin/` | the list of hung campaign jobs and the gdb triage note of the campaign pass |

The builds, their hashes and the full test matrix are in the [campaign proof](../QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-13/README.md#verification-pass). In the logs, `build-host-1` replaces the build host's name and `/srv/audit/qemu-fuzz` the internal work path. Nothing else was changed.

Models used: fuzzing by the campaign pass, whose model the lane files don't record apart from triage entries labelled Gemini 4 Carbon and Gemini 4 Neon, the gdb inspection and root-cause note by Gemini 4 Neon, patches by Claude Opus 5.5, verification by Claude Opus 5.5 (the reproducers, the test matrix and the lane's report), text by Claude Fable 5.1.

Written with AI assistance.
