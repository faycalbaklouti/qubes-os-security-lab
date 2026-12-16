# Round 2 (patch) answers, RESUBMIT-V3-core-qrexec-2-PR-259

Critic: GPT 6.3 Astra. Author: Claude Opus 5.5. Shortstat against `main` before this round: 3 files, +132 -4; after: 3 files, +133 -5 (one changed line, the flag's type).

## Blocking

1. `terminate_requested` stays a plain `int`. Fixed in the owner (outcome a). The second argument is better than my round-1 answer: the neighbouring `child_exited` already uses `volatile sig_atomic_t`, and with this change the loop depends on the handler's write after `ppoll()`. The fix commit now declares `static volatile sig_atomic_t terminate_requested;` and its message says so in one sentence. Termination of an idle agent sleeping in `ppoll()` is covered by every socket test: `stop_agent()` sends SIGTERM to the idle agent and waits for it, so a missed SIGTERM would hang the suite (407 passed, 407 under ASan/UBSan).
2. The live run is outstanding. In progress on the bare-metal test machine: the change on 4.3.15 (changed lines identical to the fix commit; only the context of `handle_new_process()` differs, its `cmdline_for_logging` parameter), a stock qube and a qube with the change, idle windows, expiry of an incomplete trigger request then idle again, eight alternating rounds of 25 allowed calls from each qube with a 30 s timeout per call (hangs recorded), a denied call, 200 `qvm-run` calls each, the signal masks of the data handling process and its `logger`, three SIGTERM restarts, shutdown time, and the patched qube again with the official packages reinstalled. Its result goes into FACTS.md and the shape round.

## Non-blocking

- Expiry scan, signal-mask mechanism and the child-only unblock: kept.
- Share the refusal exchange of the idle test: rejected. It is one copy of an eight-line exchange in another test. It makes sure the main loop runs before the samples are taken, because a sample taken while the agent still reads dom0's HELLO would see a later wakeup. Sharing it would mean editing `test_trigger_service_refused`, an existing test whose behaviour this change doesn't touch (C4.3).
- Comment wording in the idle test: done ("Wait for two matching samples with the main thread asleep and its signal mask empty, as ppoll() sets it.").
- First commit wording: done ("If SIGTERM arrives just before ppoll(), the agent could then sleep until the next event.").
- Second commit subject and body: done (`tests: check qrexec-agent idle wakeups and SIGTERM handling`, split sentences, "The idle and busy-agent tests fail on main.").

Results on the new tree `1ebd7eb4` -> now `d1bfa463`: fix-only commit 404 passed, both commits 407, ASan/UBSan 407, black and pylint clean; the arms are unchanged (on `main` plus the tests the idle and busy tests fail; without the pending check only the busy test fails; without the unblock only the data-process test fails).
