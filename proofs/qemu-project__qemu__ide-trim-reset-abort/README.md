# QEMU IDE: a reset during a multi-pass TRIM aborts the qube's stubdomain QEMU

A qube's kernel can make its own stubdomain QEMU exit on an assertion. The kernel starts an ATA TRIM by bus-master DMA with buffers at guest addresses that have no RAM behind them. Then it resets the IDE channel before the TRIM has finished. Upstream QEMU master and the R4.4 stubdomain QEMU (11.1.3) abort. The R4.3.2 stubdomain QEMU (9.0.2) runs the same reproducers clean as shipped, but the QEMU patch [`0019`](../../patches/verified/post-saturation/p3-qemu-902/0019-block-hw-ide-fix-deadlock-between-multi-range-TRIM-a.patch) of this tracker brings the abort into it.

Unmodified master, 40-entry reproducer, from [`first-runs/trim-srst.masterplain.run1.txt`](first-runs/trim-srst.masterplain.run1.txt):

```text
qemu-system-i386: ../hw/ide/core.c:768: void ide_cancel_dma_sync(IDEState *): Assertion `s->bus->dma->aiocb == NULL' failed.
```

This is a bug, not a security issue. Only code with full control of the qube can drive its IDE controller this way, and the only effect shown is that QEMU exits. The runs had no Xen. Under the Qubes design this QEMU runs in the qube's own stubdomain, so the abort takes down only the device model of that qube. The [audit notes](../../docs/audits/exp-u47-2026-12-14.md) list the other results of the audit.

"As shipped" on this page means the shipped source rebuilt with sanitizers, not the package binary. The [build tags][tags] of the fuzzing proof list the test-only changes that some builds also carry.

## Where the code is

| QEMU | Result |
|---|---|
| Upstream master `20c0565dea` (v11.2.0-rc4) | aborts |
| R4.4 stubdomain: 11.1.3 + Qubes `main` queue | aborts |
| R4.3.2 stubdomain as shipped: 9.0.2 + Qubes `release4.3` queue | clean |
| R4.3.2 stubdomain + tracker patch `0019` | aborts |

The abort came with upstream commit [`095c08a7ba68`](https://gitlab.com/qemu-project/qemu/-/commit/095c08a7ba68cabaa6e0ce7a8a0804a949542c4c) ("ide: Minimal fix for deadlock between TRIM and drain"), first released in QEMU 11.1.0. Tracker patch `0019` backports that commit to 9.0.2. So the QEMU 9.0.2 series of this tracker trades the TRIM deadlock for this abort. Both stay inside the stubdomain of the qube that triggers them.

A qube can reach the abort only while an emulated IDE hard disk is plugged in. A default HVM with the Qubes-provided kernel asks QEMU to unplug its emulated disks at the start of boot, before any program in the qube runs (see the live check in the [lsi53c895a proof](../qemu-project__qemu__lsi53c895a-unplug-uaf/README.md#live-check)). An HVM that boots its own kernel keeps them unless that kernel unplugs them.

## Why it aborts

When the buffers of a TRIM have no RAM behind them, QEMU maps them through a 4 KiB bounce buffer and runs the TRIM in passes of up to that size. Each pass starts the next one when it completes. Since `095c08a7ba68`, each pass runs in a coroutine that first registers as a new request. A reset drains the drive once and then asserts that no DMA is left. In the QEMU source, stopping the bus master goes through the same function, but no reproducer here does that. The drain completes the pass in flight, which starts the next pass. That pass waits for the drain to end, and it doesn't count as in flight while it waits. So the drain returns with a DMA still pending, and the assertion fails.

## Results

Ten builds with AddressSanitizer and UndefinedBehaviorSanitizer, each reproducer run once ([`matrix/matrix-70runs.txt`](matrix/matrix-70runs.txt), one log per run in `matrix/`). "abort" is the assertion above. "clean" means QEMU ran the whole trace and exited with status 0. A PRD entry (physical region descriptor) names one buffer in the DMA list that the qube gives the controller.

| QEMU build | 40 PRD entries, then reset | 1 PRD entry of 16 KiB, then reset |
|---|---|---|
| master, unmodified | abort | abort |
| master + prototype fix | clean | abort |
| master, fix reverted | abort | abort |
| 11.1.3 + Qubes `main` | abort | abort |
| 11.1.3 + prototype fix | clean | abort |
| 11.1.3, fix reverted | abort | abort |
| 9.0.2 + Qubes `release4.3`, as shipped | clean | clean |
| 9.0.2 + `0019` | abort | abort |
| 9.0.2 + `0019` + prototype fix | clean | abort |
| 9.0.2 + `0019`, fix reverted | abort | abort |

The same TRIMs without the reset complete on all ten builds. Each fix build carries both fixes of the matrix: the IDE prototype, and the LSI prototype on master and 11.1.3 or tracker patch `11326c` on 9.0.2. Both LSI fixes change only the LSI controller code. Each reverted build drops both fixes and is byte-identical to the same tree built without them ([`matrix/SHA256SUMS.txt`](matrix/SHA256SUMS.txt)). Apart from the shipped build, the 9.0.2 builds carry `0019`.

The first tests ran the 40-entry reproducer three times each, without and with the prototype fix. They ran on master and on an 11.1.3 build that also carries the two DMA-helper patches of the 13 December round and the LSI prototype fix. Both trees aborted in all 3 runs without the fix and completed in all 3 runs with it ([`first-runs/summary.txt`](first-runs/summary.txt), [`first-runs/summary-main2.txt`](first-runs/summary-main2.txt)). The [campaign proof](../QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-14/README.md#builds) explains the build tags in the log names.

The QEMU IDE test suite passes on every build it ran on. On master, 27 of 28 tests pass and one is skipped because it needs `QTEST_QEMU_IMG`, with and without the prototype fix. On the 11.1.3 build of the first tests, all 19 pass. In `summary-main2.txt`, the two lines that show no tests come from first starts that failed. The complete runs are [`first-runs/ide-test.main2q.txt`](first-runs/ide-test.main2q.txt) and [`first-runs/ide-test.main2trim.txt`](first-runs/ide-test.main2trim.txt).

## Fix state

No fix is ready, and none was sent upstream. The prototype drains again while a DMA is pending, at most once per PRD entry. That fixes the 40-entry reproducer but not one large entry: a single 16 KiB entry needs four bounce-buffer passes, and the prototype allows only two drains. A diagnostic build bounded the extra drains by the total TRIM buffer length in sectors plus the number of entries. The diagnostic build ran all three reset reproducers clean: [40 entries](matrix/ide-master-diag-bytebound-40prd-srst.txt), [one 16 KiB entry](matrix/ide-master-diag-bytebound-1prd-16k-srst.txt) and [one 64 KiB entry](matrix/ide-master-diag-bytebound-1prd-64k-srst.txt). It also kept the QEMU IDE tests at 27 passed and 1 skipped ([`matrix/qtest-ide-test-master-qemu-diag-bytebound.txt`](matrix/qtest-ide-test-master-qemu-diag-bytebound.txt)). That build was a check of the idea, not a patch. Neither the prototype nor the diagnostic is published here.

How to fix the bug is for the QEMU IDE maintainers to decide. One option is to keep the TRIM counted as a request between its passes.

## Other results of the IDE fuzzing

### How the fuzzer found it

Wave 1 ran one `ide-hd` job on each of the 9.0.2 and 11.1.3 fuzz builds, and only the 9.0.2 job found a problem. That build carries the QEMU fixes of this tracker and with them `0019`. Its job saved five crashing inputs, and none of them crashes when replayed alone (`fuzzer/crash-*.on-*.txt`). The job log has no assertion text for them, so it doesn't show which bug each one hit. Seeded reruns hit the assertion on that build with seed 404 and on master with seed 505 ([`fuzzer/seed404-r43f2.log`](fuzzer/seed404-r43f2.log), [`fuzzer/seed505-master.log`](fuzzer/seed505-master.log)). At the abort, gdb shows a TRIM request still pending, at scatter/gather entry 32 of 106 ([`fuzzer/gdb-seed404-r43f2.log`](fuzzer/gdb-seed404-r43f2.log)).

### An earlier known abort

Fuzzer replays with the prototype fix still hit the same assertion with seeds 404 and 707, while seed 808 ran to the end ([`fuzzer/fuzz-replay.txt`](fuzzer/fuzz-replay.txt)). With seed 404, gdb shows a different state: a DMA write is pending while another mapping holds the bounce buffer ([`fuzzer/gdb-fixed-r43f2.log`](fuzzer/gdb-fixed-r43f2.log)). The 13 December round documented this case and left it open. Its results aren't in this tracker yet.

### Untriaged: a NULL address space on the 11.1.3 fuzz build

Two seeded reruns on the 11.1.3 fuzz build ended in an UndefinedBehaviorSanitizer report: a NULL address space used while QEMU unmaps a DMA buffer (seeds [404](fuzzer/seed404-main2.log) and [606](fuzzer/seed606-main2.log)). That build also carries the two DMA-helper patches of the 13 December round, which aren't upstream, and stock 11.1.3 wasn't checked. The 13 December round saw a report in the same function on 11.1.3. It traced that report to the reset bug that tracker patch `0018` fixes on 9.0.2, and 11.1.3 doesn't carry that patch. Upstream issue [#3957](https://gitlab.com/qemu-project/qemu/-/work_items/3957) (open) reports a NULL address space in a nearby IDE DMA path. Whether either is the cause of these two runs was not checked.

### Known and fixed by this tracker: a division by zero on 9.0.2

Seeded reruns on 9.0.2 as shipped ended in a division by zero in `ide_set_sector()` (seeds [404](fuzzer/seed404-r43.log), [505](fuzzer/seed505-r43.log) and [606](fuzzer/seed606-r43.log)). Tracker patch [`0018`](../../patches/verified/post-saturation/p3-qemu-902/0018-hw-ide-drop-unstarted-BMDMA-callback-on-reset-and-gu.patch) adds the missing check for a drive with zero heads or sectors. [Advisory 46](../../advisories/02-outside-threat-model-worth-fixing/46-MEDIUM-qemu-902-stubdom-stdvga-cve-ide-uas-xhci-and-scsi-hardening.md) describes that patch.

## Setup

| Item | Value |
|---|---|
| QEMU sources | master `20c0565dea3cafee2ac9f1e9e28b4ee2b1df7746`; 11.1.3 and 9.0.2 release tarballs, SHA-512 checked against `qubes-vmm-xen-stubdom-linux` |
| Qubes patch queues | `qubes-vmm-xen-stubdom-linux` `main` at `33cfacfd50a1`, `release4.3` at `45b6b8687b08` |
| Tracker patches | as of tracker commit `3dd87dd152b3` |
| Builds | Ubuntu clang 18.1.3, `--target-list=i386-softmmu`, sanitizers with `--enable-asan --enable-ubsan` on master and 11.1.3 and with `--enable-sanitizers` on 9.0.2; run under qtest with `null-co` disks, no Xen |
| Hosts | two Ubuntu build hosts with KSM on; no result here depends on timing or memory accounting |

## How to reproduce

Build `qemu-system-i386` from QEMU master with `--target-list=i386-softmmu --enable-asan --enable-ubsan`, then run:

```sh
python3 reproducer/qtest-batch.py reproducer/trim-srst.qtest ./qemu-system-i386 \
  -display none -machine accel=qtest -m 512M -machine pc -nodefaults \
  -drive file=null-co://,file.read-zeroes=on,if=none,format=raw,id=d0 \
  -device ide-hd,drive=d0,bus=ide.0,unit=0
