# EXP-U47: stubdomain QEMU follow-up (IDE rerun, xen_pt, xen-platform, QSTUB-02)

Status: done, 14 Dec 2026.

This lane closed the three holes EXP-U20 left in the stubdomain QEMU fuzzing. With EXP-U20's
finding-02 patches the IDE targets now run their full budget, and that found one new upstream QEMU
bug (finding-01: a guest can make its own QEMU abort with an IDE TRIM followed by a reset). The
PCI passthrough emulation (`xen_pt`) and `xen-platform` were fuzzed for the first time and held up.
QSTUB-02, the `lsi53c895a` unplug use-after-free, was shown on unmodified QEMU and goes away with
QSTUB02-REPRO's fix. Nothing here crosses a Qubes boundary: in every case the guest's kernel stops
its own stubdomain QEMU and nothing else. Nothing is queued for posting.

## Findings, ranked

| # | Severity | What | Boundary crossed | Default or opt-in | Evidence tier | Result | Upstream |
|---|---|---|---|---|---|---|---|
| [finding-01](finding-01/report.md) | low, non-security | IDE: SRST or bus-master stop during a TRIM that goes through bounce buffers in several passes aborts QEMU (`ide_cancel_dma_sync` assertion) | none: own stubdomain QEMU | HVMs with emulated IDE disks present; R4.4 (11.1.3) and R4.3 + tracker patch 0019; not R4.3.2 as shipped | ASan/UBSan QEMU under qtest and libFuzzer, gdb; not live | stock master 3/3 abort, fixed 3/3 clean; stock 11.1.3 3/3 abort, fixed 3/3 clean; `ide-test` unchanged | QEMU; tracker-only |
| QSTUB-02 (known, advisory 30) | low, non-security | `lsi53c895a`: unplug from a SCRIPTS memory move, SCRIPTS re-arm the freed timer (heap use-after-free) | none: own stubdomain QEMU | non-default HVMs that keep the LSI controller | ASan/UBSan QEMU under qtest and the fuzz binary; not live | unmodified master 3/3 UAF, with fix 3/3 clean, fix reverted 3/3 UAF; 11.1.3 and 9.0.2 likewise | already published; proof in `proof-for-publish/` |
| finding-02 residual (known, EXP-U20) | low, non-security | IDE: reset while a DMA waits for another request's bounce buffer aborts QEMU | none | as finding-01 | libFuzzer + gdb | still hit by the fuzzer after finding-01's fix | EXP-U20, not fixed by design |

finding-01 is new: the tracker has no entry for it, and the older reports with the same assertion
(Launchpad 1681439, RHBZ 2029980, QEMU work items 905 and 4052) have different, fixed causes. It
appeared with upstream's 2026 TRIM rework (`095c08a7ba`), which R4.4's QEMU 11.1.3 contains and
which the tracker backported to 9.0.2 as patch `0019`. Since it is upstream QEMU code, a guest
self-DoS and found by fuzzing with no user report, it stays in the tracker.

## Campaign

Builds (all clang 18.1.3, libFuzzer, ASan, UBSan, `harness/build.sh`):

| Build | What |
|---|---|
| `r43f2` | QEMU 9.0.2 + Qubes `release4.3` queue (`45b6b86`) + the tracker's QEMU fixes + EXP-U20 finding-02 patches + T6-live's Patch0005 fix |
| `main2` | QEMU 11.1.3 + Qubes `main` queue (`33cfacf`) + finding-02 patches + Patch0005 fix |
| `master` | upstream QEMU `20c0565dea` (v11.2.0-rc4), unmodified |
| `r43`, `main2q`, `masterfix`, `masterplain(fix)` | controls for QSTUB-02 (shipped R4.3, with and without the fix) |

