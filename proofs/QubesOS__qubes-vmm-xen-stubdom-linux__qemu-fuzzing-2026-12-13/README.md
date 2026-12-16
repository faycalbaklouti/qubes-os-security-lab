# Stubdomain QEMU fuzzing, 13 December 2026

Two jobs saved inputs that point at new bugs. The EHCI job found an assertion abort ([EHCI proof](../qemu-project__qemu__ehci-invalid-qtd-pid-abort/README.md)), and every IDE job lost a worker to a hang in the DMA helpers ([DMA proof](../qemu-project__qemu__dma-helpers-partial-map-hang/README.md)). Every other report of the campaign was a known bug, a harness artifact or a slow input. The 24 jobs fed 42,474,125 inputs in 23.7 job-hours of fuzzing, over 4 hours of wall-clock time on 8 shared cores. This was the first stubdomain QEMU fuzzing round. The [14 December round](../QubesOS__qubes-vmm-xen-stubdom-linux__qemu-fuzzing-2026-12-14/README.md) built on it. A clean run doesn't prove the absence of bugs. The [audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md) give all seven verdicts.

## What a qube can reach

Each HVM's QEMU runs in its own Linux stubdomain. The device set was recorded live on a bare-metal Qubes OS 4.3.2 system with `xen-hvm-stubdom-linux-4.3.4-1.fc41` (QEMU 9.0.2), `xen-4.19.6-7.fc41` and `qubes-core-dom0-4.3.53-1.fc41`, from the stubdomain's command line, the `dm-argv` entry in XenStore and QEMU's own `info qtree` ([`devset/live-baremetal/`](devset/live-baremetal/), five throwaway HVM variants, removed afterwards). KSM was off on that system.

Every HVM can reach, after boot: the standard VGA with 16 MiB of video memory, `usb-ehci` with a `usb-tablet`, the PIIX3 and PIIX4 platform devices (`isa-fdc` without drives, two `i8257` DMA controllers, `i8042` with a PS/2 keyboard and mouse, `fw_cfg` with its DMA interface on HVMs that boot the dom0-provided kernel, `port92`, `PIIX4_PM` with SMBus, the reset control register and the `piix3-ide` controller registers) and `xen-platform`. Standalone HVMs without PV drivers also keep `rtl8139` and three `ide-hd` disks. Opt-in devices: `ide-cd` (`qvm-start --cdrom`), `cirrus-vga`, `intel-hda` with `hda-duplex`, and `nec-usb-xhci` with `usb-host` in the full stubdomain. `lsi53c895a` with a `scsi-hd` exists only on HVMs that boot the dom0-provided kernel, which unplugs it at the start of boot. Xen emulates the RTC, HPET, PIT, PIC and IOAPIC itself, so those never reach QEMU.

## Builds

| Tag | What it is |
|---|---|
| `release4.3` | QEMU 9.0.2 + the 21 Qubes `release4.3` patches (`45b6b8687b08`), as shipped: the control, expected to hit the known bugs |
| `r43fix` | `release4.3` + the QEMU fixes of this tracker as of 13 December (advisories 30, 38 and 46), so that known bugs don't hide new ones |
| `main` | QEMU 11.1.3 + the Qubes `main` patches (4.4.0, `33cfacfd50a1`) |

All three were built with Ubuntu clang 18.1.3, libFuzzer, AddressSanitizer and UndefinedBehaviorSanitizer from the upstream tarball plus the branch's patch queue in `series` order ([`harness/build.sh`](harness/build.sh), [`harness/build2.sh`](harness/build2.sh); logs in [`build-logs/`](build-logs/)). The Qubes GUI display backend is replaced by a stand-in with the same surface size arithmetic, and Xen is not part of the builds.

## Harness

The harness is QEMU's own `generic-fuzz` target, one job per device group, with `QEMU_FUZZ_ARGS` and `QEMU_FUZZ_OBJECTS` limited to the device set above ([`harness/targets.sh`](harness/targets.sh)). The `xenfv` machine needs Xen, so the targets use the `pc` machine it is built on. One test-only hook, `QEMUFUZZ_GFX_UPDATE`, refreshes every console after each clock step, the way the Qubes GUI backend keeps refreshing the display. A 25-second A/B run showed that QEMU's own console refresh already reaches the draw code and that the hook adds about 3% more edges ([`hookcheck/`](hookcheck/)). Jobs ran with `-fork=1 -timeout=25 -rss_limit_mb=3072`, pinned to cores 0-7 of one Ubuntu build host. That host's KSM status wasn't recorded. The only numbers here that touch memory accounting are libFuzzer's out-of-memory counts, which measure each process's own resident set.

## Waves and numbers

