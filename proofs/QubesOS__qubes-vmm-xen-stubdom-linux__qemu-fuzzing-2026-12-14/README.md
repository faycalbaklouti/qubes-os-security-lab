# Stubdomain QEMU fuzzing, 14 December 2026: what ran and what it found

Only one fuzzing job saved crashing inputs: the IDE hard-disk job on the 9.0.2 build logged five aborts. No other job saved a crashing, timeout or out-of-memory input, for the default device set or for the IDE, PCI passthrough, Xen platform or LSI SCSI devices of the stubdomain QEMU. The 24 job runs fed 20.4 million inputs over 27.4 job-hours, on the R4.3.2 and R4.4 stubdomain trees and upstream master. In the statistics, the fuzzing time of every row reaches its budget. A limited campaign that finds nothing is negative evidence, not proof. The [audit notes](../../docs/audits/exp-u47-2026-12-14.md) list the other results of the audit.

## What ran

| Target | Builds | Job runs | Fuzzing time | Inputs | Result |
|---|---|---|---|---|---|
| `ide-hd` | 9.0.2, 11.1.3 | 2 | 2.52 h | 6,090,865 | 5 aborts on 9.0.2 (see below); 11.1.3 clean |
| `ide-cd` | 9.0.2, 11.1.3 | 2 | 2.02 h | 5,002,909 | clean |
| `default-all` | 9.0.2, 11.1.3 | 2 | 2.03 h | 1,504,495 | clean |
| `xen-platform` | 9.0.2, 11.1.3, master | 5 | 5.79 h | 1,353,496 | clean |
| `xen_pt` (xHCI, X550, X550 permissive) | 9.0.2, 11.1.3 | 9 | 10.71 h | 5,049,327 | clean |
| `lsi53c895a` with unplug | 9.0.2, 11.1.3, master | 4 | 4.31 h | 1,397,578 | clean |
| Total | | 24 | 27.37 h | 20,398,670 | |

[`campaign-stats.md`](campaign-stats.md) has 20 rows for the 24 job runs, because four rows each combine two runs of the same job. The script `harness/campaign-stats.py` made its two tables and their subtotals from the job logs at the time. Everything else in the file, including the totals and the last line, was added afterwards. Three waves of eight single-core jobs ran on two Ubuntu build hosts, both with KSM on. No result here depends on timing or memory accounting.

The five aborts of the 9.0.2 hard-disk job left only an `ABRT` line each in its [job log](wave1/r43f2-ide-hd/fuzz.log), with no assertion text. None of the five saved inputs crashes when replayed alone. `campaign-stats.md` labels all five as the TRIM abort, but the logs can't confirm that for each one. Seeded reruns of the job hit the assertion of the [IDE TRIM abort](../qemu-project__qemu__ide-trim-reset-abort/README.md). With the prototype fix for that abort, seeds 404 and 707 still hit the same assertion, and for seed 404 gdb shows an earlier known IDE bug instead ([IDE proof](../qemu-project__qemu__ide-trim-reset-abort/README.md#other-results-of-the-ide-fuzzing)).

## Builds

The log names use short build tags. The first six builds below come from `harness/build.sh` and carry the test-only harness changes described under Harness. Of these, the four builds of the 9.0.2 and 11.1.3 trees also replace the Qubes GUI display backend with a stand-in. A build that adds a prototype fix to another build keeps everything that build carries.

| Tag | What it is |
|---|---|
| `r43f2` | the 9.0.2 fuzz build: QEMU 9.0.2 + Qubes `release4.3` queue (`45b6b8687b08`) + the QEMU fixes of this tracker (as of tracker commit `3dd87dd152b3`, including `0019`) + two DMA-helper patches |
| `main2` | the 11.1.3 fuzz build: QEMU 11.1.3 + Qubes `main` queue (`33cfacfd50a1`) + the two DMA-helper patches |
| `master` | upstream QEMU `20c0565dea` (v11.2.0-rc4), no fixes |
| `r43` | QEMU 9.0.2 + Qubes `release4.3` queue, no tracker or prototype fixes: the shipped source |
| `main2q` | `main2` + the LSI prototype fix |
| `masterfix` | `master` + the LSI prototype fix |
| `masterplain` | upstream master without the harness, built as `qemu-system-i386` for the qtest runs |
| `mastertrim` | `masterplain` + the IDE prototype fix |
| `main2trim` | `main2q` + the IDE prototype fix, built as `qemu-system-i386` for the qtest runs |
| `r43f2trim` | `r43f2` + the IDE prototype fix |

The ten-build matrix of the two QEMU proofs was built separately from the same sources, without the harness. Its 9.0.2 and 11.1.3 builds use the same kind of GUI stand-in.

The two DMA-helper patches come from the 13 December round, the first stubdomain QEMU fuzzing round, and aren't upstream. They aren't in this folder, so `harness/build.sh` can't be run from this folder alone. According to that round, whose logs aren't published yet, they fix a hang that had stopped its `ide-hd` and `ide-cd` jobs after 4 to 23 minutes. With them, those jobs ran their full budget here, 60 to 76 minutes each.

