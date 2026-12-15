# RESUBMIT-ISSUES-qi-1: summary

Interim, 2026-12-15 14:55 UTC. Six of the eight bodies are council-clean and queued in JUDGE-QUEUE. #11321 is in council round 4. #11325 is still blocked after round 1. This file is replaced when those two are settled, and STATUS is written last.

| issue | written or skipped and why | council result |
|---|---|---|
| [#11318](https://github.com/QubesOS/qubes-issues/issues/11318) | written; title unchanged (`[sec:high]`, no kind change) | clean in rounds 5 and 6 (3 valid critiques each); queued, body sha256 `e73dc7aa6a07` |
| [#11319](https://github.com/QubesOS/qubes-issues/issues/11319) | written; title unchanged (`[sec:mid]`) | clean in round 3 (3 valid critiques) and round 4 (2 valid, Gemini 4 Carbon timed out); queued, `551d0e715fde` |
| [#11320](https://github.com/QubesOS/qubes-issues/issues/11320) | written; title unchanged (`[bug:mid]`); the cause follows HW42's correction in his comment | clean in round 4 (2 valid critiques, one critic timed out); queued, `896aca171fc0` |
| [#11321](https://github.com/QubesOS/qubes-issues/issues/11321) | written; title unchanged (`[sec:mid]`); steps, Actual behavior and fold rebuilt from a new run with three throwaway qubes on stock qubes-core-agent-linux 4.3.48 | round 3 blocking (3 points, answered and revised); round 4 running since 14:45 UTC on body `b4c65182387a` |
| [#11325](https://github.com/QubesOS/qubes-issues/issues/11325) | written; title unchanged (`[sec:high]`) | round 1 blocking (18 points), not yet revised: after reading the round-1 critiques and traces, writer turns were declined on 14 Dec (Claude Opus 5.5 at 19:43 and 21:36 UTC, Claude Fable 5.2 at 20:48 UTC) and once on 15 Dec (Claude Opus 5.5, cyber safeguards) |
| [#11330](https://github.com/QubesOS/qubes-issues/issues/11330) | written; title unchanged (`[bug:low]`) | clean in rounds 3 and 4 (3 valid critiques each); queued, `a4ca58eaae23` |
| [#11331](https://github.com/QubesOS/qubes-issues/issues/11331) | written; title unchanged (`[bug:low]`); covers only the part left after HW42 asked for a split (the other part is #11399) | clean in rounds 2 to 4 (3 valid critiques each); queued, `6701beae7a47` |
| [#11348](https://github.com/QubesOS/qubes-issues/issues/11348) | written; title unchanged (`[bug:low]`); cause tied to qubes-core-dom0 4.3.53 after a git check (fixed by core-admin#1005, merged) | clean in rounds 3 and 4 (3 valid critiques each); queued, `90af990856f6` |

Queue items: `JUDGE-QUEUE/items/RESUBMIT-ISSUES-qi-1-qubes-issues-<n>.json`, kind `body-edit`, each with the planned body's sha256 (checked against body.md on aws at 14:52 UTC). Every council round has its RESPONSES.md in `COUNCIL/RESUBMIT-ISSUES-qi-1-<n>/round-<r>/`, except #11325 round 1 and the running #11321 round 4.

## Proof folders for the judge

These folders are in `proof-for-publish/`. The bodies link them with the token `TRACKER_SHA`, which the judge replaces with the tracker commit that publishes the folder.

| folder | linked from |
|---|---|
| `QubesOS__qubes-issues__11320__stock-4.3.48` | #11320 (README.md, run.txt) |
| `QubesOS__qubes-issues__11321__stock-4.3.48` | #11321 (run.txt) |
| `QubesOS__qubes-issues__11330__stock-4.3.20` | #11330 (run.txt) |
| `QubesOS__qubes-issues__11331__stock-4.3.15` | #11331 (README.md, run.txt) |
| `QubesOS__qubes-issues__11348__stock-4.3.53` | #11348 (run.txt) |

#11318, #11319 and #11325 link only tracker files that are already public at d99ad3f.

## Model record

| step | model |
|---|---|
| first drafts of all 8 bodies (14 Dec 17:26-17:49 UTC) | Claude Opus 5.5, as refusal fallback after Claude Fable 5.2 was blocked at 17:14 UTC |
| revisions on 14 Dec 19:43-20:18 and 21:36-22:21 UTC (#11318 r3, #11319 r2 and r3, #11320 r2, #11330 r4 README points, #11331 r2 and r3, #11348 r2 to r4, #11321 decisions) | Claude Fable 5.2 (refusal-fallback turns) |
| revisions on 14 Dec 20:58-21:36 UTC (#11318 r4 to r6, #11330 r1 to r3, #11331 r1, #11348 r1) | Claude Opus 5.5 |
| revisions and queue items on 15 Dec from 11:33 UTC (#11320 rewrite from the stock run, #11319 r3 and r4, #11321 r2 and r3) | Claude Opus 5.5, including two memory-reflection forks of this session (11:31-11:46 UTC) that also ran on Claude Opus 5.5 |
| internal status check, 15 Dec 13:48 UTC | GPT 6.3 Astra (lane notes only, no issue text) |
| tests: steps re-run on stock systems | #11330 (qubes-gui-daemon 4.3.20), #11348 (qubes-core-dom0 4.3.53), #11331 (qubes-core-qrexec-dom0 4.3.15): Claude Opus 5.5, 14 Dec 21:07-21:33 UTC; #11321 and #11320 (qubes-core-agent-linux 4.3.48): Claude Fable 5.2, 14 Dec 22:00-22:21 UTC |
| proof READMEs | Claude Opus 5.5, with edits by Claude Fable 5.2 (each README's own model line) |
| reviews | council critics GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2; a round's critics never include the model that wrote that revision |

Finding and earlier verification models come from RESUBMIT-ATTRIB and are in each body's `Models used:` line.

## Follow-ups (not done here)

- QubesOS/qubes-core-qrexec#256: its body still has the grant-limit sentence and lab qube names in its folds (seen while rewriting #11331).
- The style checker warns on the `component:` prefix in seven titles (qubes-issues titles carry no component prefix since 14 Dec). The brief allows title changes only where the kind tag changed, so the titles are unchanged.
