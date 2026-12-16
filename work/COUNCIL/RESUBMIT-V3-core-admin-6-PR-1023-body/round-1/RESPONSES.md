# RESPONSES, RESUBMIT-V3-core-admin-6-PR-1023-body round 1 (prose, cut-only)

Author: body by Claude Opus 5.5 through prose_writer.py (clean context); the lane filled one empty table cell before the round (stock again, longest qvm-ls 20.3 s, from the proof page). Cutter and reader: GPT 6.3 Astra.

Cuts: all cuts in body.md taken; body.md is cut-body.md byte for byte. style-check: 0 failures, 0 warnings.

Title: the cut "Cap the feature count in qubes.FeaturesRequest [bug:low]" is not taken. Restored "Limit the number of features in qubes.FeaturesRequest [bug:low]" because the PR title is the fix commit's subject plus the tag (D2.1, qubes-code-quality C5.1), and the commit subject is reviewed and unchanged.

Reader points (no open points):
5a. Repeated requests with different names growing qubes.xml: the change bounds one request, not the total over many requests; a qube can still add up to 1024 new supported-rpc.* names per call. The body claims only the per-request bound and names the remaining limit (repeated requests). Recorded as a tracker note in SUMMARY.md, not folded into this PR. No change.
5b. Cost of listing keys: the body doesn't claim the listing is bounded; the proof page says so under limits. No change.
5c. Tests at 1024 and 1025: test_005 covers 1024, test_004 covers 1025; the fold names both tests. No change.
7. The fold and the lab table hold the before/after waits.