| Wave (UTC, 13 December) | Jobs | Budget per job |
|---|---|---|
| w1, 00:25 to 01:50 | `r43fix`: vga-std, ehci-tablet, pc-misc, rtl8139, ide-hd, intel-hda, xhci, cirrus | 75 min |
| w2, 01:50 to 03:15 | `main`: the same 8 targets, seeded from wave 1's corpora | 75 min |
| w3, 03:15 to 04:25 | `r43fix` and `main`: ide-cd, lsi-scsi, default-all; `release4.3`: vga-std, ide-hd | 60 min |

One row per job, with libFuzzer's own counts: [`campaign-stats.md`](campaign-stats.md), built from the job logs by [`harness/campaign-stats.py`](harness/campaign-stats.py). Per target and build, the fuzzing time up to the job's last statistics line and the number of inputs:

| Device(s) | Time per build | Inputs | Result |
|---|---|---|---|
| standard VGA, with display refreshes | `r43fix` 75 min, `main` 76 min, `release4.3` 60 min | 2.37 M, 1.27 M, 1.50 M | no crash; 72 out-of-memory reports on `release4.3` are the surface leak of advisory 38, gone on the other two builds |
| `cirrus-vga` | `r43fix` 75 min, `main` 75 min | 2.87 M, 1.57 M | no crash |
| `usb-ehci` + `usb-tablet` | `r43fix` 76 min, `main` 76 min | 3.84 M, 1.59 M | one new bug, the EHCI abort |
| PC platform (`isa-fdc`, `i8257`, `i8042`, `fw_cfg`, `port92`, `PIIX4_PM`, reset control, `piix3-ide` registers) | `r43fix` 75 min, `main` 75 min | 4.20 M, 1.77 M | no crash |
| `rtl8139` | `r43fix` 77 min, `main` 75 min | 2.84 M, 1.40 M | no crash |
| `intel-hda` + `hda-duplex` | `r43fix` 75 min, `main` 75 min | 3.97 M, 1.92 M | no crash |
| `nec-usb-xhci` + `usb-tablet` + `usb-storage`, standing in for `usb-host` | `r43fix` 75 min, `main` 75 min | 3.78 M, 1.70 M | no crash |
| `lsi53c895a` + read-only `scsi-hd` | `r43fix` 60 min, `main` 61 min | 0.93 M, 0.71 M | no crash; 9 timeouts on `r43fix` are slow inputs, not hangs (below) |
| every default device at once | `r43fix` 60 min, `main` 61 min | 0.87 M, 0.47 M | no QEMU crash; 5 saved inputs (4 logged assertions) on `r43fix` are in the fuzzer itself (below) |
| `piix3-ide` + `ide-hd` | `r43fix` 23 min, `main` 3.6 min, `release4.3` 11 min | 1.34 M, 0.11 M, 0.60 M | every job lost a worker to the DMA hang and was killed 600 s after its budget |
| `piix3-ide` + `ide-cd` | `r43fix` 6.5 min, `main` 16 min | 0.39 M, 0.45 M | the same hang |

The hang cut every IDE job short, limiting coverage to 3.6 to 23 minutes of fuzzing per build. The 14 December round re-ran those jobs on builds with the DMA fix. And the `cov` and `ft` columns of `campaign-stats.md` are libFuzzer's fork-mode totals. Jobs that started from seeded corpora also count what the seed merge reached, so they can't be compared with the wave 1 jobs that started empty.

## Every report the campaign produced

| Report | Where | Verdict |
|---|---|---|
| `usb_ep_get` assertion via `ehci_execute()` | `r43fix/ehci-tablet` 1, `main/ehci-tablet` 1; both crash when replayed alone | new: [EHCI proof](../qemu-project__qemu__ehci-invalid-qtd-pid-abort/README.md) |
| hang in `bdrv_aio_cancel()` from `ide_bus_reset()`, bounce buffer busy | all 5 IDE jobs; no artifact, because libFuzzer's timeout can't fire inside QEMU | new: [DMA proof](../qemu-project__qemu__dma-helpers-partial-map-hang/README.md) |
| UBSan: NULL address space in the DMA unmap path from `ide_dma_cb()` | `main/ide-cd` 11, `main/ide-hd` 3, part of `release4.3/ide-hd` 27 | known: an unstarted DMA callback survives a reset, advisory 46, tracker patch `p3-qemu-902/0018`; 0 hits on `r43fix`, which carries it. The patch targets 9.0.2, and the campaign hit the bug on 11.1.3 too |
| division by zero at `hw/ide/core.c:659` | `release4.3/ide-hd` | known: upstream `6c712a86f6`, fixed on `r43fix` and `main` |
| other aborts in `ide_dma_cb()` | `release4.3/ide-hd` | known: tracker patches `0011` and `0018`; 0 hits on `r43fix` |
| out of memory (over 3 GB) | `release4.3/vga-std` 72 | known: the R4.3 GUI surface leak of advisory 38; 0 on `r43fix` and `main` |
| misaligned 32-bit load in `ide_data_readl()` | `r43fix/ide-hd` 1 | harmless on x86; the alignment check was suppressed afterwards |
| `pci_enum` assertion in `generic_fuzz.c` after an ACPI hot-unplug | `r43fix/default-all`: 5 saved inputs, 4 logged reports | a bug in the fuzzer's own device list, not in QEMU |
| timeouts in `lsi53c895a` SCRIPTS memory moves | `r43fix/lsi-scsi` 9 | slow inputs under ASan, bounded by `LSI_MAX_INSN`; replays finish |

