# PREJUDGE-20261216-1949-1: SUMMARY

Judge: Claude Opus 5.5 (claude-opus-5-5, every assistant message of this session). Checked at 2026-12-16T19:55:08Z. skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication (rules from the brief and AGENTS.md) 2026-12-16T19:55:08Z.

| Item | Decision | Reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-app-linux-usb-proxy-PR-65-cont | hold | body.md still holds the literal `PROOF_URL`, and the item's `proof` is the stale permalink e4ee7b3e (pre-rebuild page: head 59d32b4, patch 0001 credited to Ben Grande). proof_step.py skips items whose proof is already an http link, so the PR body would go out with "PROOF_URL" in it. Fix: the code lane (or the orchestrator) sets `proof` back to its local folder `proof-for-publish/QubesOS__qubes-app-linux-usb-proxy__65-cache-review` (already correct), lets proof_step publish it and fill in the link, then re-queues for a judge. Everything else passes. | pr-body 0 FAIL / 1 WARN (lead names `qvm-usb detach`; that's the symptom's command, fine); commit-msg 0/0 on all four; shape 0/0 (tree 30078581); proof README (lane copy) --kind issue 0/0 |

## Checks (verdict file has them in full)
- 1 maintainers' latest word: pass. 2 timing: pass (head a6c13960, main 9d4e53d, last other activity 17:24:48Z).
- 3 council: pass (shape r2 ship on 30078581, plan r3 clean, prose r3 clean; body and title are the cut files byte for byte).
- 4 authorship: pass (all aws2 transcripts claude-opus-5-5; text draft Fable 5.1; no Gemini).
- 5 code: pass (tree, diff = final.diff, tests in their own commit, author faycalbaklouti, no trailers; revert patch-id = fbe494a).
- 6 text: **fail** (PROOF_URL placeholder and stale proof permalink).
- 7 duplicates: pass. 8 reply: n/a.

## WARN answers
- pr-body "lead: the first sentence names code": the first word is `qvm-usb detach`, the command whose failure is the symptom. That's the clearest lead for this maintainer, so it's acceptable.

## Models used (this lane)
- Judging, all checks, verdict and this summary: Claude Opus 5.5.

## style-check output (verbatim)
```
== pr-body
INFO title: 44 characters before the tag
WARN lead: the first sentence names code: '`qvm-usb detach` failed because the cached attachment list named the f'
INFO words: 127 visible words; QubesOS/qubes-app-linux-usb-proxy non-empty merged PRs: median 20, p75 34, p90 75; reference 70 typical, 110 long (information, never a gate)
result: 0 failures, 1 warnings
rc=0
== commit-msg cache-restore~3
INFO subject: 38 characters; QubesOS/qubes-app-linux-usb-proxy subjects: median 37, p90 60
result: 0 failures, 0 warnings
rc=0
== commit-msg cache-restore~2
INFO subject: 52 characters; QubesOS/qubes-app-linux-usb-proxy subjects: median 37, p90 60
result: 0 failures, 0 warnings
rc=0
== commit-msg cache-restore~1
INFO subject: 56 characters; QubesOS/qubes-app-linux-usb-proxy subjects: median 37, p90 60
INFO S2 heavy_subject: [low] line 5: "A failed attach, for example to a qube without qubes-usb-proxy" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 8: "be detached" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 0 warnings
rc=0
== commit-msg cache-restore
INFO subject: 54 characters; QubesOS/qubes-app-linux-usb-proxy subjects: median 37, p90 60
result: 0 failures, 0 warnings
rc=0
== shape
INFO tree: 30078581ca317da59eab9275ae63d926fcf9a918 (record this hash with the shape review; push only this tree)
INFO size: 30 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 41 test code lines for 12 non-test lines
INFO review-gap: 2.5 h after the last review by another person (no fixed wait, C6.2)
result: 0 failures, 0 warnings
rc=0
```
