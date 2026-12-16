# RESPONSES, shape round 1 on tree 38f107f496626a5c92541174a4bcc3f8f54e8b49 (QubesOS/qubes-core-admin#1041)

Author of the responses: Claude Opus 5.5 (lane RESUBMIT-V3-core-admin-2). Critic: GPT 6.3 Astra, the only valid critique. Verdict: shrink, meaning no core-admin change.

## BLOCKING

1. A later pre-set handler can reject the change after `active_template` was written, and nothing rolls it back. Remove both production hunks, and defer the retagging in the extensions instead.
   Outcome: accepted as the right shape, but not applied in this rework. This is ben-grande's inline point (4933002020). On 15 Dec we answered in public that the extensions should defer their own tag update, and asked whether to close the PR. ArrayBolt3 (Whonix) found that acceptable, and the user left closing to the maintainers. "Remove both production hunks" leaves an empty PR, so the remaining action is closing #1041, and we have asked the maintainer about that. The extension change is in other repositories and is non-security work, so it is the orchestrator's and the user's call (REV-1041-BEN/SUMMARY.md). In the meantime nothing is pushed to the branch. The rework item is body-only (`pr-keep`), so this tree isn't re-sent or re-signed.
2. The test additions require the proposed core behaviour, and line 91 can't detect a later veto.
   Outcome: accepted together with point 1, with the same reason not to push: the tests go away with the production hunks if the PR is closed or rewritten.

## NON-BLOCKING

1. Equality and power state are checked twice (pre-set and set handlers). Outcome: noted. It disappears with point 1, so no separate action.
2. The netvm precedent records a feature for paused qubes and doesn't establish rollback for template writes. Outcome: accepted as a fact. The new body doesn't claim that the change follows the netvm handler in a way that implies rollback. FACTS.md mentions the pattern only as the place the code was modelled on.
3. On the first running change, the event `property-set:active_template` reports old A and new A instead of old B and new A. Outcome: accepted as a fact. It is visible in the patched run's A2 event lines on the proof page. The new body doesn't mention event semantics.

`git diff --shortstat fb2b66d8` before and after this round: 3 files changed, 39 insertions(+), 6 deletions(-) (no change, nothing pushed).
