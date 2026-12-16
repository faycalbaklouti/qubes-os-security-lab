# Round 2 (patch) answers, RESUBMIT-V3-core-qrexec-2-PR-261

Critic: GPT 6.3 Astra (second attempt of the round; the first attempt, kept in round-2-incomplete/, had no valid critique: GPT returned nothing, both Gemini critics timed out). Author: Claude Opus 5.5. Shortstat against `main` before this round: 4 files, +74 -7; after: 4 files, +64 -7 (the agent test moved onto the existing `TestAgentStreams.execute()` fixture).

## Blocking

1. Both sides can stall on simultaneous long messages. Out of scope for this change, recorded as its own tracker item (TRACKER-NOTES.md) and stated in the PR body as the one limit, with a question to the maintainers. The stall needs both sides to write more than the free ring space at the same moment: a long command line from dom0 and a long request from the same qube crossing. The same blocking-write pattern already exists on `main`: the agent writes long trigger requests in parts since dbc3ac84, and the daemon's single `libvchan_send()` blocks until the whole message fits. Today the first long message makes a daemon exit instead. Avoiding the stall needs non-blocking output queues in both main loops, a design change for the maintainers to decide; the PR posted before this revision had the same property.
2. The mixed-version result. In progress: the live run on the bare-metal test machine has a qube with the official agent behind the new daemon, and records after a long call the state of that qube's agent and daemon and the result of short calls (cases in e2e/e2e-261.sh). The body will state the measured result.
3. The tests block instead of failing. Rejected, with evidence. On `main` the stuck daemon or agent waits in libvchan-socket's `libvchan_wait()`, which retries `poll()` on `EINTR`, so the fixtures' SIGTERM in `stop_daemon()` and `stop_agent()` can't stop it either; bounding the test reads alone would move the hang into teardown, and bounding teardown means changing the shared fixtures, beyond this fix. The merged dbc3ac84 test of the same kind, `test_max_size_trigger_service`, also blocks on unfixed code. A regression still fails CI, by the job timeout. The arms were run with an outer 60 s limit: each test blocks on `main` and passes in about 0.3 s with the fix.

## Non-blocking

- The agent test now uses `TestAgentStreams.execute()`: done (6 lines instead of 22).
- The v3 test negotiates protocol 3: done (the helper takes the protocol version).
- Commit message wording: done as suggested (subject "Read and write long qrexec requests in parts", the symptom first, "The daemon also sends long command lines in one call, and the agent tries to receive them in one call.", the tests subject "tests: cover control messages larger than the vchan ring", "Without the fix, all five socket tests block.").
- The limits sentence: replaced by "Both service requests and command lines can exceed the 4096-byte control vchan ring."
