# The upstream qubesdb fuzzer never reaches the message parser

`fuzz/db-daemon_fuzzer.c` in `qubes-core-qubesdb`, the harness that OSS-Fuzz builds for the qubesdb daemon, returns before it reads a single byte of input. Every input exercises the same 11 edges, so the dom0 code that parses messages from a qube's qubesdb daemon gets no fuzzing from it. This is a test-infrastructure bug with no security impact of its own. Every qube can reach that parser, and the project relies on this harness for continuous fuzzing. It stays in this repository as `bug:low` ([audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md)), with a 6-line fix.

| | |
|---|---|
| Component | `qubes-core-qubesdb`, `fuzz/db-daemon_fuzzer.c` |
| Versions | upstream `main` at `ec6e8299` (= `v4.3.4`); the bug dates to the introduction of the harness in `03719a5` (24 June 2019) |
| Evidence tier | the upstream fuzzer itself, before and after the fix, 60 s each |

## Why it happens

The harness zero-fills the daemon state, so the pending header's type starts as 0. The daemon itself starts it as `QDB_INVALID_CMD` (0xff), meaning "no header pending". `handle_vchan_data()` therefore takes the all-zero struct as an already received header, sees type 0 (`QDB_CMD_READ`, which isn't allowed on vchan), returns 0, and the harness loop ends before calling `libvchan_recv()`.

That fix alone exposes two more problems. The vchan write buffer is NULL, so the first reply to a valid message dereferences NULL. And the loop `while (fuzz_size && handle_vchan_data(&d))` spins forever when `handle_vchan_data()` returns 2 ("wait for more data") on a truncated message, where the daemon's own main loop goes back to `select()`.

## Fix

[`patch/0001-fuzz-let-db-daemon_fuzzer-reach-the-message-parser.patch`](patch/0001-fuzz-let-db-daemon_fuzzer-reach-the-message-parser.patch): initialize the pending header like the daemon does, create a vchan write queue (freed at the end), and stop when `handle_vchan_data()` returns anything but 1.

## Results

Both runs built the same `main` daemon sources with AddressSanitizer and libFuzzer, seeded with the harness's own seed corpus, on one core of an Ubuntu build host ([`poc/upstream-fuzzer-60s-stock.log`](poc/upstream-fuzzer-60s-stock.log), [`poc/upstream-fuzzer-60s-fixed.log`](poc/upstream-fuzzer-60s-fixed.log)). The host's KSM status wasn't recorded. Edge counts don't depend on it.

| Harness | Edges (`cov`) | Corpus kept | Runs in 60 s | Crashes or leaks |
|---|---|---|---|---|
| upstream `main` | 11, flat for the whole run | 1 input of 1 byte | 5,261,350 | none |
| with the fix | 151 | 243 inputs, 96 KiB | 5,773,448 | none |

Stock, then fixed:

```text
#5261350	DONE   cov: 11 ft: 12 corp: 1/1b lim: 4096 exec/s: 86251 rss: 523Mb
```

```text
#5773448	DONE   cov: 151 ft: 652 corp: 243/96Kb lim: 4096 exec/s: 94646 rss: 433Mb
```

The [13 December round](../QubesOS__qubes-core-qrexec__parser-fuzzing-2026-12-13/README.md) fuzzed the same parser with its own harness, which keeps more state (a prepopulated database, watches, local clients, partial messages), and found no crash.

## Duplicate check

`qubes-core-qubesdb` PR #47 (2022, "Fix OSS Fuzz integration") only disabled memory zeroing in fuzz builds. No issue or PR about the pending header was found, and a search of qubes-issues for the qubesdb fuzzer gave no result.

## Limits

The audit alone wrote and tested the fix. No independent review. The harness ran manually from the same sources, outside OSS-Fuzz.

## Files

| Path | What |
|---|---|
| `patch/` | the fix |
| `poc/` | the two 60-second runs |

In the logs, `build-host-1` replaces the build host's name. Nothing else was changed.

Models used: finding by Claude Opus 5.5, patch by Claude Opus 5.5, verification by Claude Opus 5.5, text by Claude Fable 5.1.

Written with AI assistance.
