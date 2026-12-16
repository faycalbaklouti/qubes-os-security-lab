# Round 2 (patch) responses, author Claude Opus 5.5

shortstat against main: before this round 2 files changed, 82 insertions(+), 8 deletions(-) (tree dd5eed37); after 3 files changed, 89 insertions(+), 17 deletions(-) (tree e86bb16c). Growth: +2 lines in lib/ring.ml (31-bit branch, negative check), +6/-2 in lib/ring.mli (Failure documented, non-blocking 3), the lwt_test runner (-7 lines, blocking 2). For comparison, the PR as posted: 2 files changed, 83 insertions(+), 17 deletions(-) with 38/16 in lib/ring.ml; now 26/7.

## BLOCKING

1. 31-bit: fixed in the owner (idx_mask, pending). `land max_int` reduced the distance modulo 2^30. The mask is now `-1` (identity) where int has 31 bits, so the distance stays the signed difference modulo 2^31 (the loader already reads modulo 2^31), and `pending` rejects `n < 0 || n > nr_ents`. An honest distance (0..nr_ents) is unchanged; anything else is rejected on both widths. On 64-bit `n < 0` can't happen. The 31-bit branch can't be run here (no 32-bit compiler on any lab host this lane can reach); listed as untested scope in FACTS.md, not claimed. Rejected: a unit test for that branch, it can't execute on a 64-bit build.
2. Runner: fixed, new first commit `test: fail lwt_test when a test case fails` (run_test_tt_main; it keeps -verbose). It passes on main, so it goes before the fix. Three arms now: branch head exit=0 (5/5 OK); main lib with the new tests exit=1 (2 errors, 2 failures); fix reverted exit=1 (same). Every commit: dune runtest exit 0 (three-arms.txt).
3. Wrap and live runs on the final tree: wrap program run on main (FAIL at round 21474837, exit 1) and on the branch lib (OK, 4294977400 requests and responses in order, exit 0); rerun on the final lib in progress, live firewall build against 0c3755b running, both recorded before the shape round.

## NON-BLOCKING

1. Ownership and scope: kept as is.
2. Notification correction mentioned in commit 1: done (last sentence of the second paragraph).
3. Failure documented in ring.mli for both ack functions: done.
4. Test design kept.
5.-6. Commit 1 lead and pending comment reworded as proposed ("revisit slots until the unikernel runs out of memory", "read slots more than once").
7.-8. Commit 2 body reworded as proposed ("Both consumers accept a full ring and reject an invalid producer index before calling the callback. A push returns true once the producer reaches the peer's event index, and false before.").
9. Commit structure kept; all three messages: style-check 0 failures, 0 warnings.
