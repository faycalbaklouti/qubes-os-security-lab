# RESPONSES, RESUBMIT-V3-core-admin-6-PR-1021-body round 1 (prose, cut-only)

Author: body by Claude Opus 5.5 through prose_writer.py (clean context); before the round the lane changed the first sentence (no command in it), replaced "nested KVM lab" (style-check FAIL), and shortened the testing fold to five sentences plus the proof link. Cutter and reader: GPT 6.3 Astra. Title: no cut.

Cuts: all 8 taken; no fact restored. Whitespace only after the cut (a trailing space and a leading space removed, final newline). The quoted lines in the trace fold were checked against the published logs (block-stock-before.log lines 54-59, block-patched.log lines 53-61).
style-check on the final body: 0 failures, 2 warnings. lead (first sentence names code): the name is qvm-block assign --required, the command the user types, which W1 allows. T1 framing_opener "At startup,": kept, it is the cutter's wording and says when the problem happens.

Reader points (no open points):
5. Writable devices and the stored assignment: the fold says normal-use cases behaved the same, and test_617 checks the writable device and the unchanged options; the omitted and explicit read-only=no cases are both in the fold. Backport: release4.3 has the same bug (FACTS.md); the maintainer cherry-picks, so no release4.3 PR.
7. The trace fold shows the write before and the failure after.
