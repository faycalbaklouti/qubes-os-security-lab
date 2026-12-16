# Xen 4.19.6 and 4.22.0: fuzzing the instruction emulator and the CPU-policy code

About six hours of fuzzing per campaign found no crash in Xen's x86 instruction emulator or in its CPU-policy code. That holds for Xen 4.19.6, which Qubes OS R4.3 ships, and for Xen 4.22.0, which the R4.4 development version builds. The only defect was a 48-byte leak per input in the CPU-policy test harness. That code isn't part of the hypervisor, and no qube can reach it.

This folder belongs to the [audit of 15 December 2026](../../docs/audits/exp-u56-2026-12-15.md).

## What ran

The harnesses come from Xen's own `tools/fuzz` directory, in the release trees of 4.19.6 and 4.22.0. [`scripts/fuzz-build.sh`](scripts/fuzz-build.sh) builds them with clang 18.1.3, libFuzzer and AddressSanitizer, without UBSan.

- The emulator harness is upstream's `libfuzzer-harness`. Xen 4.19.6 predates its make rule, so the build script adds the same rule there.
- The CPU-policy harness is a small libFuzzer entry point that the build script writes. It calls `check_policy()` from upstream's AFL harness, `afl-policy-fuzzer.c`, once per input.

[`scripts/fuzz-run.sh`](scripts/fuzz-run.sh) runs libFuzzer in fork mode. The emulator campaigns used 7 jobs and the policy campaigns 1 job. Each input had 10 seconds and each job 2,560 MB of memory. Crashes, timeouts and out-of-memory stops were saved as artifacts, and fuzzing went on after them.

All four campaigns ran on one KVM host with KSM on, which can affect timing and timeouts but not the harness result for an input.

## Timeline

1. The first segment of every campaign ended at 03:20 or 03:21 UTC, after 1,921 to 1,959 seconds of fuzzing. libFuzzer reported `MERGE: failed to parse the control file` because its temporary files had disappeared ([log of one campaign](campaigns/run-emul-4.22.0/fuzz-seg1.log)).
2. At 03:40:21 UTC the campaigns resumed from their saved corpora, for the rest of their six hours, with each temporary directory inside its run directory.
3. At 05:51:41 UTC the emulator campaigns restarted with `-close_fd_mask=1` because logging every emulator callback was filling the host disk. The option discards harness stdout but keeps sanitizer reports.

## Results

[`stats.md`](stats.md), made by [`scripts/fuzz-stats.py`](scripts/fuzz-stats.py) from the last status line of each segment:

| Campaign | Fuzzing time (s) | Executions | Coverage (`cov`) | Features (`ft`) | Crashes | Timeouts | Out of memory |
|---|---:|---:|---:|---:|---:|---:|---:|
| emulator, 4.19.6 | 21,570 | 301,589,323 | 17,567 | 18,260 | 0 | 3 | 0 |
| emulator, 4.22.0 | 21,570 | 360,715,999 | 18,381 | 18,662 | 0 | 4 | 0 |
| CPU policy, 4.19.6 | 21,620 | 3,782,575,727 | 367 | 289 | 0 | 0 | 10 |
| CPU policy, 4.22.0 | 21,656 | 3,710,613,219 | 354 | 274 | 0 | 0 | 6 |

The emulator campaigns saved 5 and 8 timeout artifacts, more than the table reports because it sums only each segment's final status counts. Both policy campaigns saved the empty input as their out-of-memory artifact. [`scripts/fuzz-triage.sh`](scripts/fuzz-triage.sh) ran each artifact alone, three times, on both builds. Every run exited with code 0 in at most 0.031 seconds and printed no sanitizer report ([`triage/final/summary.txt`](triage/final/summary.txt)). Parallel jobs probably caused the timeouts through host load.

## The CPU-policy harness leaks memory

This is a non-security bug in a test harness, rated `bug:low`. It stays in this tracker, because the audit sends no non-security reports upstream.

`check_policy()` in `tools/fuzz/cpu-policy/afl-policy-fuzzer.c` allocates two buffers and frees only one of them. Line 86 frees `leaves` but never the MSR buffer allocated at line 25. The code is unchanged from 4.19.6 to staging, and the [second reading](../xenproject__xen__4.22-guest-reachable-source-review/source-audit-second-family.txt) quotes it in its section N03.

Under AFL, the harness runs each input in a fresh process, so the leak doesn't accumulate. A libFuzzer job runs many inputs in one process, so its memory grows with every input until it reaches the RSS limit. This caused all 16 out-of-memory stops. The replays in [`triage/oom/`](triage/oom/) show both parts:

| Replay of the empty input | 4.19.6 | 4.22.0 |
|---|---|---|
| leak detection on, `-runs=200000` | LeakSanitizer: `Direct leak of 48 byte(s)` from `check_policy` at `afl-policy-fuzzer.c:25`, exit 77 | the same |
| `-runs=1`, peak RSS | 32,036 kB | 32,160 kB |
| `-runs=2000000`, peak RSS | 499,444 kB | 499,020 kB |

A fix would free that buffer next to `free(leaves)`.

## Reproduce

The scripts run in `/work/fuzz`, with one Xen tree per version in a directory named after it. In this folder, `/work` replaces the lab path that the runs used.

```sh
sh scripts/fuzz-build.sh 4.22.0 # writes build-4.22.0.log
sh scripts/fuzz-run.sh 4.22.0 emul 7 21600 # or: policy 1 21600
```

To replay a saved artifact, turn its hex dump back into bytes and run the harness on it, as the triage script does:

```sh
xxd -r artifacts/run-emul-4.22.0/timeout-e9add377d0e2b2fb704be1772e63951593c27847.hex > input
ASAN_OPTIONS=abort_on_error=1:detect_leaks=0 \
  xen-4.22.0/tools/fuzz/x86_instruction_emulator/libfuzzer-harness -runs=3 -timeout=60 -close_fd_mask=1 input
```

The empty files `oom-da39...hex` and the two empty `timeout-*.hex` files stand for zero-byte inputs.

## What was not covered

- UBSan, and other sanitizers than ASan.
- Other harnesses than these two, and any fuzzing of hypercalls on a running Xen.
- The corpora, which are binary files and not published here (9,396 and 9,703 emulator inputs, 47 and 48 policy inputs).

## Files

| Path | What it is |
|---|---|
| [`scripts/`](scripts/) | build, run, restart, triage and statistics scripts |
| [`build-4.19.6.log`](build-4.19.6.log), [`build-4.22.0.log`](build-4.22.0.log) | build logs |
| [`campaigns/`](campaigns/) | libFuzzer output (`fuzz-*.log`) and metadata (`meta-*.txt`) of each segment |
| [`stats.md`](stats.md), [`stats-detail.txt`](stats-detail.txt), [`fuzz-final.log`](fuzz-final.log) | statistics and the end-of-run log |
| [`artifacts/`](artifacts/) | every saved artifact, as an `xxd` hex dump |
| [`triage/final/`](triage/final/) | the replay of each artifact on both builds |
| [`triage/oom/`](triage/oom/) | the replays of the leak |

The host name in the metadata is replaced by `emulation-host`, and its boot ID by `<removed>`. Nothing else was changed.

Models used: fuzzing and triage by Claude Opus 5.5, check of the statistics, the triage and the leak by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
