# RESUBMIT-V3-ISSUES-other-2: summary (council round 4, 16 Dec)

The orchestrator granted a fourth council round for #238 and dispvm-fetch#1 (GRANT-ROUND-4, 05:13Z). Both round-4 runs (`--kind issue`, on title and body) came back clean, and both items are back in the queue with `lane_hold` removed. I didn't touch the other three items, which are with the pre-judges.

| Issue | Result | Council | Queue item |
|---|---|---|---|
| mirage/qubes-mirage-firewall#238 | written; ready. New title: "A DNS-only rule with proto= lets a qube send to any address and port [sec:mid]" | r1 prose blocking, r2 prose clean, r3 plan blocking (answered), **r4 issue on title and body clean** | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238.json` |
| mirage/qubes-mirage-firewall#239 | written; ready (unchanged in this pass) | r3 prose on title and body clean | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239.json` |
| arkenoi/qubes-dispvm-fetch#1 | written; ready. Short issue that points to PR #2 | r1 prose clean, r2 plan blocking (answered), r3 prose blocking, **r4 issue on title and body clean** | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-dispvm-fetch-1.json` |
| arkenoi/qubes-win-idd-driver#10 | written; ready (unchanged in this pass) | r3 prose on body clean | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10.json` |
| ben-grande/qusal#147 | written; ready (unchanged in this pass) | r3 prose on title and body clean | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qusal-147.json` |

## Round 4, what I took

- **#238:** I took the cut text, with two changes recorded in `COUNCIL/.../round-4/RESPONSES.md`.
  - I restored "I tested this on bare-metal Qubes OS 4.3.2:". The cut had merged it away, and without it the security grounds lose "what was shown" (style-check FAIL).
  - I deleted "The Linux sys-firewall behaves differently.", which the reader said it would skip. The docs quote after it makes the same point.
  - I kept the Python-probe sentence, because the decisive lines come from that probe, not from the shell command.
  - Title: the cut deleted "firewall" and "client", and I closed the double spaces those deletions left.
  - The numbering 1/2 stays, because palainp's #243 refers to the first and second points.
- **dispvm-fetch#1:** I took the cut text and title unchanged. The round-3 gap ("what PR #2 changes") isn't gated for an issue; the PR carries the change.
- **Proof links:** both bodies link tracker commit `e6bda3776427`. I checked that the proof README at that commit has the per-step models block for each issue.
- **Thread check:** the GitHub snapshot from 06:16Z shows only our own 11 Dec comment on #238 and no comments on dispvm-fetch#1 or #2. #243 isn't in the snapshot, so the judge must read #238 and #243 live before the PATCH (this is in the item's notes).

## Style-check on the final texts

- **#238:** 0 failures, 0 warnings. INFO-only notes: heavy subject, and passives on lines 1 and 26. Line 26 is a quote from the Qubes docs.
- **dispvm-fetch#1:** 0 failures, 0 warnings.
- The other three are unchanged since the last pass; their warnings and answers are in `SUMMARY.md.prev-r3`.

## Models (this pass)

| Step | Model |
|---|---|
| Round-4 responses, restored sentence, title spacing, item updates | Claude Opus 5.5 (this session; no refusal, no fallback) |
| Round 4, #238 body: cut and reader | GPT 6.3 Astra |
| Round 4, #238 title: cut and reader | Gemini 4 Neon via ai-gateway |
| Round 4, dispvm-fetch#1 title and body: cut and reader | GPT 6.3 Astra |

Earlier steps are in each item's `models` field: finding, verification, fix, earlier text, plan, plan critique, text and text critique. They come from RESUBMIT-ATTRIB/attribution.json, with `unknown` where it says so.

Nothing was posted, pushed or mailed. No VMs or labs were started.
\n\n## Resume 16 Dec 07:16Z: win-idd-driver#10 round-2 hold (GRANT-ROUND-4)\n\n| issue | written or skipped and why | council result | queue item |\n|---|---|---|---|\n| arkenoi/qubes-win-idd-driver#10 | rewritten: the _QUBES_VMNAME clause in item 2 now matches the code at 57e60883 (the fallback matches by title only windows without _QUBES_VMNAME; dom0 windows never carry one) | round 4 --kind issue: clean (GPT 6.3 Astra cut + reader, 0 open points); 3 cut phrases restored as required facts, see round-4/RESPONSES.md | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10.json (updated in place 07:21Z, lane_hold dropped) |\n\nSteps and models: fact check of the script at 57e60883 and the FACTS.md correction by Claude Opus 5.5 (this lane). The clause was rewritten by prose_writer.py (claude-opus-5-5). GPT 6.3 Astra cut and read the text in council round 4. Claude Opus 5.5 restored the cut facts. Style-check --kind issue: 0 FAIL, 0 WARN. The other four items were not touched (#238 and dispvm-fetch#1 were handled in the 06:30 run, and #239 and qusal#147 are with the pre-judges).\n

## Update to the live PR #11, 16 Dec ~10:25-10:50 UTC (Claude Opus 5.5)

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [arkenoi/qubes-win-idd-driver#10](https://github.com/arkenoi/qubes-win-idd-driver/issues/10) `[sec:low]` | written: the fix paragraph, the fold and the links now describe PR #11's live head `1bd07fbc` (tree `378c6916`): tag changes only on qubes the management qube created, any tag name, title fallback removed | `RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10-after-11` round 1 (--kind issue): clean, 0 open points; 4 restorations of required facts in the writer's words (RESPONSES.md) | `JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-2-qubes-win-idd-driver-10.json`, updated in place, body sha256 `21aede00` |

- Title unchanged. Style-check `--kind issue`: 0 FAIL, 0 WARN (the first run failed on the security grounds after the cuts, which the restorations fixed).
- Cause permalinks are now on current main `f8810d96`, where the cited lines are unchanged. The fold quotes the r2 proof's before and after run.log.
- For the pipeline: the r2 proof README (tracker `f9fb0954`) lists models for #11 only. models_step.py should add #10's record there and repoint the link. This is also in the item notes.
- #10 has no comments, so no quoted sentence constrains the text.

Models for this pass: plan addendum, FACTS.md, restorations, RESPONSES.md and the item by Claude Opus 5.5 (this session); body by prose_writer.py (claude-opus-5-5); cuts and reader by GPT 6.3 Astra.
