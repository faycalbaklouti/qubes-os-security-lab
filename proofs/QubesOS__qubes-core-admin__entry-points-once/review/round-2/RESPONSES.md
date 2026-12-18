# RESPONSES to council round 2 (shape, tree af23c83d4b5c61fe638c9f0e7eff7ca4a85f438c), PERF-QUBESD-START-MORE-entrypoints

Critic: openai/gpt-6.3-astra. VERDICT: ship, BLOCKING: none. git diff --shortstat origin/main before and after this
round: 7 files changed, 64 insertions(+), 44 deletions(-) (no change in this round).

## Non-blocking
- Smallest fix, state ownership, repeated computations, other consumers, existing helpers, tests and deletions:
  agree; nothing to change.
- Regression evidence (the main arm kept the new setUp, so its failure couldn't show the read count): accepted, fixed
  in the evidence, not in the code. The three arms were run again with clean bases (three-arms-ep2.sh): main plus
  only the test commit, the head, and the head with the fix commit reverted; each failing arm's assertion is in
  logs/three-arms-ep2.log.
- Public behaviour (a plugin installed or removed after its group was read is not seen until qubesd restarts): kept
  explicit; the commit message and the PR text state it.
