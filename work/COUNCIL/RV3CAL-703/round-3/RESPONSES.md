# RV3CAL-703 round 3: responses (Claude Opus 5.5, 16 Dec 2026)

Round 3 was the last round under the three-round cap, so the item was held (PR-703/HOLD.md). The orchestrator
granted round 4 on 16 Dec 03:39Z (`GRANT-ROUND-4`) with decisions on the three blocking points; they are
applied in branch `rv3-703` at `b2c60a4f` (programs `e1822e24`, tree `82ea2f5b`; tests `b2c60a4f`, tree
`87e1e5f6`). `git diff --shortstat 573c5c05`: before 17 files, 2907 insertions, 6 deletions; after 17 files,
2905 insertions, 6 deletions.

## BLOCKING

1. `qvm-connect-udp.rs:231-232`, delete `armed = None` and its comment. **Fixed in the owner** (commit
   `e1822e24`). Checked before deleting: `Senders::due` is a lower bound that `admit()` only sets when it is
   None and `expire()` recomputes from the survivors. The timer fires at `due + QUIET`; every sender that
   survives `expire(now)` has `last + IDLE > now > due`, so the new `due` is later or None, and the
   comparison at the top of the loop rearms the timer. When it is None, the branch is disabled until
   `admit()` sets `due = now + IDLE`, which is also later than the old value.
2. `lib.rs:485-488`, remove `.max(1e-6)` from `rate()`. **Fixed in the owner** (commit `e1822e24`). Its only
   caller is `Room::learn()` (grep: `rate(` has no other call), which returns before calling it when
   `time < BLIND_PAUSE` (2 ms).
3. `lib.rs:822-834`, delete `a_pace_learned_long_ago_is_not_used_again`. **Rejected as a deletion, fixed as
   a rewrite** (orchestrator decision 3; commit `b2c60a4f`). It is the only test that a pace learned before
   `PATIENCE` of silence is dropped; the tests at 695-740 and 836-854 don't reach that branch with a known
   pace. The rewrite no longer reads the private `room.pace`: it asserts on the pause `answer()` returns
   after a silence of `PATIENCE - 1 ms` (longer than `FIRST_PAUSE`, from the known pace) and of `PATIENCE`
   (exactly `FIRST_PAUSE`, the pause for an unknown pace). It passes on the new tree (`ci/logs/pr703-c2-b2c60a4f.txt`).

## NON-BLOCKING

- Smallest feature vs pacing, batching and ring sizing: agreed, kept; no change.
- `Senders` owns admission, activity and expiry: agreed; no change.
- `forward()` and `Pacer` ownership: agreed; no change.
- `batch.rs` segmentation eligibility, probe and fallback: agreed; no change.
- No existing UDP forwarding helper; keep `UdpTestCase` and the ring-option check: agreed; no change.
- `run-tests:13` keeps `|| exit`: agreed; no change.
- `DECISION.md`, the claim that the final tree equals the posted tree: **fixed**. That sentence described the
  first split (`e3fc0db6`, before round 1), not the revision. DECISION.md now names the round-4 trees and
  says the release code changed in two lines, so the live run was repeated on the new tree.
