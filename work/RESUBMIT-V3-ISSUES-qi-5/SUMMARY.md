# RESUBMIT-V3-ISSUES-qi-5: issue bodies brought to the 15/16 Dec standard

Four of the five issues have a new body in the judge queue. #11413 has none: every writer declined it. This lane posted, edited and commented nothing.

| Issue | Written or skipped, and why | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413) `[sec:low]` | **Skipped: writer declined.** Claude Opus 5.5 declined three times and Claude Fable 5.1 once, with Opus 5.5 as its fallback, under the cyber-safeguard filter. Gemini may not write submitted prose. Details: `ISSUE-qubes-issues-11413/SKIPPED.md`. The live body stays. | none | none |
| [QubesOS/qubes-issues#11416](https://github.com/QubesOS/qubes-issues/issues/11416) `[sec:low]` | Written; title unchanged. Short, pointing to the open fix PR QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102; the four grounds open the Brief summary. | PLAN.md, then round 2 plan (GPT 6.3 Astra, choice B, its points applied) and round 3 prose clean (GPT 6.3 Astra, 0 open points); round 1 prose clean before | `RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416.json` |
| [QubesOS/qubes-issues#11320](https://github.com/QubesOS/qubes-issues/issues/11320) `[bug:mid]` | Written; **title changed** (the `qubes-core-agent-linux:` prefix is gone): "Net qubes forward new connections from their uplink to non-vif interfaces [bug:mid]". Points to the open fix PR QubesOS/qubes-core-agent-linux#705; the cause follows HW42's correction in the comments. Publishes `proof-for-publish/QubesOS__qubes-issues__11320__stock-4.3.48/`. | round 1 clean (GPT 6.3 Astra, 0 open points) | `RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320.json` |
| [QubesOS/qubes-issues#11354](https://github.com/QubesOS/qubes-issues/issues/11354) `[bug:mid]` | Written; **title changed** (no `R4.3:` prefix): "Running out of domain IDs on R4.3 hangs the Xen toolstack instead of failing [bug:mid]". Points to the open fix PR QubesOS/qubes-vmm-xen#226. | round 2 clean (GPT 6.3 Astra, 0 open points). Round 2 followed a lane fix that removed an unverified claim. | `RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11354.json` |
| [QubesOS/qubes-issues#11358](https://github.com/QubesOS/qubes-issues/issues/11358) `[bug:mid]` -> `[sec:low]` | Written; **tag changed to `[sec:low]`**, the cross-family kind review in SEC-KIND-XFAM/final. The body opens with the four grounds and points to the open fixes QubesOS/qubes-core-admin-client#543 and QubesOS/qubes-core-admin#1032. Publishes `proof-for-publish/QubesOS__qubes-issues__11358/`, a corrected scope page. **Apply together with the #543 retitle** (see the item's notes). | round 1 clean (GPT 6.3 Astra, 0 open points) | `RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358.json` |

## What the judge needs to know

- Each queued body is the last council round's cut text, with only the changes listed in that round's RESPONSES.md (`COUNCIL/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-<n>/round-<r>/`). Those changes are skimmed sentences deleted as the council's instructions say, and one required ground restored in #11416. `planned_body_sha256` in each item matches body.md on the lab host (checked).
- Live bodies at the snapshot of 16 Dec 01:58:57 UTC: `current_body_sha256` in each item. None of the five issues has new activity since 15 Dec. Only #11320 has comments (HW42's analysis, and one reply of ours). No sentence of a current body is quoted in a comment, so nothing had to be kept word for word.
- Two items need a proof folder published first, and their bodies hold `PROOF_URL`. #11320: `proof-for-publish/QubesOS__qubes-issues__11320__stock-4.3.48/` (README.md, run.txt). #11358: `proof-for-publish/QubesOS__qubes-issues__11358/` (README.md). Both READMEs were written by Claude Opus 5.5 and list the model for each step. The #11320 folder is the stock run from RESUBMIT-ISSUES-qi-1, with a new model line.
- Superseded, never post: RESUBMIT-ISSUES-qi-1-qubes-issues-11320, SEC-KIND-XFAM-QubesOS-qubes-issues-11358 and SEC-KIND-SWEEP-20261214-QubesOS-qubes-issues-11358. `JUDGE-QUEUE/claimed/SEC-KIND-XFAM-QubesOS-qubes-issues-11358/` is an empty claim dir from 14 Dec.
- #11358 and its fix #543 must carry the same tag. #543's retitle (SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543) is held until the tracker fixes the "Not covered" line of `proofs/QubesOS__qubes-core-admin-client__543/README.md`. That line says a backup carrying the tag wasn't tried, but the run used exactly such a backup. The new #11358 proof page states the scope correctly, so only #543's item still waits on that tracker fix.
- Proof pages without a per-step model list: the published #11413 and #11354 pages (#11354 has an older `Models used:` line without the finding). Each item's `models` field has the full list.

## Answer to the 16 Dec hold on #11416

The pre-judge held the #11416 item because its council record had no PLAN.md. `ISSUE-qubes-issues-11416/PLAN.md` now gives options A, B and C for what the reader sees first, with the maintainers' preference (ISSUES.md rule 8 for what goes in Additional information, the user's 15 Dec rule and D3.7 for the fold). The plan round (round 2, GPT 6.3 Astra) chose B. It blocked only because the plan came after the prose round, so its decisions went into the body:
- the release field now reads R4.3.2 with the full package version;
- the GPU and VNC variants are named as using the same state, but not claimed as shown (the proof page says they were rendered, not set up);
- the cause and fix lines are reworded.

Round 3, a prose round on the revised body, came back clean. The queued body is round 3's cut text with one word restored for the "what was shown" ground. The body changed, so it needs a full re-judge: its sha256 is 4c00b33c..., not d7da1df8.... Every answer is in `COUNCIL/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416/round-{2,3}/RESPONSES.md`.

## Style check (`style-check --kind issue --repo QubesOS/qubes-issues --title <title> body.md`)

| Issue | Result | WARN answered |
|---|---|---|
| #11320 | 0 failures, 0 warnings | - |
| #11354 | 0 failures, 0 warnings | - |
| #11358 | 0 failures, 1 warning | S6 `;` in "`work` is any qube; `store` holds the backup.": the council cut introduced it. I left it so the posted text stays the council artifact; it is one short sentence and reads fine. |
| #11416 | 0 failures, 0 warnings (after the hold answer) | - |
| proof READMEs (tracker repo) | 0 failures, 2 warnings each | `models-line`: the per-step model list belongs on the proof page, and this is that page. S6 long sentence: the model list is one enumerating sentence. |

Outputs: `ISSUE-qubes-issues-<n>/style-check.txt`, `proof-for-publish/*/style-check.txt`.

## Model record

| Step | Model |
|---|---|
| Earlier steps (finding, verification, review) | from `RESUBMIT-ATTRIB/attribution.json`, copied into each item's `models` field (`unknown` where it says so; #11416 from its own body's model line, filed after the attribution run) |
| FACTS.md, proof READMEs, lane edits after the writer (style-check FAIL fixes, removal of one unverified claim), queue items, this summary | Claude Opus 5.5 (this lane) |
| Bodies of #11320, #11354, #11358, #11416 | Claude Opus 5.5 through `prose_writer.py` (clean context, writer card, FACTS and three examples) |
| Council critics (cut and reader, and the #11416 plan round), all rounds | GPT 6.3 Astra |
| #11416 PLAN.md and edits after rounds 2 and 3 | Claude Opus 5.5 (this lane) |
| #11413 writer attempts | Claude Opus 5.5 x3 and Claude Fable 5.1 (Opus 5.5 fallback) x1: all declined |

Examples given to the writer: QubesOS/qubes-issues#11298, #11250 and #10819. Other people filed them with the Markdown template, and maintainers answered them (ben-grande, marmarek, andrewdavidwong).

## Tool problem found (follow-up)

`prose_writer.py` timed out on all five items: `omo -p` didn't exit after the writer's final `end_turn`, probably because of the writer's own eval kernel, so the 1800 s timeout fired and no text was saved. I took the final assistant text of each finished writer session from its transcript (`/srv/lanes/writer-agent/sessions/--srv-prose-writer-RESUBMIT-V3-ISSUES-qi-5-qubes-issues-<n>--/*.jsonl`; each `WRITER-MODEL.txt` names the file). That is the same message prose_writer.py would have saved. After a refusal the process hangs the same way. Other lanes' writers did finish in the same hour, so the hang may depend on whether the writer uses tools.