```

Unmodified master prints the assertion and exits with a non-zero status. `reproducer/trim-control.qtest` is the same TRIM without the reset, and it completes. The `trim-1prd-*` traces use one PRD entry of 16 KiB or 64 KiB instead of 40 small ones, and their control trace is the 16 KiB TRIM without the reset. Add `-L <build>/pc-bios` if QEMU can't find its firmware.

## What was not tested

- A live HVM. All results come from QEMU builds under qtest, not from a running qube.
- A real guest driver. The upstream test of a reset during TRIM (`bmdma/trim_reset`) uses RAM, runs the TRIM in one pass, and passes.
- QEMU releases other than the three trees above, for example 11.1.4, which also contains `095c08a7ba68`.

## Files

| Path | What |
|---|---|
| `reproducer/` | qtest traces (`trim-srst` and `trim-control` with 40 entries; `trim-1prd-srst`, `trim-1prd-64k-srst` and `trim-1prd-control` with one entry), the `qtest-batch.py` driver, the scripts of the first tests |
| `matrix/` | the ten-build matrix (it also has the LSI rows), one log per run, SHA-256 of each build, the diagnostic runs, QEMU `ide-test` on master |
| `first-runs/` | the first three-run tests on master and 11.1.3, their summaries and `ide-test` output |
| `fuzzer/` | the wave 1 `ide-hd` job log, single replays of the five saved inputs, seeded reruns, replays with and without the prototype fix, gdb sessions |

In the logs, neutral names such as `/srv/audit` and `build-host-1` replace lab host names, internal work paths and internal audit labels. Nothing else was changed. The binary crash inputs and the prototype fix are not included.

[tags]: ../QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-14/README.md#builds

Models used: fuzzing and triage by Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, reproducer and prototype fix by Claude Opus 5.5, second pass by Gemini 4 Carbon and Gemini 4 Neon, review of this text by Gemini 4 Neon, Gemini 4 Carbon, GPT 6.3 Astra and, as a fallback, Claude Opus 5.5, text by Claude Opus 5.5, fact checks by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
