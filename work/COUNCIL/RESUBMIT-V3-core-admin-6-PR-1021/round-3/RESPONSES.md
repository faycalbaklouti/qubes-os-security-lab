# RESPONSES, RESUBMIT-V3-core-admin-6-PR-1021 round 3 (shape)

Authors: fix commit Claude Fable 5.2; the round-2 removals in the tests commit Claude Opus 5.5. Critic: GPT 6.3 Astra, verdict ship. No BLOCKING points.

NON-BLOCKING:
1. Smallest fix. Agreed, unchanged.
2. State ownership, the third mode check. Agreed, unchanged.
3. Helpers reused, including DeviceAssignment.new(). Agreed.
4. No deletions; the test-copy warning is three devices in one TestQubesDB fixture. Agreed; this is also the answer to the style-check WARN (shape-check-3.txt).
5. Scope: a required read-only device starts read-only even with read-only=no. Agreed; it is the one visible limit in FACTS.md.

Tree shipped: 71e4a59a746899c8aa9740a7d56a69c464a104b6 (head 731d27ca, fix 471d013e). git diff --shortstat against d6f47cb4: 2 files changed, 47 insertions(+), unchanged by this round.
