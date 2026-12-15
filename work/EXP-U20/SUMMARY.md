# EXP-U20: robustness campaign on the QEMU device models in Qubes stubdomains

Status: done, 13 Dec 2026, 16:15 UTC.

Every HVM qube gets its emulated hardware from QEMU running in that qube's own Linux stubdomain.
This lane fuzzed exactly the QEMU devices a Qubes OS 4.3.2 HVM can reach, on the R4.3.2 QEMU
(9.0.2 plus the Qubes patch queue) and on Qubes `main` (QEMU 11.1.3): 24 jobs, 42.5 million inputs,
4 hours on 8 cores. It found two new bugs. Both are in upstream QEMU and still in QEMU master, and
each lets code with kernel privileges in an HVM stop its own stubdomain QEMU, and nothing else.
That is not a security issue under the Qubes threat model or under QEMU's own policy, so both stay
in the tracker with reproducers, fixes and test results, and nothing is queued for posting.

## Findings, ranked

| # | Severity | What | Boundary crossed | Default or opt-in | Evidence tier | PoC result | Upstream |
|---|---|---|---|---|---|---|---|
| [finding-01](finding-01/report.md) | low, non-security | EHCI: a qTD with PID SETUP or the reserved PID on a non-zero endpoint aborts QEMU (`usb_ep_get` assertion) | none: an HVM's kernel stops its own stubdomain QEMU | default, every HVM (`usb-ehci` + `usb-tablet` are never unplugged) | real QEMU builds with ASan/UBSan under qtest: shipped 9.0.2 + R4.3 queue, the same with the tracker's fixes, 11.1.3 + `main` queue, upstream master; not run in a live Qubes HVM | stock: abort on 4 of 4 builds. Fixed: bad PIDs rejected, no abort, on 4 of 4. Valid-IN control and QEMU's `usb-hcd-ehci-test` (6/6) unchanged | QEMU `hw/usb/hcd-ehci.c`; tracker-only |
| [finding-02](finding-02/report.md) | low, non-security | DMA helpers: an IDE DMA that maps only partly leaks the bounce buffer and never completes; cancelling a DMA that waits for the bounce buffer never returns, so a guest reset hangs QEMU | none: an HVM's kernel stops its own stubdomain QEMU | default for HVMs whose emulated IDE disks are present (StandaloneVM HVMs without PV drivers) | same builds and tier, plus gdb on three hung campaign workers | stock 4 of 4: DMA stuck, reset hangs in `bdrv_aio_cancel()`, bus-master stop aborts. Both patches 4 of 4: DMA completes, reset returns. QEMU's `ide-test` unchanged. One related assertion is left (see the report) | QEMU `system/dma-helpers.c` (bugs from 2016 and 2019); tracker-only |

finding-01 ranks first because every HVM can reach it, including the default `sys-net` and
`sys-usb`. finding-02 needs emulated IDE disks, which HVMs that boot the dom0-provided kernel unplug
at the start of boot.

## Device set

Recorded live on bare-metal R4.3.2 (`devset/DEVICE-SET.md`, perf3bm, boot_id
`ef0697c8-6fe4-404b-a5cb-a2e10a927de9`, `xen-hvm-stubdom-linux` 4.3.4-1, QEMU 9.0.2) from the
stubdom's command line, xenstore's `dm-argv` and QEMU's own `info qtree`. Every HVM can reach, after
boot: std `VGA` (16 MiB), `usb-ehci` + `usb-tablet`, the PIIX3/PIIX4 platform devices (`isa-fdc`
without drives, two `i8257`, `i8042` with PS/2 keyboard and mouse, `fw_cfg` with its DMA interface
on HVMs that boot the dom0 kernel, `port92`, `PIIX4_PM` with SMBus, the reset control register, the
`piix3-ide` controller) and `xen-platform`. StandaloneVM HVMs also keep `rtl8139` and three
`ide-hd` disks. Opt-in: `ide-cd` (`qvm-start --cdrom`), `cirrus-vga`, `intel-hda` + `hda-duplex`,
and `nec-usb-xhci` with `usb-host` in the full stubdomain. `lsi53c895a` + `scsi-hd` exist only on
HVMs that boot the dom0 kernel, which unplugs them at the start of boot. Xen emulates the RTC, HPET,
PIT, PIC and IOAPIC itself.

