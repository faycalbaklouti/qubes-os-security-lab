# POSTJUDGE-20261215-1422-1

skills loaded: qubes-description-quality (style-check tool), qubes-code-quality, qubes-maintainer-review, qubes-submission-council rules as given in the brief, 2026-12-15T14:34:27.821Z
Judge model: anthropic/claude-opus-5-5 at first, then ai-gateway-anthropic/claude-opus-5-5 (retry engine fallback, still Claude) for the rest, including the verdict.

| item | decision | reason | style-check |
|---|---|---|---|
| EXP-U36-01-FABLE-issue | hold | Two proof links in issue.md return 404. The step that filled the body at 14:22 UTC (the item's `proof_placeholders_replaced`; not finalize.sh, since pr.md is untouched) put the README permalink into TRACKER_PROOF_URL, so the links read `.../README.md/logs/live/arm-1-stock.sh.log` and `.../README.md/scripts/arm-1-stock.sh`. The files exist one level up. Fix (orchestrator publish step or lane EXP-U36-01-FABLE): restore issue.md from COUNCIL/EXP-U36-01-FABLE/round-7/inputs/issue.md, run `finalize.sh proof <README permalink>` (it fills issue.md and pr.md correctly), then re-judge. Every other check passed. | issue: 0 FAIL, 1 WARN (S6 long sentence on the `Models used:` line, a fixed list format the rules require) |

Saved output: style-check-issue.txt in this dir.

## Checks (EXP-U36-01-FABLE-issue)
- pass: kind new-issue, target QubesOS/qubes-issues, template "Bug report (Markdown template)", correct for [sec:low], with the six exact headings.
- pass: duplicates. submissions.md, the queue dirs and the snapshot (14:13Z) have nothing on this path; anonymous search found 0; qubes-issues#11372 (ours) is a different path and the body says so. The PR item EXP-U36-01-FABLE-pr sits in held/ and needs this issue's number.
- pass: grounds and priority sec:low agree (development release only, admin action on a running qube, new policy at next boot anyway).
- pass: council rounds 1-7, last clean (prose, Opus 5.5 author; Astra and Neon ready, Carbon timed out). The title matches round 7; the body differs only on line 46 (placeholder fill).
- FAIL: claims visible. 2 of 5 links are 404.
- Not done live: re-reading core-admin#870 and addon-whonix#31 (cited as design references). lanes4 didn't resolve over DNS; the writer lane's transcripts were all on aws2.

## Steps and models (from aws2 /srv/lanes/EXP-U36-01-FABLE transcripts)
- finding, live reproduction, patch: Claude Fable 5.2 (attempts 1-6, 1143 assistant messages), with 39 Opus 5.5 messages in attempt-1
- issue and PR text, commit message revision: Claude Opus 5.5 (main run, 594 messages)
- council critique: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Fable 5.2 / Opus 5.5 (rounds 1-3, 5)
- no Gemini span in the writer lane
- this judgement: Claude Opus 5.5 (anthropic, then ai-gateway-anthropic route)
