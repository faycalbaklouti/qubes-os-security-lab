**Resolved 16 Dec 2026 05:2x UTC:** the orchestrator granted round 4 (GRANT-ROUND-4, 03:39Z). Points 1 and 2 were applied
and point 3 rewritten (test asserts on `answer()`'s pause), CI passed on both commits, the live run was repeated on the new
tree (bare metal, 16 Dec), and shape round 4 on tree `87e1e5f6` came back clean (ship). Queued as
`JUDGE-QUEUE/items/RESUBMIT-V3-core-agent-linux-703.json`. The record below is kept as it was written.

# QubesOS/qubes-core-agent-linux#703: held for the orchestrator (RESUBMIT-V3, 16 Dec 2026)

**Status: held. No queue item.** The council RV3CAL-703 reached its last round (3) with blocking points, so this lane stops
here, as the brief and `council.py` require. Nothing was pushed or posted.

## Where the revision stands

Branch `fix/security-hardening` in `PR-703/qubes-core-agent-linux-703.bundle` (not queued), two commits on main `573c5c05`:

1. `dd1751c0` "Add qubes.ConnectUDP and qvm-connect-udp" (tree `75ca647e`): the programs, packaging, CI build packages, man
   page, README; the posted head's message without the tool trailer and without the claim that ids are never reused.
2. `3f7b3cb4` "Add tests for qubes.ConnectUDP and qvm-connect-udp" (tree `740a0bed`): the Rust and Python tests;
   `run-tests` now stops when the Rust tests fail; one shared `udp_socket` helper; the test-only query counter replaced by
   the pacer's existing `seq`.

Against the posted head `47c7d183`: 5 files, 22 insertions, 39 deletions; no line of the forwarding code changed, so the live
run of 12 Dec still covers the behaviour. Each commit passes `./run-tests` and CI's shellcheck line on its own
(`ci/logs/pr703-c1-dd1751c0.txt`, `ci/logs/pr703-c2-3f7b3cb4.txt`). With a failing Rust test the posted head's `run-tests`
exits 0 and the revision's exits 2 (`PR-703/CI.md`).

## Open points of round 3 (shape, GPT 6.3 Astra, verdict shrink)

1. `qvm-connect-udp.rs`: delete `armed = None` and its comment after the expiry timer fires. My reading: correct, the line
   is redundant. When the timer fires at `due + QUIET`, `expire()` removes the sender whose deadline was `due`, so the next
   `due` is later and the existing comparison rearms the timer anyway.
2. `lib.rs`: delete `.max(1e-6)` in `rate()`. My reading: correct, redundant. The only caller, `Room::learn()`, returns
   before calling it when the interval is under `BLIND_PAUSE` (2 ms).
3. `lib.rs`: delete the test `a_pace_learned_long_ago_is_not_used_again`, which reads the private `room.pace`. My reading:
   debatable. It is the only test that a learned pace is dropped after `PATIENCE` of silence; deleting it loses that check.
   Rewriting it to assert on the pause `answer()` returns would keep the check without the private field.

Items 1 and 2 change runtime code (no behaviour change), so after them the live run of 12 Dec no longer covers the exact
code: a new end-to-end run is needed (the harness `logs/s703.sh` of the published proof folder, a Fedora 44 template with the
built RPMs, two qubes and dom0 policy on a bare-metal host).

## What would unblock it

The orchestrator writes `GRANT-ROUND-4` in `/srv/lanes/council/RV3CAL-703/`. A writer lane (Fable 5.1 or Opus 5.5) applies
items 1 and 2, decides item 3 (rewrite or delete), re-runs CI on both commits, repeats the live run of 12 Dec on the new
tree, and runs round 4 as the shape round. The body is written only after that, from a fact sheet of the final tree
(prose_writer and a cut round), with the updated proof page `proof-for-publish/QubesOS__qubes-core-agent-linux__703/`.

## Also recorded

- No reply is owed to valpackett (DECISION.md); that decision doesn't depend on the hold.
- Two points of round 2 went to the tracker instead of this PR: TRACKER-NOTES.md items 1 and 2.
- Attribution gap: the models of the 4-9 Dec revisions of the code are not in our records (attribution record covers the first
  commit, GPT 6.2 Astra). A judge checking "no Gemini span in submitted code" can't confirm it from the records here.