## Campaign

| Build | What it is | Why |
|---|---|---|
| `r43fix` | QEMU 9.0.2 + the 21 Qubes `release4.3` patches + the tracker's published QEMU fixes (advisories 30, 38, 46) | R4.3.2 as it will be once known fixes land, so known bugs don't hide new ones |
| `main` | QEMU 11.1.3 + the Qubes `main` patches (4.4.0, `33cfacf`) | the next release |
| `release4.3` | QEMU 9.0.2 + the 21 Qubes patches, as shipped | control: should hit the known bugs |

All three were built with clang 18.1.3, libFuzzer, ASan and UBSan from the upstream tarball plus
the branch's patch queue in `series` order (`campaign/scripts/build.sh`, `build2.sh`, logs in
`campaign/logs/`).

### Harness

QEMU's own `generic-fuzz` target, one job per device group, with `QEMU_FUZZ_ARGS` and
`QEMU_FUZZ_OBJECTS` limited to the Qubes device set (`campaign/scripts/targets.sh`). `xenfv` needs
Xen, so the targets use the `pc` machine it is built on. The Qubes GUI display backend is replaced
by a stand-in with the same surface size arithmetic, and one test-only hook (`EXPU20_GFX_UPDATE`)
refreshes every console after each clock step, the way the Qubes GUI backend keeps refreshing the
display. A 25-second A/B run showed QEMU's own console refresh already reaches the draw code; the
hook adds about 3% more edges (`campaign/hookcheck/`, `triage/triage-log.txt`). Jobs ran with
`-fork=1`, `-timeout=25`, `-rss_limit_mb=3072`, pinned to cores 0-7 of aws2.

### Numbers

Three waves from 00:25:10 to 04:25:16 UTC, 4 hours of wall-clock time, the whole budget. 24 jobs
ran 42,474,125 inputs in 23.7 job-hours of fuzzing on 8 shared cores. One row per job:
`campaign-stats.md`.

| Wave | Jobs | Budget per job |
|---|---|---|
| w1 (00:25-01:50) | r43fix: vga-std, ehci-tablet, pc-misc, rtl8139, ide-hd, intel-hda, xhci, cirrus | 75 min |
| w2 (01:50-03:15) | main: the same 8 targets, seeded from wave 1's corpora | 75 min |
| w3 (03:15-04:25) | r43fix and main: ide-cd, lsi-scsi, default-all; release4.3: vga-std, ide-hd | 60 min |

Two caveats. First, every IDE job (5 of 5) lost a worker to finding-02's hang, which libFuzzer's
timeout cannot interrupt, so those jobs fuzzed only 3.6 to 23 minutes before the outer timeout
killed them. The IDE emulation is therefore covered thinly, and a re-run on a build with
finding-02's fix is open. Second, the `cov` and `ft` numbers are libFuzzer's fork-mode totals. Jobs
that started from seeded corpora also count what the seed merge reached, so they can't be compared
with the wave-1 jobs that started empty.

## Every report the campaign produced

