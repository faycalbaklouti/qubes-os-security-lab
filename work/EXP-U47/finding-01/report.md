# finding-01: an HVM can abort its own stubdomain QEMU with an IDE TRIM followed by a reset

Status: confirmed on real QEMU builds, fix written and tested, kept in the tracker (`tracker-only`).
Not a security issue: the only thing the guest can stop is its own stubdomain QEMU.

## What breaks

A guest sends ATA DATA SET MANAGEMENT (TRIM) by bus-master DMA. If its PRD table points at guest
addresses with no RAM behind them, `dma_blk_cb()` (`system/dma-helpers.c`) has to map the list
through bounce buffers and splits the TRIM into several passes. Since upstream commit `095c08a7ba`
("ide: Minimal fix for deadlock between TRIM and drain", QEMU 11.0, stable 10.2.3 and 11.0.1),
each pass runs in a coroutine that first calls `blk_co_start_request()`.

When the guest then sets SRST (or clears the bus-master start bit), `ide_cancel_dma_sync()` drains
the drive once and asserts that the DMA is gone. The drain completes the pass in flight, and that
pass's completion starts the next pass. The new pass's coroutine waits in
`blk_wait_while_drained()` because the drain is still active, and it doesn't count as in flight
while it waits. So the drain returns with `s->bus->dma->aiocb` still set, and QEMU aborts:

```
qemu-system-i386: ../hw/ide/core.c:768: void ide_cancel_dma_sync(IDEState *): Assertion `s->bus->dma->aiocb == NULL' failed.
```

gdb on the R4.3 fuzz build at the abort (`fuzz/gdb-seed404-r43f2.log`): the pending request is a
`DMAAIOCB` with `io_func = ide_issue_trim`, `sg->nsg = 106`, `sg_cur_index = 32`, a new TRIM pass in
`acb`, and the bounce buffer `in_use = true`. Only one channel is involved; the other bus's `aiocb` is
NULL. This is a different trigger from EXP-U20 finding-02's residual (two channels sharing the
bounce buffer during a READ/WRITE), with the same assertion.

## Where

| | |
|---|---|
| Code | QEMU `hw/ide/core.c` `ide_cancel_dma_sync()`, together with the TRIM coroutine from `095c08a7ba` |
| Qubes R4.4 (`main`, QEMU 11.1.3 at `33cfacf`) | affected (upstream fix is in 11.1.3) |
| Qubes R4.3.2 as shipped (QEMU 9.0.2 + `release4.3` queue) | not affected: it has the old TRIM code; the reproducer runs clean |
| R4.3.2 + the tracker's published QEMU fixes | affected: tracker patch `patches/verified/post-saturation/p3-qemu-902/0019-block-hw-ide-fix-deadlock-between-multi-range-TRIM-a.patch` backports `095c08a7ba` |
| Upstream master `20c0565dea` (v11.2.0-rc4) | affected |
| Reachable from | HVMs whose emulated IDE disks are present (StandaloneVM HVMs without PV drivers; any HVM before its kernel unplugs the emulated disks). TRIM is executed whatever discard setting the disk has. |

## Threat model

The attacker is kernel code in an HVM, and the result is that HVM's own stubdomain QEMU exiting.
No boundary is crossed; QEMU's own policy treats a guest-triggered assert as a self-inflicted
denial of service. If it were ever filed, the tag would be `[bug:low]`. Found by fuzzing, with no
user report, so it stays in the tracker (qubes-devel steer).

## How it was found

The EXP-U47 rerun of EXP-U20's `ide-hd` target on `r43f2` (9.0.2 + Qubes queue + tracker fixes +
finding-02 patches) stopped 5 times in its last 12 minutes, all in the TRIM code it had just reached
(`fuzz/r43f2-ide-hd-fuzz.log`). None of the 5 saved inputs reproduces alone: the generic fuzzer's
sparse memory has no RAM behind most addresses, so DMA goes through bounce buffers, and the fuzzer
only runs the main loop 10 times per command. The abort needs a TRIM still in its passes when the
reset arrives. A seeded rerun without corpus reload (`-seed=404 -reload=0`) hits it in about 25 s
on `r43f2` and `master` (`fuzz/seed*.log`).

## Reproducer

`poc/trim-srst.qtest`: a 40-entry PRD table at RAM `0x1000` whose entries (238 bytes each) point at
`0xe0000000 + k * 0x1000`, where there is no RAM; DSM TRIM of 18 sectors on the primary master;
then the bus-master start and SRST in one burst, so QEMU handles both before its main loop runs.
`poc/trim-control.qtest` is the same without the SRST. `poc/qtest-batch.py` is the qtest driver
(EXP-U20's lockstep driver plus `#batch` groups). QEMU arguments:
`-machine pc -nodefaults -m 512M -drive file=null-co://,file.read-zeroes=on,if=none,format=raw,id=d0 -device ide-hd,drive=d0,bus=ide.0,unit=0`.

