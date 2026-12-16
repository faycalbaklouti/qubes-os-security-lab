# SUMMARY: RESUBMIT-V3-Whonix-anon-gw-anonymizer-config

Lane run by Claude Opus 5.5 (the writer gate ran it on Opus because Fable 5.2 access is constrained; every assistant message in out.jsonl is `claude-opus-5-5`, with no refusal fallback), 16 Dec 2026.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Whonix/anon-gw-anonymizer-config#11](https://github.com/Whonix/anon-gw-anonymizer-config/pull/11) | withdraw: neither kept nor rewritten (reason below) | 1 (`149e7a22`, unchanged; nothing pushed) | before 1 file, +3/-1; after: same, no revision | the repository has none; the scratch matcher check is in PR-11/DECISION.md | existing L5b proof, `proofs/Whonix__anon-gw-anonymizer-config__11` (tracker `9f23f403`), reused and not redone | none queued: recorded reason |

## Reason (details in PR-11/DECISION.md)

The PR adds `apparmor-profiles: ['*']` to Whonix's default onion-grater profile and calls it hardening. onion-grater reads that key only for loopback clients (`FilteredControlPortProxyHandler.handle()`). The default configuration listens on the gateway interface, and the tested Qubes-Whonix install did too. So workstation answers are identical with and without the change (L5b runs), and for loopback clients the wildcard broadens the match instead of tightening it. The change was found by code analysis, has no user report and no effect for Whonix-Workstation (C0.2, C0.4). A retitled or renamed version would still change behaviour beyond any shown bug (C3.3). Both council rounds agree: the plan round chose C (withdraw), and the shape round on tree `01aa742e` found nothing to remove inside the diff and said to drop the hardening claim, which leaves the PR without a reason.

## For the orchestrator

- Recommended: close #11 with a short withdrawal comment, close issue #10 as not planned with one cross-reference, and drop the queued `RESUBMIT-V3-ISSUES-other-5-anon-gw-anonymizer-config-10` issue-edit, which would rewrite an issue that is being closed. I queued no comment, because a closing comment is neither a security fix nor a reply we owe a maintainer. PR-11/withdraw-facts.md is the fact sheet for `prose_writer.py --kind reply` and one `council.py --kind reply` round if you decide to close.
- The narrowed finding is a tracker-only note in TRACKER-NOTES.md.
- The L5b body (13 Dec) says Whonix/onion-grater#16 copies `exe-paths` into `apparmor-profiles`. The queued #16 revision no longer does, so #11's current body is out of date while it stays open.

## Council record

- /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-Whonix-anon-gw-anonymizer-config-PR-11/round-1 (plan, GPT 6.3 Astra: 3 blocking points, all on wording, the same choice C; every point answered in RESPONSES.md, files corrected)
- .../round-2 (shape on tree `01aa742eaabedeac56815d7df5f40de483f26fb6`, GPT 6.3 Astra: clean, `ship` within the diff; answered in RESPONSES.md)
- No round 3: no code or text goes out from this lane. The round-1 corrections are to internal notes only.
- `style-check --kind shape` on the PR head: 0 FAIL, 0 WARN, so there are no WARNs to answer. No public text was written, so there was nothing else to style-check.

## Models for each step

| step | model | source |
|---|---|---|
| finding | unknown | RESUBMIT-ATTRIB attribution.json (empty for #11) |
| code (the original commit `149e7a22`) | Gemini 4 Carbon | attribution.json, lane-26 session `ses_da24c7d50ffeqTa5O5fN1XwnUJ` |
| verification (L5b live runs, 13 Dec) | Gemini 4 Carbon | attribution.json, L5b `ses_d964e0cccffe22LQtX5nwkRF3G` |
| earlier text | Gemini 4 Neon (original body), Gemini 4 Carbon (L5b body edit) | attribution.json |
| earlier review | none recorded | attribution.json |
| this lane: decision, matcher check, notes, responses | Claude Opus 5.5 | this transcript |
| this lane: review | GPT 6.3 Astra (plan round 1, shape round 2) | council records |
| kind judgement | unknown (`[bug:low]` kept as filed) | none |

STATUS is in STATUS.


## Resume, 16 Dec: withdrawal queued

The orchestrator accepted the withdrawal. I queued `JUDGE-QUEUE/items/RESUBMIT-V3-Whonix-anon-gw-anonymizer-config-PR-11.json`, kind `close-with-comment`, for #11 and #10.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [Whonix/anon-gw-anonymizer-config#11](https://github.com/Whonix/anon-gw-anonymizer-config/pull/11) | withdraw: close #11 unmerged, close #10 as not planned | 1 (`149e7a22`, unchanged, nothing pushed) | +3/-1, unchanged | none in repo; the scratch matcher check is in DECISION.md | tracker `9f23f403` `proofs/Whonix__anon-gw-anonymizer-config__11` (reused) | RESUBMIT-V3-Whonix-anon-gw-anonymizer-config-PR-11 (close-with-comment) |

- Comments: PR-11/comment-11.md (on #11, why it is withdrawn, with source and proof links) and PR-11/comment-10.md (on #10, one sentence pointing to #11). Both were written by prose_writer.py --kind reply from PR-11/facts-11.md and facts-10.md. The writer ran on Claude Opus 5.5.
- Council: one reply round each, COUNCIL/RESUBMIT-V3-Whonix-anon-gw-anonymizer-config-PR-11-close/round-1 and .../issue-10-close/round-1. GPT 6.3 Astra critiqued both, and both came back clean. The final files are the cut texts byte for byte, and RESPONSES.md is in each round.
- style-check --kind comment: 0 FAIL and 0 WARN on both, so there are no WARNs to answer. The first draft failed the disclosure form (a comment needs the parenthesised form) and had two WARNs (S11 and W11 on #11, S6 on #10). I fixed those before the council round.
- I didn't touch the held issue edit RESUBMIT-V3-ISSUES-other-5-anon-gw-anonymizer-config-10.
- Models for this resume: decision check, fact sheets, responses and disclosure by Claude Opus 5.5 (this transcript); comment text by Claude Opus 5.5 (prose_writer); review by GPT 6.3 Astra (both reply rounds).
