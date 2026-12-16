# Round 1 (plan) answers, RESUBMIT-V3-core-qrexec-2-PR-259

Critic: GPT 6.3 Astra (`openai/gpt-6.3-astra`). Author: Claude Opus 5.5.

## Blocking

1. Keep `volatile sig_atomic_t terminate_requested`. Rejected. The flag, its handler and the loop's read of it are the same on `main`; this change adds no new write or read of it. With the change, SIGTERM is delivered only inside `ppoll()`, an external call the compiler must assume can run the handler (its address escapes through `sigaction()`), so the read after `ppoll()` can't be cached, before or after the change. The type is a separate clean-up (one logical change per commit, C1.6; guide section 5); it goes to TRACKER-NOTES.md.
2. No test distinguishes B from C. Fixed. `test_sigterm_while_busy` now first waits until the main loop is blocked outside `ppoll()` (reading the rest of a message from dom0) and asserts that SIGTERM is blocked there, then checks that the pending SIGTERM ends the loop before a new trigger connection is accepted. On `main` plus the tests it fails on the mask assertion; with the fix but without the pending check it fails on the accepted connection; with the fix it passes (logs/r259-arm1-pytest.log, r259-guard1-pytest.log, r259-c2-suite.log). `test_data_process_sigterm_not_blocked` fails only without the unblock (r259-guard2-pytest.log).
3. The earlier hangs. Accepted. The live run alternates allowed qube-to-qube calls from a stock and a patched qube (200 each, from the same starting state, each call under a 30 s timeout) and records every hung call with the qube and where it stopped; the earlier runs (8 of 200 with the posted commit and 1 of 200 with stock in a nested lab, then 2 of 400 each in alternating rounds) are named in the proof page with their links.
4. The live build vs the proposed tree. Accepted. `main` is af105736 (checked 16 Dec). The live packages are v4.3.15 plus this change. In the two changed files, the changed functions are the same on v4.3.15 and `main`: `expire_trigger_clients()` and the main loop of `agent/qrexec-agent.c` don't differ, and `handle_new_process()` differs only in its `cmdline_for_logging` parameter (v4.3.15 lacks it). The proof page records the patch applied to v4.3.15 and its diff against the commit.

## Non-blocking

- Ownership: one scan in `expire_trigger_clients()`, no oldest-client arithmetic: done.
- Clock failure: the function comment now says it returns whether the loop has to wake up later to check again, which covers the `clock_gettime()` failure.
- Pending check inline, no helper: done. Comment wording: "ppoll() leaves SIGTERM pending when a descriptor is ready".
- Signal inheritance: the commit message says the programs the data handling process starts would inherit SIGTERM blocked; no claim about the unit's stop.
- Expiry: the live run checks that an incomplete trigger request expires with no other event and that the wakeups stop after it.
- Socket tests: idle results on base, fix and revert (the revert tree equals base plus tests); each safeguard removed in its own arm.
- Commit order: two commits, the fix and then the tests. C4.7 allows the passing tests first; two of the three tests fail on `main`, so splitting them three ways would add a commit for one test.
- CI coverage: the socket tests ran (vchan-socket installed in the image; they are in the 404 and 407 counts); ASan/UBSan, vim and fuzz runs follow on the final tree; black and pylint clean on both commits.
- Visible description and evidence placement: for FACTS.md and the prose step.
- Maintainer attribution: corrected in PLAN.md; c3513ad is a precedent for avoiding an unneeded wait, not Marek's choice of this design.
