# TRACKER-SCAN-B3-20261217

skills loaded: qubes-description-quality (SKILL.md sections 0 to D1, the style-check tool) 2026-12-17 14:40 UTC. No upstream code or text was written, so qubes-code-quality and qubes-submission-council didn't apply. Nothing was queued.

## Result

- The whole tree at origin/main `4da284f` has 67 real findings under the new scanner. 66 are the lab host's bare internal EC2 host name in 64 `work/` files. The other is one line naming two people we notified by private mail. The scrubber fix for the host name is in `files/ops_sync.patch`. See SCAN-B3.md for counts, examples and the people-file review.
- Our own addresses: 0 hits (the 7 readable on aws2, checked as `own-address`). Tokens, keys, instance and account IDs, cost figures: 0. `ops/` and `skills/`: 0 findings.
- All 10,023 hits of the old scanner are classified by kind. Except for the private-mail line, all of them are public by kind.
- People files: every observation about another person comes from a public source. Two entries about the user are flagged for a decision.

## Files in this lane dir

- `SCAN-B3.md`: the B3 report.
- `NOTE-ops.md`: what to install where, and the checks.
- `files/public_scan.py`, `files/test_public_scan.py`, `files/ops_sync.patch` (and `files/ops_sync.py`, the patched published copy, for reference).

## Style check

`style-check --kind issue` on SCAN-B3.md: the remaining FAILs are the QubesOS-issue rules (disclosure trailer, `[kind:priority]` title tag, no tool names or "orchestrator" in the text). SCAN-B3.md is an internal tracker report about our own tools, so those don't apply and its subject needs the tool names. The text-level warnings left are the lead naming a commit and one sentence with three paths (the people-file locations). Both stay because the reader needs those locations.

## Models

| Step | Model |
|---|---|
| Scan runs, classification, people-file review | Claude Opus 5.5 (`anthropic/claude-opus-5-5`) |
| Scanner and test code, ops_sync patch | Claude Opus 5.5 |
| SCAN-B3.md, NOTE-ops.md, this summary | Claude Opus 5.5 |

All 74 assistant messages of this lane's transcript are Claude Opus 5.5, with no refusal fallback. No other model has reviewed the code. Under the 17 Dec rule, the scanner and the ops_sync patch need a review by a model of another family before they are installed.

STATUS: done