| What | Where (artifact files) | Verdict |
|---|---|---|
| `usb_ep_get` assertion via `ehci_execute()` | r43fix/ehci-tablet 1, main/ehci-tablet 1; both crash when replayed alone | **new: finding-01** |
| hang in `bdrv_aio_cancel()` from `ide_bus_reset()`, bounce buffer busy | all 5 IDE jobs; no artifact, because libFuzzer's timeout cannot fire | **new: finding-02** |
| UBSan NULL `AddressSpace` in `address_space_unmap()` from `ide_dma_cb()` | main/ide-cd 11, main/ide-hd 3, part of release4.3/ide-hd 27 | already published: advisory 46, tracker patch p3-qemu-902/0018 (an unstarted DMA callback survives a reset). 0 hits on r43fix, which carries it. The campaign hit it on Qubes `main` (11.1.3), so 0018 still matters beyond 9.0.2; the earlier triage notes say upstream master has the same code (not re-checked here) |
| division by zero at `hw/ide/core.c:659` | release4.3/ide-hd | known: upstream `6c712a86f6`, tracker s2/05 and 0018; fixed in r43fix and `main` |
| other aborts in `ide_dma_cb()` | release4.3/ide-hd | known: tracker p3-qemu-902/0011 and 0018; 0 hits on r43fix |
| out of memory (over 3 GB) | release4.3/vga-std 72 | known: the R4.3 GUI surface leak of advisory 38; 0 on r43fix and `main` |
| misaligned 32-bit load in `ide_data_readl()` | r43fix/ide-hd 1 | harmless on x86; the alignment check was suppressed afterwards |
| `generic_fuzz.c` `pci_enum` assertion after an ACPI hot-unplug | r43fix/default-all 5 | a bug in the fuzzer's own device list, not in QEMU |
| timeouts in `lsi53c895a` SCRIPTS memory moves | r43fix/lsi-scsi 9 | slow inputs under ASan, bounded by `LSI_MAX_INSN`; replays finish |

The signature counts libFuzzer copied into the job logs are in `verification/dedup-fuzzlogs.txt`.
The IDE, default-all and LSI artifacts do not crash when replayed alone (`campaign/jobs/*/*/artifacts/*.on-*.txt`):
an earlier input builds the bad state and the fuzzer's reset between inputs does not clear it. They
were classified from the reports in the job logs and by comparing builds with and without the
tracker's fixes (`triage/triage-log.txt`).

## Surfaces that held up

`covered-clean.md` lists what was checked and found clean: devices a guest cannot reach (section 1);
source review of code the fuzzer cannot run, `xen-platform` and the Qubes GUI surface allocation
(section 2); upstream fixes after 9.0.2 and 11.1.3 that touch the device set, matched against the
tracker (section 3); and every fuzz target that produced no new bug, with its fuzzing time and
number of inputs per build (section 4).

## Nothing queued for posting, and why

No judge-queue manifest was written. Both findings are non-security: the attacker can only stop its
own qube, and QEMU's `docs/system/security.rst` treats asserts that need guest kernel privileges as
"a self inflicted denial of service". Both were found by fuzzing and no user has reported them, so
under the qubes-devel steer in EXP-RULES they are `tracker-only`. They belong to upstream QEMU, and
QEMU's current policy (`docs/devel/llm-usage.rst`, relaxed on 27 May 2026) requires commit messages,
issue descriptions and all communication with maintainers to be written by a human. Fuzzer findings
must be filed by a human, and a `Signed-off-by` may not be anonymous. The patches and reproducers
stay in the tracker for anyone who wants to take them over. `ACTIONS.md` shows no public action by
this lane. Verbatim policy excerpts: `verification/qemu-policy-excerpts.md`; the upstream commits
named in the reports: `verification/upstream-history.md`.

## Open items

1. The IDE targets (`ide-hd`, `ide-cd`, `default-all`) need a re-run on a build with finding-02's
   patches, because the hang ended every IDE job after 3.6 to 23 minutes. That needs a new campaign
   budget.
2. Stopping the bus master while a DMA waits for a bounce buffer held by the other channel's request
   still aborts in `ide_cancel_dma_sync()` with both patches (`finding-02/poc/dma-race-bmstop.qtest`).
   The right behaviour is an IDE design decision, so no patch is proposed.
