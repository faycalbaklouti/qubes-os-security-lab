# CLOSE-XEN-REGULAR-20261221: summary

I queued four close-with-comment items, for QubesOS/qubes-issues#11432, #11434, #11436 and #11439. Each is a two-sentence comment, and each issue closes as `not_planned`. I skipped #11403 because its facts don't hold: the bug is in Qubes OS's own QEMU patch 0005 (qubes-vmm-xen-stubdom-linux), not in upstream Xen or QEMU (NOTES.md). Nothing was posted, closed, mailed or pushed.

## Items

| Item | Target | Link in the comment | sha256 of the comment |
|---|---|---|---|
| CLOSE-XEN-11432 | QubesOS/qubes-issues#11432 | upstream fix 5642a6055c (Xen 4.21+) | 526dee0156d2a1a21a430d600fbb8db786c581059fa2b5ddb0df899db13c1c46 |
| CLOSE-XEN-11434 | QubesOS/qubes-issues#11434 | our RFC 0/2, xen-devel 2026-12/msg00904 | 7ffd4e036a9fee6ef81c1b07745170ed69bba56a02e0c0128b2f0af0fe89ac5e |
| CLOSE-XEN-11436 | QubesOS/qubes-issues#11436 | tracker proof page at 583df300 | aae1592aaddd2517575dd516216132a6f7417459e0f483ff6f4b81903cce081a |
| CLOSE-XEN-11439 | QubesOS/qubes-issues#11439 | tracker proof page at 583df300 | 8ad2cf591a2e4bed1d325e799edbd2a82694792e97d0fc002cf0db717fdc02dd |

Threads were read twice through the anonymous API: at ~12:45 UTC, and again right before queueing (~13:35 UTC). Both times all four were open with 0 comments, and the only timeline events were our own labels and issue type from filing. The items tell the judge to re-read each thread and hold if anyone has acted since.

## For the orchestrator

- #11403 isn't closed (see NOTES.md). Closing it needs a different text and your decision, because it is the only record of a bug in Qubes-maintained code, and andrewdavidwong already triaged it (13 Dec).
- #11436 and #11439 say nothing about a xen-devel report. PLAN.tsv rows 49 and 47 still route them "stubdom: pending user", although the held notes of 11:23Z cite the user's "Stubdom: Yes, xen-devel". If PLAN.tsv is updated, adding "It will be reported to xen-devel" is a text change that needs one more review round.

## Council and checks

- Round 1, plan: GPT 6.3 Astra, clean, 7 non-blocking points answered.
- Round 2, prose: blocking. Gemini 4 Neon's reader for 11434 couldn't say what the RFC patches do, so I fixed the 11434 lead.
- Round 3, prose: clean, 0 reader points; one cut rejected for 11439 (reason in round-3/RESPONSES.md).
- Posted texts are byte for byte the round-3 cut texts (11432, 11434, 11436) or the round-3 input (11439).
- style-check `--kind comment --repo QubesOS/qubes-issues`: 0 failures, 0 warnings on all four (style-check.txt). No WARN to answer.

## Model record

| Step | Model |
|---|---|
| Fact check (issue bodies, timelines, PLAN.tsv, xen.git tags, QEMU upstream comparison, RFC archive), PLAN.md, comment texts and every revision, RESPONSES.md, queue items, NOTES.md, SUMMARY.md, STATUS | Claude Opus 5.5 (`anthropic/claude-opus-5-5`, reasoning max); all 183 assistant messages in this lane's transcript (out.jsonl) ran on it, with no refusal fallback and no subagents |
| Plan critique, round 1 | GPT 6.3 Astra (`openai/gpt-6.3-astra`, actual gpt-6.3-astra) |
| Cut pass and reader test, round 2 | GPT 6.3 Astra for 11432, 11436, 11439; Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) for 11434, after the GPT cut answer came back empty |
| Cut pass and reader test, round 3 | GPT 6.3 Astra for all four |

Each comment's disclosure line reads `Written with AI assistance (comment written by Claude Opus 5.5, reviewed by GPT 6.3 Astra).` That matches the last round for all four. For 11434, Gemini 4 Neon also reviewed in round 2; that is in the item's `models` field, and the disclosure names the reviewer of the final text.

## Files (R/CLOSE-XEN-REGULAR-20261221/ on aws)

PLAN.md, NOTES.md, comment-11432.md, comment-11434.md, comment-11436.md, comment-11439.md, style-check.txt, build_items.py, SUMMARY.md, STATUS. Queue items: R/JUDGE-QUEUE/items/CLOSE-XEN-{11432,11434,11436,11439}.json. Council: R/COUNCIL/CLOSE-XEN-REGULAR-20261221/round-{1,2,3}.