The signature counts libFuzzer copied into the job logs are in [`verification/dedup-fuzzlogs.txt`](verification/dedup-fuzzlogs.txt). The IDE, default-all and LSI artifacts don't crash when replayed alone (the `.on-*.txt` files next to each job's `artifacts/`): an earlier input builds the bad state, and the fuzzer's reset between inputs doesn't clear it. They were classified from the reports in the job logs and by comparing builds with and without the tracker's fixes ([`triage/triage-log.txt`](triage/triage-log.txt), kept as written, with the model labels of that pass).

## Verification pass

A later pass on the same host recounted the signatures, spot-checked four source claims of the clean-surface review (one line range corrected), and built a stock and a fixed `qemu-system-i386` for each of four trees (the three builds above and upstream master `20c0565dea`, v11.2.0-rc4), plus two single-patch builds on master. All 100 qtest and test-suite runs of the two proofs were done in that pass ([`verification/matrix.log`](verification/matrix.log), [`verification/results-table.md`](verification/results-table.md)). Binary hashes are in [`verification/bin-sha256.txt`](verification/bin-sha256.txt). Two mistakes were caught on the way: two binaries labelled "stock" carried the EHCI fix, which a search for the fix's message string in the binaries revealed. They were relabelled and true stock binaries were rebuilt ([`verification/logs/verify-build.log`](verification/logs/verify-build.log)). The QEMU policies that decide where these bugs can go are quoted as written in [`verification/qemu-policy-excerpts.md`](verification/qemu-policy-excerpts.md), and the upstream history of the touched code in [`verification/upstream-history.md`](verification/upstream-history.md).

## Limits

- No reproducer ran inside a live Qubes HVM. The device set was recorded live. The bugs were shown on sanitizer builds driven by qtest.
- Xen isn't part of the builds. `xen-platform` and `xen_pt` (PCI passthrough) weren't fuzzed in this round; `xen-platform` was reviewed in the source, and both were fuzzed in the 14 December round.
- `usb-host` is replaced by emulated USB devices, and the Qubes GUI backend by a stand-in.

## Files

| Path | What |
|---|---|
| `campaign-stats.md` | one row per job, from the job logs |
| `harness/` | build, target, campaign, replay and statistics scripts |
| `build-logs/` | configure, build and patch-apply logs of the three fuzz builds |
| `jobs/<build>/<target>/` | `run.log` and `fuzz.log` of every job, and the replay output of every saved artifact (`artifacts/*.on-<build>.txt`) |
| `smoke/` | short smoke runs before the campaign, per build and target |
| `hookcheck/` | the 25-second A/B run of the display-refresh hook |
| `triage/` | the triage log of the campaign pass and its replay-pipeline test |
| `verification/` | build and test scripts, build logs, binary hashes, the full test matrix and its results table, the signature recount, policy excerpts, upstream history |
| `upstream-fix-lists/` | the lists of upstream QEMU fixes after 9.0.2 and 11.1.3 that touch the device set, used for the clean-surface review on the audit notes page |
| `devset/live-baremetal/` | the live device-set recording: per variant the device-model arguments, `info qtree`, `info pci`, `info usb`, `info block`, `info mtree`, the libvirt XML, qube preferences and features, and the stubdomain console tail |

In the logs and scripts, `build-host-1` replaces the build host's name, `baremetal-host-1` the bare-metal host's name, `/srv/audit/qemu-fuzz` the internal work path, `qemu-fuzz` an internal campaign label (also in the `QEMUFUZZ_GFX_UPDATE` hook name), and the test qubes carry role names (`test-hvm`, `test-net`, `test-hvm-kernel`). Nothing else was changed. Fuzzing corpora and the saved crash, timeout and out-of-memory inputs (binary) are not included.

Models used: a first attempt by Gemini 4 Carbon that declined before doing any work, then the device-set recording, builds, campaign and triage by a pass whose model the lane files don't record (its triage entries after 03:22 UTC are labelled Gemini 4 Carbon and Gemini 4 Neon), verification by Claude Opus 5.5 (the recount, the reproducers, the test matrix and the lane's own reports), text by Claude Fable 5.1.

Written with AI assistance.
