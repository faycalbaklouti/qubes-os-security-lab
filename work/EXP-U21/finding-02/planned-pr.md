<!-- DRAFT, NOT QUEUED: tracker-only (test infrastructure, no user report). Kept ready in case the
orchestrator decides to submit. Prose must be polished by the prose model and checked by a clarity judge
first. Target: QubesOS/qubes-core-qubesdb, base main. -->

Title: fuzz: let db-daemon_fuzzer reach the message parser [bug:low]

`db-daemon_fuzzer` returns before it reads any input, so every input runs the same 11 edges and the
daemon's vchan message handling gets no fuzzing from it.

The harness zero-fills `struct db_daemon_data`, so `vchan_pending_hdr.type` starts as 0 instead of
`QDB_INVALID_CMD`. `handle_vchan_data()` takes that as an already received header with type 0, rejects it,
and returns before calling `libvchan_recv()`. With that fixed, replies to valid messages dereference the NULL
`vchan_buffer`, and a truncated message makes the loop spin because `handle_vchan_data()` returns 2. This
commit sets the pending header like the daemon does, creates the write queue, and stops when
`handle_vchan_data()` returns anything but 1.

| harness, 60 s, seed corpus | edges | corpus kept |
|---|---|---|
| main | 11 | 1 input, 1 byte |
| with this commit | 151 | 243 inputs |

Both runs used ASan and libFuzzer on one core; neither found a crash or leak.

<details><summary>Fuzzer output</summary>

(paste finding-02/poc/upstream-fuzzer-60s-stock.log and -fixed.log)

</details>

Written with AI assistance.
