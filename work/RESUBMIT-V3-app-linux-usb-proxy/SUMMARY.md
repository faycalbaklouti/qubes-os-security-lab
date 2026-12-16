# SUMMARY: RESUBMIT-V3-app-linux-usb-proxy

One PR in scope: QubesOS/qubes-app-linux-usb-proxy#65. Decision: **withdraw**. marmarek reverted the cache change that caused the bug (9d4e53d, 15 Dec), so the PR conflicts and changes code that main no longer has. One judge item closes #65 unmerged and our issue qubes-issues#11379 as completed, each with a short comment. No code, branch push, bundle or PR body.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#65](https://github.com/QubesOS/qubes-app-linux-usb-proxy/pull/65) `[bug:mid]` | neither: withdraw (close unmerged), close #11379 as completed | none (a6c13960 left as is, nothing pushed) | before: 2 files changed, 40 insertions(+), 2 deletions(-) against 4591e95; after: nothing ships | none run here: no code ships. Earlier lane w2 ran the PR test on main after the revert: it fails at "0 != 1" because it fills a cache main no longer reads (EVIDENCE-65.md B2). This lane compared the AST of the listing functions: identical on v4.3.6, v4.3.8 and main 9d4e53d | 12 Dec run (unchanged): [README](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/380457208fb02256dd8d89a4223831e7483ef0f9/proofs/QubesOS__qubes-app-linux-usb-proxy__65/README.md); no new proof folder | `JUDGE-QUEUE/items/RESUBMIT-V3-app-linux-usb-proxy-PR-65.json` (kind close-with-comment, as CLOSE-11414) |

## Shape round
None, recorded reason: no tree ships (tree_hash none). Plan council clean in round 2.

## Council
- RESUBMIT-V3-app-linux-usb-proxy-PR-65: plan round 1 blocking (1 point: the release claim needed public evidence; narrowed to `release4.3` with its branch-history link), round 2 clean. Critic GPT 6.3 Astra both rounds.
- RESUBMIT-V3-app-linux-usb-proxy-PR-65-comment-65: reply round 1 clean, 1 cut applied and taken.
- RESUBMIT-V3-app-linux-usb-proxy-PR-65-comment-11379: reply round 1 clean, no cuts.
- Every round has RESPONSES.md. The final texts are the round artifacts byte for byte.

## style-check
- comment-65.md (`--kind comment --repo QubesOS/qubes-app-linux-usb-proxy`): 0 failures, 0 warnings.
- comment-11379.md (`--kind comment --repo QubesOS/qubes-issues`): 0 failures, 0 warnings.
- An earlier S6 WARN on the disclosure semicolon was fixed before the rounds.

## Models, per step (from this lane's transcript and the council records)
- Survey, evidence re-check, decision, PLAN/FACTS, responses, queue item: Claude Opus 5.5 (all assistant messages in out.jsonl: claude-opus-5-5).
- Comment texts: Claude Fable 5.1 (prose_writer.py MODEL.txt reported claude-fable-5-1 for both).
- Critiques: GPT 6.3 Astra (plan rounds 1-2, both reply rounds). No refusal fallback answered.
- Earlier steps (RESUBMIT-ATTRIB): finding unknown; patch a6c13960 by Gemini 4 Carbon (withdrawn, so no Claude rewrite needed); original review Claude Opus 5.5; original text Claude Opus 5.5 and Gemini 4 Neon.

## For the orchestrator
- This supersedes the earlier lane RESUBMIT-CODE-app-linux-usb-proxy-w2, which decided the same thing and queued nothing.
- PR #66 in this repository was not in my brief, so I didn't touch it.
