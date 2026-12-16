

## Hold of 18:13Z on RESUBMIT-V3-core-admin-PR-1000-rules (answered 16 Dec 18:38 UTC)

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| #1000 | keep (body corrected only) | 2, unchanged (head 9c1a42fd, tree 4a031e18) | 2 files, +26 / 2 files, +26 | unchanged, CI per commit as base | tracker f85ca0e2, proofs/QubesOS__qubes-core-admin__1000-r3 (unchanged) | items/RESUBMIT-V3-core-admin-PR-1000-rules.json, updated in place, "priority": "maintainer" |

- Point 1: no live re-run, as decided; the text attributes the live test to the earlier form and gives the Firewall.__eq__ reason.
- Point 3: fixed in the fold sentence and the after-fold title.
- Points 2 and 4: run details and CI results moved into the bold Testing and verification fold; the visible grounds keep one clause of what was shown ("The bypass was shown for pings on Qubes OS 4.3.2."). Plain folds quote the run script's lines with verbatim log output (31 lines checked by script) and the CI summary and exit codes per commit.
- Point 5: accepted as is.
- Councils: plan RESUBMIT-V3-core-admin-PR-1000-rules-body-plan rounds 1-3 (round 3 blocking on two fold-evidence points, both fixed before writing; named in the item notes for the orchestrator); cut-only prose round RESUBMIT-V3-core-admin-PR-1000-rules-body round 1 clean (9 cuts, 0 open points).
- style-check pr-body: 0 failures, 2 warnings. W12: possessives on a qube and a person, allowed by the skill, kept so nothing changes after review. S6: the disclosure must be one sentence.

Models for this step: plan, fact sheet, checks and item update by Claude Opus 5.5 (this session); text by Claude Fable 5.1 (prose_writer.py, writer.log); plan rounds 1-3 and the cut-only round by GPT 6.3 Astra. No refusal fallback answered.
Files: PR-1000/rules-body/ (PLAN.md, FACTS.md, RESPONSES*.md, style-body.txt, writer logs, body-before-1813.md, ITEM-before-1813.json).