## Results

ASan + UBSan builds, clang 18.1.3, aws2 (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM on).

| Build | control (3 runs) | TRIM + SRST (3 runs) | QEMU `ide-test` |
|---|---|---|---|
| upstream master `20c0565dea`, unmodified | completes (`0x05`, `0x50`) | assertion, 3/3 | 28 ok, 1 skip |
| same + fix | completes | completes (`0x05`, `0x50`), 3/3 | 28 ok, 1 skip (incl. `bmdma/trim`, `bmdma/trim_reset`) |
| 11.1.3 + Qubes `main` queue (+ finding-02 + QSTUB-02 fixes) | completes | assertion, 3/3 | 19 ok |
| same + fix | completes | completes, 3/3 | 19 ok |
| 9.0.2 + Qubes `release4.3` queue, as shipped | completes | completes | not run |

Fuzzer replay, same seeds and corpus, 180 s each, `r43f2` vs `r43f2` + fix (`fuzz/fuzz-replay.txt`):
the stock build aborts with all three seeds; the fixed build aborts with two of them (404, 707) and
runs seed 808 to the end (115,843 inputs). gdb on the fixed build
(`fuzz/gdb-fixed-r43f2.log`) shows a different state from finding-01: the pending request is a DMA
WRITE on the secondary channel that mapped nothing yet (`acb = NULL`, `bh` set: it waits for the
bounce buffer, which is `in_use` by another mapping). That is EXP-U20 finding-02's documented
residual ("Not fixed: stopping the bus master while waiting for another request's bounce buffer"),
here reached through SRST, which drains only the waiting request's own disks. So the fuzzer keeps
finding the known residual after finding-01 is fixed; the fix for finding-01 alone doesn't change
that, and no fix is proposed for the residual (an IDE design decision, as EXP-U20 wrote).

## Fix

`patch/0001-ide-drain-again-for-TRIM-passes-started-during-cancel.diff` (on master; applies to
11.1.3 and to 9.0.2 with tracker patch 0019 by `patch/apply_fix.py`): drain again while the DMA is
still set, at most once per scatter/gather entry of both drives, then keep the assertion. Each drain
finishes at least one pass, so the bound is never reached in practice and the assertion still
catches a real leak. This matches the earlier approach Fiona Ebner proposed in 2023 (drain until
`s->bus->dma->aiocb` is cleared, qemu-devel 2023-03/msg02506), which upstream replaced with
`blk_co_start_request()`. The right shape upstream is the IDE maintainers' call (for example, making
`dma_blk_cb()` keep the request counted in flight between passes).

## Duplicate check

- Tracker: no finding for this path; the only `ide_cancel_dma_sync` entry is advisory 46's `0018`
  (a different bug: an armed DMA surviving a reset). Tracker patch `0019` brings this code into the
  R4.3 build.
- Upstream: older reports with the same assertion have different causes. Launchpad 1681439 is the
  unaligned-mapping leak. RHBZ 2029980 was fixed by `7e5cdb345f`. GitLab work items 905 and 4052
  were fixed by `e4fba03864` for the adjacent drive. No report found of a multi-pass TRIM through
  bounce buffers after `095c08a7ba`. Upstream's `ide-test: Test reset during TRIM` uses RAM, so
  its TRIM runs in one pass and passes.

## Evidence tier and limits

Real QEMU binaries under qtest with ASan/UBSan, plus gdb at the fuzzer aborts. Not run in a live
Qubes HVM. The fix was tested on master and 11.1.3 with qtest. On 9.0.2 + tracker fixes only the
fuzzer build exists, and there the remaining aborts are the finding-02 residual, so the fix is not
separately shown on that tree.

The fix is a tracker prototype, not a submitted patch. This report is a lane note with internal lane
names and hosts. A tracker or upstream text needs a rewrite first.

Models used: finding by Claude Opus 5.5 and Gemini 4 Neon, triage by Gemini 4 Neon and Gemini 4 Carbon, patch by Claude Opus 5.5, text by Claude Opus 5.5.

Written with AI assistance.
