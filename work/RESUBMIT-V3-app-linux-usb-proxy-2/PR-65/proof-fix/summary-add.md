

## Hold fix, PR-65 proof page (17 Dec ~19:5xZ, Claude Opus 5.5, anthropic/claude-opus-5-5)

The pre-judge held RESUBMIT-V3-app-linux-usb-proxy-2-PR-65 because the published proof page was out of date (hold text in PR-65/proof-fix/HOLD.md). All four points are fixed in proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-review-17dec/:

| Point | Fix |
|---|---|
| branch-patches/0001 had the old commit-1 message | all three patches regenerated with `git format-patch 9d4e53d..a7c7646`; `git am` on 9d4e53d gives trees 86a6ae6f, f23d6ed8, 642897d8; "only the caller" no longer appears |
| gap sentence had the wording N3-REVIEW rejected | now says the same as the events reply that passed N3-REVIEW-3 |
| commit table stated the hold without the cache condition | "For cached ports, the QubesDB watch defers attachment changes until the call ends" |
| models table said the N3 review was pending | the item's `models.review` and `council` now record N3-REVIEW, -2 and -3 and the proof-page council; the pipeline regenerates the table |

Two more lines changed after the plan critique: case G now gives the observed count instead of "every attach is reported twice", and the disclosure line credits Ben Grande's fbe494a.

Council (critic GPT 6.3 Astra): RESUBMIT-V3-app-linux-usb-proxy-2-PR-65-proof round 1 (plan, 3 blocking points, answered) and round 2 (prose, cut-only, clean). RESPONSES.md is in both rounds. `style-check --kind issue` on the final README: 0 failures, 0 warnings. Renders checked on desktop and phone, light and dark. No file in the folder is ignored by the tracker's .gitignore (only `!proofs/**/*.log` re-include rules matched).

Code, commits, trees and bundle are unchanged: head a7c7646, tree 642897d892276198766e2c2bbf492238a79b32f6, bundle sha256 ccd5382a...9be8. body.md, push.md and the three replies have PROOF_URL back in place of the old permalink. In body.md and reply-events.final.md that is the only change against the bytes N3-REVIEW-3 passed, checked with cmp. push.md also drops the "N3 review pending" clause. All four items now point `proof` at the local folder, so the publisher republishes it once and fills the same permalink into all five texts. Old and new files, diffs and the item update script are in PR-65/proof-fix/.

Models for this hold fix: README and item edits, patch regeneration and checks by Claude Opus 5.5 (this lane); review by GPT 6.3 Astra (openai/gpt-6.3-astra, council rounds above).
