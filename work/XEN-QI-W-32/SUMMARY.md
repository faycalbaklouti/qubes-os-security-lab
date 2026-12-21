# SUMMARY: XEN-QI-W-32

Queued `JUDGE-QUEUE/items/XEN-QI-32-edit.json` (sha256 c63b7c06c620784ae1b54550baffa4d59d80f97194f8ce7f70db90e3514d9c42): kind `issue-edit`, target QubesOS/qubes-issues#11369, `"priority": "security"`, proof https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/QubesOS__qubes-issues__11369-amd-zen5-lazy-fpu/README.md. The notes name the priority judge's row, XEN-QI-PRIO-20261221/PRIORITY.tsv item 32 (update, feat:low, existing issue with the Feature request template, issue-edit, #11369).

## What the new body says

The first paragraph gives the security grounds of the lazy-FPU part. Any unprivileged program in a qube can tell whether the qube that ran before it on the same CPU core used AVX registers, never their contents. This holds on AMD systems with R4.3 defaults, and it was confirmed on a bare-metal Ryzen 7 9700X. Item 1 now carries the AMD Zen 5 result in place of "No AMD hardware was available". The first solution bullet adds three things: the AMD cost result (no measurable cost), the current built-in command line at qubes-vmm-xen 60777e8, and the fix status (Xen 4.22, used by R4.4 development, always switches eagerly since 70a6abd2cd). Every tracker link now points at commit 583df300. Items 2 to 4, the re-check fold, the hybrid Intel bullet, the value section and the checklist are unchanged. The council removed the SMT and documented-leaks frame paragraph and one aside.

Title: unchanged, `Evaluate default Xen microarchitectural mitigations on modern x86_64 CPUs [feat:low]` (a retitle is held for its own round). Template: unchanged, Feature request. No @ben-grande mention (new issues only).

## Files (lab host, XEN-QI-W-32/)

| File | What it is |
|---|---|
| `planned/body.md` | the complete new body, sha256 1455b5420f5aebacf3261b2b9acb3aae855e4df2a34afacdbee2a7d8bbc89795 |
| `FACTS.md` | unchanged copy of XEN-QI-PRIO-20261221/FACTS-32.final.md, sha256 837aae2221e3b1b01c40bbca5c942291ac51553e2c08bd6b82eba7b6da14f230 |
| `PLAN.md`, `NOTES.md` | plan with options and choice; lane notes, hand edits, council and style-check record |
| `CURRENT-BODY.md` | live body from GITHUB-SNAPSHOT (taken 2026-12-21T08:44:38Z), sha256 72d1e5448ec847c8418b4c72f341a083096a523d9ca576e12902de4fc7fd35a3 |
| `body.writer.md`, `body.round1-input.md` | the writer's raw output and the round-1 input |
| `XEN-QI-32-edit.json` | copy of the queue item |

Council record: COUNCIL/XEN-QI-32-edit/round-1/ (SUMMARY.md, cut-body.md, RESPONSES.md), identical on aws2 under /srv/lanes/council/XEN-QI-32-edit/round-1.

## Models per step

| Step | Model |
|---|---|
| Facts, priority and tag | XEN-QI-PRIO-20261221 priority judge (the fact sheet doesn't record its model) |
| Measurements and proofs | earlier lanes; the proof pages list their models (not re-checked here) |
| Plan, hand edits before round 1, deletions after it, RESPONSES.md, notes, queue item | anthropic/claude-opus-5-5 (this lane; every assistant message in the transcript is this model) |
| Text draft | claude-opus-5-5 via prose_writer.py, clean context (MODEL.txt) |
| Council round 1, cut and reader | openai/gpt-6.3-astra |

No refusal-fallback model answered any part. The disclosure sentence names Claude Opus 5.5 as the writer and GPT 6.3 Astra as the reviewer, which matches this table.

## Checks

- Council round 1: 7 cuts applied, RESULT clean (0 open reader points). Every cut and every sentence the reader would skip is answered in RESPONSES.md: 3 deleted, 3 kept with reasons. No cut removed a required fact.
- Style check (`--kind issue --repo QubesOS/qubes-issues --title "<title>"`): 0 failures, 0 warnings, so there is no WARN to answer. The INFO prompts were re-read (NOTES.md).
- Duplicate check: not a duplicate. No other edit of #11369 is open or claimed. The earlier #11369 items are done, and EXP-U57-comment-7690500383-edit (a comment, not the body) is held and was left alone. docs/submissions.md lists #11369 as our issue.
- Proof-for-publish: none. The proof pages already exist at tracker commit 583df300.

## Deviations from the brief, with the reason

1. Headings: the body keeps the issue's four Feature request headings, not the six bug headings of the generic step. FACTS.md, PRIORITY.tsv row 32 and the brief ("the existing issue keeps its template") all say Feature request, and style_check.py accepts those headings.
2. I read the issue's current body from the snapshot, because a complete-body edit can't leave items 2 to 4 "as they are" (FACTS.md item 5) without their text. From the same snapshot file I also checked the comments' dates, authors and quote lines, and the AMD line of comment 7690500383. That confirmed "The Intel measurements are in this comment" and that no comment quotes the body. I opened no other issue, proof page, log, advisory, source file or lane folder, and did no web search.
3. The council ran with `--context FACTS.md` added to the brief's command, so the cutter had the fact sheet.
4. FACTS.md item 4 says the live body had a floating `blob/main` link. It didn't: its re-check link was pinned at f9fef3fa, and it now points at 583df300.

## Left out, and why

- FACTS.md item 6: the one sentence in our 16 Dec 19:46 comment (issuecomment-7783532668) that still says the AMD cost is "unmeasured". The brief asks for one issue-edit, and the lane header's post kinds list no comment edit. The body carries the current state, so item 6 says to leave the comment, and no new comment was added. If wanted, a `comment-edit` item needs that comment's text and its own council round.
- No new AMD trace fold: FACTS.md has no verbatim AMD lines, and this lane may not open the proof. The AMD proof links carry the logs.

## For the judges

Re-read the live body before posting, and hold if it changed after 2026-12-17T20:13:03Z. Check that the four tracker links at 583df300 resolve.