Harness (`harness/expu47_harness.py`, all test-only): fork per input for targets that unplug
devices, a watchdog that turns hangs into stack traces (libFuzzer's `-timeout` never fires in QEMU,
which is why EXP-U20's hang went uncaught), Xen hypercall stand-ins, a `xen-platform` realize
switch, and a fake host PCI device from configuration space captured on perf3bm (xHCI `00:14.0`,
X550 `03:00.0`).

Three waves of 8 single-core jobs: wave 1 on aws2 (13:51-15:07 UTC), waves 2 and 3 on aws4
(14:35-15:51 and 15:53-16:54 UTC). Totals: 20.4 million inputs in 27.4 job-hours of fuzzing. One row per job: `campaign-stats.md`.

### IDE rerun next to EXP-U20

| Target | Build | EXP-U20 | EXP-U47 |
|---|---|---|---|
| `ide-hd` | 9.0.2 + fixes | 23 min, 1.34 M inputs, stopped by the hang | 75 min, 3.90 M inputs, full budget; 5 aborts = finding-01 |
| `ide-hd` | 11.1.3 | 3.6 min, 0.11 M, hang | 76 min, 2.19 M, clean |
| `ide-cd` | 9.0.2 + fixes | 6.5 min, 0.39 M, hang | 60 min, 3.20 M, clean |
| `ide-cd` | 11.1.3 | 16 min, 0.45 M, hang | 61 min, 1.80 M, clean |
| `default-all` | 9.0.2 + fixes | 60 min, 0.87 M | 60 min, 0.97 M, clean |
| `default-all` | 11.1.3 | 61 min, 0.47 M | 61 min, 0.53 M, clean |

libFuzzer's coverage counts are not comparable between the two campaigns (different harness builds
and instrumentation), so the comparison is time, inputs and how each job ended. Details and the list
of functions reached: `covered-clean.md` section 2.

### xen_pt and xen-platform

No report in 10.7 job-hours on `xen-pci-passthrough` (configuration-space registers, BARs,
expansion ROM, MSI with mask, MSI-X table and PBA, PCIe capability, hot-unplug) and 5.8
job-hours on `xen-platform` (fixed I/O port block including the unplug port, the I/O and MMIO BARs).
There was nothing to confirm live, so T6-live's perf3bm method was not needed. The source review
(`covered-clean.md` section 1) found only the Patch0005 issues already in qubes-issues#11403 and that
Qubes patch 0007 is dead code (`CONFIG_STUBDOM` is never defined); both are tracker notes.

### QSTUB-02

The lane brief asked the fuzzer to find the unplug-during-SCRIPTS path. It did not: the `lsi-unplug`
jobs (4.3 job-hours on `master`, `main2` and `r43f2`) reached `lsi_scsi_exit`,
`acpi_pcihp_eject_slot` and `unplug_disks`, but never built a SCRIPTS memory move whose destination
is the unplug port. The bug was shown with a hand-written qtest instead (written from QEMU's source,
no model declined), on a stock `qemu-system-i386` and in the fuzz binary through both the ACPI eject
register and the `xen-platform` port. Proof folder: `proof-for-publish/qstub02-lsi53c895a-unplug-uaf/`
(QSTUB02-REPRO's status can move from `blocked` to proven). Its README passes the style check with
0 failures (16 warnings, mostly sentence length). The fix tested there was written by Gemini 4 Carbon
in QSTUB02-REPRO, so a Fable rewrite is needed before it is ever submitted.

`finding-01/report.md` is a lane note: it names internal lanes and hosts, so the style check still
fails on those references by design. A tracker note made from it needs a rewrite without them.

## Clean surfaces

`covered-clean.md`.

## Files

| Path | What |
|---|---|
| `findings.json` | machine-readable findings |
| `covered-clean.md` | source review and fuzzing that held up |
| `campaign-stats.md` | one row per fuzz job, all three waves |
| `finding-01/` | report, qtest reproducer and outputs, fix, fuzzer artifacts, gdb logs |
| `proof-for-publish/qstub02-lsi53c895a-unplug-uaf/` | QSTUB-02 proof, ready for the judge to publish |
| `qstub02/` | raw QSTUB-02 runs |
| `harness/`, `campaign/` | build and fuzz scripts, wave-1 job logs |
| `fakedev/` | captured host device configuration space (perf3bm) |
| `smoke/`, `logs/` | smoke runs and build logs |

## Hosts and versions

aws2 (boot_id `e8ad5338-df7d-4ce8-b79d-67546ebeb636`, KSM on), aws4 (boot_id
`f5499e3c-8777-430a-b19c-e05bdad32330`, KSM on at L0), perf3bm (read-only device capture, KSM off).
No VMs or qubes were started by this lane. QEMU tarballs checked against the stubdom repository's
keys. Tracker fixes from tracker commit `3dd87dd152b3`.

## Models

Earlier run (builds, harness, waves 1 and 2, QSTUB-02 runs, source review): mostly Claude Opus 5.5
and Gemini 4 Neon, with some Claude Fable 5.2 and Gemini 4 Carbon (model mix from its transcript).
This run: Gemini 4 Neon and Gemini 4 Carbon (wave 3, IDE triage, gdb), Claude Opus 5.5 (finding-01
reproducer, fix, tests and these files).
