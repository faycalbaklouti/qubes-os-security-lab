# finding-02: the upstream qubesdb fuzzer never reaches the message parser

`qubes-core-qubesdb/fuzz/db-daemon_fuzzer.c`, the harness OSS-Fuzz builds for the qubesdb daemon (the
`qubes-os` project's `build.sh` runs `make -C fuzz` in `qubes-core-qubesdb`), returns before it reads a
single byte of input. Every input exercises the same 11 edges, so the dom0 code that parses messages from
a qube's qubesdb daemon (`handle_vchan_data()` and the handlers behind it) gets no fuzzing from it.

This is a test-infrastructure bug with no security impact of its own. It matters because that parser is
reachable from every qube, and the project relies on this harness for continuous fuzzing.

| | |
|---|---|
| Component | `qubes-core-qubesdb`, `fuzz/db-daemon_fuzzer.c` |
| Versions | upstream `main` `ec6e8299` (= `v4.3.4`); the harness has looked like this since it was added in `03719a5` (2019-06-24) |
| Severity | low (test infrastructure) |
| Evidence tier | harness: the upstream fuzzer itself, before and after the fix, 60 s each |
| Upstream | tracker-only (no user report) |

## Why it happens

The harness zero-fills `struct db_daemon_data`, so `vchan_pending_hdr.type` starts as 0. The daemon itself
starts it as `QDB_INVALID_CMD` (0xff), meaning "no header pending". `handle_vchan_data()` therefore takes
the all-zero struct as an already received header, sees type 0 (`QDB_CMD_READ`, which is not allowed on
vchan), returns 0, and the harness loop ends before calling `libvchan_recv()`.

Fixing only that exposes two more problems. `d.vchan_buffer` is NULL, so the first reply to a valid
message dereferences NULL in `buffer_datacount()`. And `while (fuzz_size && handle_vchan_data(&d))` spins
forever when `handle_vchan_data()` returns 2 ("wait for more data") on a truncated message, where the
daemon's own main loop goes back to `select()`.

## Fix

`patch/0001-fuzz-let-db-daemon_fuzzer-reach-the-message-parser.patch` (6 added or changed lines):
initialize the pending header like the daemon does, create a vchan write queue (freed at the end), and
stop when `handle_vchan_data()` returns anything but 1.

## Evidence

`poc/upstream-fuzzer-60s-stock.log` and `poc/upstream-fuzzer-60s-fixed.log`, both built from the same
`main` daemon sources with ASan and libFuzzer, seeded with the harness's own `seed-corpus/`, one core:

| harness | edges (cov) | corpus kept | runs in 60 s | crashes or leaks |
|---|---|---|---|---|
| upstream `main` | 11, flat for the whole run | 1 input of 1 byte | 5,261,350 | none |
| with the fix | 151 | 243 inputs, 96 KiB | 5,773,448 | none |

The EXP-U21 harness H5 covers the same parser with more state (prepopulated database, watches, local
clients, partial messages) and found no crash in its campaign; see `covered-clean.md`.
