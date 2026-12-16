# RESUBMIT-V3-ISSUES-qi-5: issue bodies brought to the 15/16 Dec standard

Update of 16 Dec, about 04:30 UTC (round 4, granted by the orchestrator): #11320, #11354 and #11358 ran council round 4 as `--kind issue` on the exact title and body. All three came back clean, and all three are requeued in place. #11416 stays queued and #11413 stays skipped, as before. This lane posted, edited and commented nothing.

| Issue | Written or skipped, and why | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413) `[sec:low]` | **Skipped: writer declined** (unchanged, see below) | none | none |
| [QubesOS/qubes-issues#11416](https://github.com/QubesOS/qubes-issues/issues/11416) `[sec:low]` | Written; unchanged since the earlier hold answer | round 3 clean | `RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416.json` |
| [QubesOS/qubes-issues#11320](https://github.com/QubesOS/qubes-issues/issues/11320) `[bug:mid]` | Written; title "Net qubes forward unsolicited uplink packets to non-vif interfaces [bug:mid]". Round 4's cut text unchanged (4 cuts kept). | **round 4 clean** (GPT 6.3 Astra; 0 open points) | `RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11320.json`, requeued |
| [QubesOS/qubes-issues#11354](https://github.com/QubesOS/qubes-issues/issues/11354) `[bug:low]` | Written; title "Xen toolstack hangs when domain IDs run out on R4.3 [bug:low]" (round 4 cut "The"). Round 4's cut text unchanged (6 body cuts kept). Publish its proof folder first (PROOF_URL). | **round 4 clean** (GPT 6.3 Astra; 0 open points) | `RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11354.json`, requeued |
| [QubesOS/qubes-issues#11358](https://github.com/QubesOS/qubes-issues/issues/11358) `[sec:low]` | Written; title "Paranoid backup restore can leave backup-restore-mgmt on a restored qube [sec:low]". Round 4's cut text with one cut reverted (W11). #543's own v3 rework sets the shared tag. | **round 4 clean** (GPT 6.3 Astra; 0 open points) | `RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11358.json`, requeued |

## Round 4 details
- Inputs: the round-3 candidates (`body.r4-candidate.md`; the round-3 cut titles, and `title.r4-candidate.txt` for #11354). For #11320 and #11358 the proof permalinks were updated to the tracker commits the publisher used at 04:20Z (c100ab1e7, e6eca9895), which only add the per-step model list.
- Restorations: none. One revert in #11358: the merged sentence "The restored qube has no `backup-restore-mgmt` tag and gets `Request refused` from `admin.vm.List`." triggered style-check W11 [high], so the body keeps the input's two sentences. #11354's cut of "Recovery: reboot." stays, because the lead says the hang lasts "until reboot".
- Style check on each final body with its title: 0 failures, 0 warnings (`ISSUE-qubes-issues-<n>/style-check.txt`).
- Answers: `COUNCIL/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-<n>/round-4/RESPONSES.md`. Round-3 inputs kept as `body.r3.md` and `title.r3.txt`.
- Each item now holds `planned_body_sha256` for the new body (checked against the file on the lab host), the title file matching the title, council rounds 1 to 4, and a `models.round4` entry. `lane_hold` and `round4_candidate` are removed.
- For the judge: the published proof pages of #11320 and #11358 say "council rounds 1 to 3". Round 4 used the same critic model, so their model lists are right and only the round count is one short.

## Model record (round 4)
| Step | Model |
|---|---|
| Round-4 inputs, RESPONSES.md, the #11358 revert, item updates, this summary | Claude Opus 5.5 (this lane) |
| Round-4 cut and reader critics, body and title | GPT 6.3 Astra |

---

# Earlier summary (before round 4)

Update of 16 Dec, about 04:10 UTC (answers to the pre-judges' holds): #11416 stays queued as answered before. #11320, #11354 and #11358 now each have a PLAN.md and two more council rounds, with the title in those rounds. Round 3, the last round allowed, ended blocking on all three, so they are **held for the orchestrator**. The texts that answer every round-3 point are ready as round-4 candidates. #11413 is still skipped. This lane posted, edited and commented nothing.

| Issue | Written or skipped, and why | Council result | Queue item |
|---|---|---|---|
| [QubesOS/qubes-issues#11413](https://github.com/QubesOS/qubes-issues/issues/11413) `[sec:low]` | **Skipped: writer declined** (Claude Opus 5.5 x3, Claude Fable 5.1 x1, under the cyber-safeguard filter; Gemini may not write it). `ISSUE-qubes-issues-11413/SKIPPED.md`. | none | none |
| [QubesOS/qubes-issues#11416](https://github.com/QubesOS/qubes-issues/issues/11416) `[sec:low]` | Written; title unchanged. Answered its hold earlier (PLAN.md, plan round 2, prose round 3). | round 3 clean (GPT 6.3 Astra) | `RESUBMIT-V3-ISSUES-qi-5-qubes-issues-11416.json`, ready for re-judge |
| [QubesOS/qubes-issues#11320](https://github.com/QubesOS/qubes-issues/issues/11320) `[bug:mid]` | Written; new title "Net qubes forward unsolicited uplink packets to non-vif interfaces [bug:mid]". PLAN.md, then plan round 2: 3 blocking points, all accepted after checking HW42's comments (scope, history as reconstruction, fix point). | round 3 **blocking**: title read alone (2), body fix point empty (1, answered in the candidate) | item **held for the orchestrator** (needs GRANT-ROUND-4) |
| [QubesOS/qubes-issues#11354](https://github.com/QubesOS/qubes-issues/issues/11354) `[bug:mid]` -> `[bug:low]` | Written; tag per the priority judge and ORCHESTRATOR-DECISIONS.md. PLAN.md, a revised proof page (Qubes dom0 run, main check with permalinks, a build command I checked by compiling, the per-step model list with the finding marked unknown), body pointing at PROOF_URL. | round 3 (plan with title and proof page) **blocking**: 4 points, 3 accepted, 1 rejected with the reason | item **held for the orchestrator** (needs GRANT-ROUND-4) |
| [QubesOS/qubes-issues#11358](https://github.com/QubesOS/qubes-issues/issues/11358) `[bug:mid]` -> `[sec:low]` | Written; title kept (critic's choice). PLAN.md, then plan round 2: 3 blocking points (grounds interrupted, patched claim without a fold, release gate); two fixed, the gate passed to the orchestrator. | round 3 **blocking** only on the title read alone (2); body reader clean | item **held for the orchestrator** (needs GRANT-ROUND-4 and the #543 tag gate) |

## Decisions only the orchestrator can make

1. **GRANT-ROUND-4 for #11320, #11354 and #11358.** I set up round 3 wrong: `title.txt` went in as its own prose artifact, and the reader test, reading a title alone, answers "not stated" for who is affected and what the fix does. That alone blocks #11358 (its body reader was clean). A round 4 should give one file holding the title line and the candidate body. Candidates: `ISSUE-qubes-issues-<n>/body.r4-candidate.md` (and `title.r4-candidate.txt` for #11354, "The Xen toolstack hangs when domain IDs run out on R4.3 [bug:low]"). Each passes style-check with 0 failures and 0 warnings. The queued body.md and title.txt stay as the exact round-3 inputs.
2. **#11358 release gate.** QubesOS/qubes-core-admin-client#543 is still `[bug:mid]`, and its retitle item SEC-KIND-XFAM-QubesOS-qubes-core-admin-client-543 waits on a tracker fix of its proof README's "Not covered" line (not landed at tracker HEAD 590a2b0f, 16 Dec 03:41 UTC). QubesOS/qubes-core-admin#1032 is `[sec:low]`.
3. **#11354 proof page** to publish: `proof-for-publish/QubesOS__qubes-issues__11354/`, a full copy of the published folder with a revised README written by Claude Opus 5.5 (style-check: 0 failures, 1 WARN `models-line`, which is expected on the proof page that holds the list). Its relative link to `../QubesOS__qubes-vmm-xen__226/` resolves in the tracker.

## Notes for the judge
- Item fields: `planned_body_sha256` is recomputed for the round-3 inputs. `proof_placeholders_replaced` in the #11320 and #11358 items still holds the hashes of the bodies from before round 2, which have since been edited (their permalinks were already in place).
- No sentence of any current body is quoted in a comment. Only #11320 has comments, and HW42 quotes only his own text and an older body.
- Every critic point is answered in `COUNCIL/RESUBMIT-V3-ISSUES-qi-5-qubes-issues-<n>/round-{2,3}/RESPONSES.md`.

## Model record (this pass)
| Step | Model |
|---|---|
| PLAN.md for #11320, #11354, #11358, the edits after rounds 2 and 3, the candidates, the #11354 proof README revision, the probe compile check, item updates and this summary | Claude Opus 5.5 (this lane; the lane transcript is all anthropic/claude-opus-5-5) |
| Council critics for rounds 2 and 3 (plan critique, cuts, reader) | GPT 6.3 Astra |
| Earlier steps | as in each item's `models` field (from RESUBMIT-ATTRIB/attribution.json; #11354's finding is unknown) |

---

# Earlier summary (before the 16 Dec hold answers)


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
