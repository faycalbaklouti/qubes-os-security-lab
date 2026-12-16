# QubesOS/qubes-core-admin#1006: withdraw (16 Dec 2026)

Lane RESUBMIT-V3-core-admin-3, Claude Opus 5.5 (`anthropic/claude-opus-5-5`; Fable unavailable at the writer gate for every start of this lane).

Decision: close #1006 without merging, push nothing, keep the branch `qmemman-surplus-rate-limit` at 8b194aea. The orchestrator decided this at 10:43Z for the case that patch round 3 or the shape round blocks ("last try").

What happened in this pass (10:45-11:20Z):
- Applied both accepted points of patch round 2 in the code that owns the state: the donor-timeout path now goes through the same `mem_set()` and recording lines as every other target; `TC_10.test_004_max_restored_while_donor_stuck` and `TC_20.test_001_watcher_wakes_idle_worker` (real worker thread, real lock and condition, event-based, bounded waits) test them. Non-blocking points applied (comment wording, test_003 asserts, both commit messages).
- Tree 8bfe8b2ba2beb3809550e531f1adc7306977870a, commits 80e22790 (tests, same tree as ce53466b) and 43a97eab. `git diff --shortstat fb2b66d8`: +295 -21 before (c53cff10), +368 -25 after.
- CI of 43a97eab (.gitlab-ci.yml commands, Fedora 41 container): 14 failed, 1081 passed, failing IDs identical to main's (storage tests without loop devices), none in qmemman; pylint 10.00/10, mypy, black exit 0. Mutations: each targeted test fails (records in work/ci/1006v8b-mut-*).
- Patch round 3 (GPT 6.3 Astra) blocks on a new case: after a donor timeout, a target above an unchanged maxmem is never corrected. Reproduced in this lane (PR-1006/r2c/repro-round3.txt): main 3041.476 -> 3000 MiB, branch stays at 3041.476 MiB.
- So: no shape round, no bare-metal measurement (nothing was swapped on perf2bm or perf3bm; the lock was never taken), no body, no reply in ben's review thread. Instead the withdraw comment, the public page of open cases and the tracker notes.

Reused code: none from other lanes; every line of the unshipped rework was written by Claude Opus 5.5 in this lane (transcripts /srv/lanes/RESUBMIT-V3-core-admin-3/out.jsonl and attempt-*/out.jsonl on aws2).