3. An untested source note from the earlier triage: the two drives of one IDE channel share
   `bus->dma->aiocb`, and a failing DMA on unit 1 while unit 0's DMA is in flight might clear it.
   Not reproduced.
4. Advisory 46's IDE fix (p3-qemu-902/0018) targets QEMU 9.0.2, but the campaign hit the same bug
   on Qubes `main` (11.1.3). Its upstream status is in the tracker's `docs/not-sent-accounting-2026-12-12.md`.
5. Neither finding was run inside a live Qubes HVM. A live run would be needed before any
   submission.

## How this was done

This session ran on `claude-opus-5-5` (Anthropic, reasoning max) with no refusals. The first attempt
(OpenCode child `ses_d93b4fa1cffe6STLrMO9zhKdTa`, Gemini Carbon) declined before doing any work. A
second attempt, from about 00:00 to 04:35 UTC on 13 Dec, recorded the device set live on perf3bm,
built the three fuzz builds, ran the whole campaign, wrote sections 1-3 of `covered-clean.md` and
the triage notes in `triage/`. Its triage log labels its 03:22-04:20 UTC entries as done by
`google/gemini-4-carbon` and `google/gemini-4-neon`; the rest of that attempt's model is not recorded
in the lane files. This session re-checked that work instead of trusting it. It verified the
campaign logs, recounted the signatures and spot-checked four source claims in `covered-clean.md`
(one line range corrected). It also built a stock and a fixed binary for each of four trees (plus
two single-patch builds) and wrote the deterministic reproducers for finding-02. All 100 test runs
were redone (`verification/matrix.log`): 60 for finding-02, 24 for finding-01 and 16 runs of QEMU's
own test suites. The EHCI cases were run a second time with QEMU traces (`finding-01/poc/outputs-trace/`).

Two mistakes were caught and fixed on the way. The earlier attempt had reverted its in-place EHCI
patch in the source but not rebuilt, and this session's first revert script applied the patch
forward again, so two binaries labelled "stock" carried the fix. That was caught by searching the
binaries for the fix's message string; they were relabelled and true stock binaries were rebuilt
and checked the same way (`verification/logs/verify-build.log`, `verification/bin-sha256.txt`). And a
replay run with a wrong script path left 12 idle QEMU processes on aws2. They were killed, and
`qtest-replay.py` now reads the script before starting QEMU and kills QEMU on any error; its
command and reply handling is unchanged.

Hosts: aws2 (`qubes-lab-aws2`, boot_id `03c1f25f-f96a-42fc-a8fb-568056a3ad7b`) for builds,
campaign and tests, at most 8 cores (`taskset -c 0-7`); perf3bm for the live device-set recording
(throwaway qubes `e2e-exp-u20-*`, removed afterwards); aws for this lane directory. aws2 was cleaned
to 11 MB: build trees, source clones and tarballs, binaries and corpora were deleted, and the
scripts, logs, triage notes, reproducers, results and fuzzer artifacts were kept under
`/srv/qubes-lab/runs/completion-20261212/EXP-U20/` there.

## Evidence index

| Path | What |
|---|---|
| `finding-01/`, `finding-02/` | `report.md`, `poc/` (qtest scripts, `qtest-replay.py`, `run-qtest.sh`, every output, `results-table.md`), `patch/` (git format-patch on QEMU master `20c0565dea`), `regression/` (QEMU's own test suites, stock and fixed) |
| `findings.json` | machine-readable findings |
| `covered-clean.md` | surfaces that held up |
| `campaign-stats.md` | one row per fuzz job |
| `campaign/` | scripts, per-job `run.log`, `fuzz.log` and artifacts with their replays, build logs, smoke runs, hook A/B |
| `triage/` | the earlier attempt's triage log and notes, kept as written |
| `verification/` | build and test scripts, logs, binary hashes, the full test matrix, `results-table.md`, the signature recount |
| `devset/` | live device-set recording from perf3bm |
| `logs/` | upstream fix lists cited by `covered-clean.md` |
