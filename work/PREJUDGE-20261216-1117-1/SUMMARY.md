# PREJUDGE-20261216-1117-1: summary (16 Dec 2026)

skills loaded: qubes-code-quality (repo guide qubes-mgmt-salt-dom0-virtual-machines.md), qubes-description-quality (style-check), clear-human-communication, qubes-submission-council (records read) 2026-12-16T11:19Z

Judge model: Claude Opus 5.5 (anthropic/claude-opus-5-5), no refusal fallback, no subagents. Nothing posted, pushed or edited.

| item | decision | reason | style-check |
|---|---|---|---|
| RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101 | post | The two-line quoting fix (tree 56868d63) and its body and title match the clean shape round 2 and prose round 4, changed only by the publisher's proof permalink. The dependency issue edit of qubes-issues#11389 is live ("#101 quotes the hash"). | commit-msg 0 FAIL 0 WARN; shape 0 FAIL 0 WARN; pr-body 0 FAIL 0 WARN |

Verdict: `JUDGE-QUEUE/verdicts/RESUBMIT-V3-mgmt-salt-dom0-virtual-machines-PR-101.json` (body sha256 c68b6f4c..., PR head seen 400dd3cb, no comments or reviews by anyone else).

Notes:
- body.md differs from round-4/cut-body-r4.md only in the proof permalink commit (135db2a4 -> 076596a1), the replacement models_step.py made; the item's body_sha256_at_queue (90a7edcc...) is the pre-replacement cut text.
- The final API read of the PR was at ~11:21Z (0 comments, 0 reviews, 0 inline comments). At verdict time the anonymous API quota was used up, so `git ls-remote` confirmed that the head (400dd3cb) and base (e0836d54) had not moved.
- lanes4 doesn't resolve from aws2; it wasn't needed, because this lane ran on aws2 and its three transcripts are complete.
- No WARN needed an answer.

## style-check outputs

commit-msg (head commit message):
```
INFO subject: 38 characters; QubesOS/qubes-mgmt-salt-dom0-virtual-machines subjects: median 42, p90 65
INFO S2 heavy_subject: [low] line 3: "The sys-gui-vnc and sys-gui-gpu pillars" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 5: "is locked" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 0 warnings
```

shape (--git bundle checkout, --base e0836d54, --last-review 2026-12-16T05:44:00Z):
```
INFO tree: 56868d63bfa399f3ec548cd4703a78cbbd638eb1 (record this hash with the shape review; push only this tree)
INFO size: 0 changed non-test code lines (above 30 needs a written reason, C3.1)
INFO test-ratio: 0 test code lines for 0 non-test lines
INFO review-gap: 5.7 h after the last review by another person (no fixed wait, C6.2)
result: 0 failures, 0 warnings
```

pr-body (--repo QubesOS/qubes-mgmt-salt-dom0-virtual-machines --title "Quote password hash in sys-gui pillars [bug:low]"):
```
INFO title: 38 characters before the tag
INFO words: 111 visible words; QubesOS/qubes-mgmt-salt-dom0-virtual-machines non-empty merged PRs: median 12, p75 28, p90 47; reference 60 typical, 100 long (information, never a gate)
INFO S2 heavy_subject: [low] line 1: "The sys-gui-vnc and sys-gui-gpu pillars" -> start with a short subject; move the detail after the verb or into its own sentence
INFO S3 agentless_passive: [low] line 1: "is locked" -> name the actor as subject: `qubesd removes the rule`
result: 0 failures, 0 warnings
```

## Model record

| step | model |
|---|---|
| judging (all checks, verdict, this summary) | Claude Opus 5.5 |