## Harness

The harness is the QEMU `generic-fuzz` target. It was built with Ubuntu clang 18.1.3, AddressSanitizer, UndefinedBehaviorSanitizer and libFuzzer. The test-only changes are in [`harness/audit_harness.py`](harness/audit_harness.py):

- Each input runs in a forked child for targets that unplug devices, so one unplug doesn't spoil the next input.
- A watchdog turns hangs into stack traces, because the libFuzzer timeout never fires inside QEMU.
- Stand-ins replace the Xen hypercalls ([`harness/audit_xen_stubs.c`](harness/audit_xen_stubs.c)), and a switch lets the Xen platform device start without Xen.
- The passed-through device is a fake host PCI device that serves configuration space captured from a real xHCI controller and an Intel X550 NIC on a bare-metal Qubes host.

Jobs ran with `-fork=1 -timeout=25 -rss_limit_mb=3072 -detect_leaks=0` ([`harness/run-target.sh`](harness/run-target.sh)). The device captures are not published because they hold the identifiers of the devices.

## Limits

- The logs of waves 2 and 3 were not kept. Those waves ran all the `xen_pt` jobs and most of the Xen platform and LSI jobs. Their rows in `campaign-stats.md` are all that's left, so the list of functions they reached can't be checked here. The wave 1 logs are in [`wave1/`](wave1/). For PCI passthrough, only the short smoke runs are kept ([`smoke/`](smoke/)).
- The `xen_pt` hot-unplug teardown wasn't fuzzed. The `xen_pt` targets let the fuzzer touch only the passed-through device ([`harness/targets.sh`](harness/targets.sh)), so no input could unplug it. No log exists of a dynamic eject test of that device either, so the teardown counts as checked by source review only.
- The kept logs don't show the MMIO BAR write handler of the Xen platform device. In QEMU that handler only prints a debug message, and only when QEMU is built with `DEBUG_PLATFORM` defined. The NIC unplug path of the device was reached: the [wave 1 log](wave1/r43f2-xenplat/fuzz.log) shows `unplug_nic()` and `del_nic_peer()`.
- The Patch 0005 fix may not have been in the fuzzed builds. The audit meant to fuzz `xen_pt` with the fix for [qubes-issues#11403](https://github.com/QubesOS/qubes-issues/issues/11403). The build log of the 9.0.2 fuzz binary wasn't kept: [`build-logs/build-r43f2.out`](build-logs/build-r43f2.out) is from an earlier attempt that failed to compile. The completed 11.1.3 build log [`build-logs/build-main2.out`](build-logs/build-main2.out) lists Qubes patch 0005 but no step that applies the fix. The published `harness/build.sh` has a step that applies the fix, which the completed build log doesn't show. Patch 0005 has no known memory-safety effect either way.
- The LSI jobs didn't find the unplug bug: none of the four saved a crashing input. The kept log of the wave 1 job shows the fuzzer reaching the unplug paths of the controller. A hand-written trace reproduced that bug instead ([LSI proof](../qemu-project__qemu__lsi53c895a-unplug-uaf/README.md)).
- The IDE disks were `null-co` devices, so the runs didn't exercise real block-device latency or a CD-ROM media change.

## Source review

Source review of the same three trees is on the [audit notes page](../../docs/audits/exp-u47-2026-12-14.md#checked-and-found-clean). [`source-review/source-spotcheck.log`](source-review/source-spotcheck.log) is the spot check of those claims by the verification pass.

## Files

| Path | What |
|---|---|
| `campaign-stats.md` | the statistics of all three waves: two tables from `harness/campaign-stats.py` with text added around them; its last line calls all five aborts the TRIM abort, which the job log can't confirm |
| `harness/` | build, campaign and triage scripts, the harness changes, the Xen stand-ins |
| `wave1/` | wave 1 job logs (`run.log`, `fuzz.log`) and the wave log |
| `smoke/` | 15 short smoke runs before the campaign, at least one per target |
| `build-logs/` | build logs that list the patches applied to each build; `build-r43f2.out` is the failed attempt |
| `source-review/` | the source spot check of the verification pass |

In the logs, neutral names such as `/srv/audit` and `build-host-1` replace lab host names, internal work paths and internal audit labels. The same replacement renamed the harness files and the functions and environment variables that carried an audit label. Nothing else was changed. Fuzzing corpora and crash inputs (binary) are not included.

Models used: harness, builds and fuzzing by Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, triage by the same three, second pass by Gemini 4 Carbon and Gemini 4 Neon, review of this text by Gemini 4 Neon, Gemini 4 Carbon, GPT 6.3 Astra and, as a fallback, Claude Opus 5.5, text by Claude Opus 5.5, fact checks by Claude Fable 5.2 and Claude Opus 5.5.

Written with AI assistance.
