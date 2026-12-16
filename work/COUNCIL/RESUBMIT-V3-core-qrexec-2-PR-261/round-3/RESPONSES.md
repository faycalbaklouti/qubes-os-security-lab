# Round 3 (shape) answers, RESUBMIT-V3-core-qrexec-2-PR-261

Critic: GPT 6.3 Astra, verdict shrink on tree 89835ba99ba43d1bed0bd3f247ec376b715ba208 (round-3/TREE). Author: Claude Opus 5.5. Shortstat against `main` before: 4 files, +64 -7; after: 4 files, +60 -7.

## Blocking

1. `_test_trigger_larger_than_vchan_ring()` duplicated the existing v4 request packing and policy-argument check of `trigger_service()`. Fixed (removal): the helper is gone; the v4 test calls `trigger_service()`, and the v3 test keeps its own handshake (protocol 3) and packing. New tree e1083e869bb4e20f1a186cb90fed145bd09440e7, head 6cdce31 (fix commit 83d6f88 unchanged, tree 551b0ef9).

This was round 3, the last round the council allows. The new tree has had no shape review, so the item is held for the orchestrator: a shape round on e1083e86 needs GRANT-ROUND-4. The live run of 16 December then found a second reason to hold it (round 2's mixed-version point: a new daemon makes a target with the official agent lose qrexec), which needs the maintainers' design decision first; see PR-261/DECISION.md and FACTS.md. Prepared: the proof page, FACTS.md and the bundle. Not prepared: the body and the queue item.

## Non-blocking

- Keep all five production changes, the reuse of `client_exec()` and `TestAgentStreams.execute()`, and all five behavioural cases: kept.
- Limits (simultaneous long writes; the mixed-version result): stated in FACTS.md; the live run records the mixed-version case, and its result is the open problem that holds this item.
