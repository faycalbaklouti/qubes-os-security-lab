# RESUBMIT-V3-ISSUES-qi-1

Rework of our open issues QubesOS/qubes-issues#11318, #11319, #11325, #11350 and #11351 to the 15/16 Dec standard. skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council (writer card /srv/lanes/WRITER-CARD.md) 2026-12-16 01:33 UTC.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [#11318](https://github.com/QubesOS/qubes-issues/issues/11318) | written; new title without prefix, points to qubes-core-admin#1000; then, as the orchestrator's priority judge decided (PRIORITY-11318/VERDICT.md), tag [sec:mid] and "named disposables" in title and lead | round 1 clean (GPT 6.3 Astra cut + reader); round 2 on the changed text clean; PLAN.md, then round 3 on body and title clean (16 Dec 07:2x hold answer; plan-round waiver asked in the item notes) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318.json |
| [#11319](https://github.com/QubesOS/qubes-issues/issues/11319) | written; hold of 16 Dec answered: PLAN.md, new proof page QubesOS__qubes-issues__11319-v3, steps numbered, fold under Additional information, workaround limited to after expiry; title "Firewall rules still apply after they expire if qubesd restarts first [sec:mid]" | round 1 clean, round 2 (plan) blocking with 3 points all answered, round 3 (body and title) clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319.json (updated 05:07 UTC) |
| [#11325](https://github.com/QubesOS/qubes-issues/issues/11325) | skipped: prose_writer.py returned no text in seven runs (empty, two hangs, a 1800 s timeout that crashed the script before its route retry, then at 06:20, 08:38 and 09:38 UTC a 404 "Publisher model ... was not found" on all four route attempts, the same outage other lanes hit); run 7 reached Claude Fable 5.1 and got the same 404 there; the current body stays; see ISSUE-qubes-issues-11325/STOPPED.md | not run | none |
| [#11350](https://github.com/QubesOS/qubes-issues/issues/11350) | written; nobody quoted the body; marmarek's last word (no QSB for community templates) noted, kind stays sec; hold of 16 Dec answered: the R4.2 and 8-RPM sentences dropped (no public log), PLAN.md, new proof page QubesOS__qubes-issues__11350-v3; title "Published Arch Linux template contains its pacman master secret key [sec:high]" | round 1 clean, round 2 (plan) blocking with 4 points all answered, round 3 (body and title) clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11350.json (updated 05:07 UTC) |
| [#11351](https://github.com/QubesOS/qubes-issues/issues/11351) | written; hold of 16 Dec answered: PLAN.md, new proof page QubesOS__qubes-issues__11351-v3, "official 4.3.20-1 binary" corrected; title "A qube can cover its own window's title bar and coloured frame [sec:high]". No plan-kind round: council.py caps at round 3 (orchestrator may grant round 4, see item notes) | round 1 blocking, round 2 clean, round 3 (body and title, PLAN.md as context) clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351.json (updated 05:07 UTC) |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-<N>/ (each round has SUMMARY.md and RESPONSES.md). After each clean round I restored only required facts the cuts removed (the D4.1 grounds "what was shown" and, on #11351, "what they control"); every restoration is quoted in that round's RESPONSES.md.

## Holds of 16 Dec (pre-judge round 1) on #11319, #11350, #11351

skills loaded again: qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16 04:55 UTC.

- PLAN.md is in each ISSUE folder, with the decision after the council recorded at its end.
- The title went through a prose round with the body in round 3 of each item (all clean). Restorations after the cuts are quoted in each round-3/RESPONSES.md.
- Proof pages: I didn't republish the PR proof folders, because publish_proof.py replaces a whole folder and other lanes have pending copies (REV-999-DEDUP for QubesOS__qubes-core-admin__999; RESUBMIT-CODE-gui-daemon and REV-193-MARMAREK-A2 for #193). Instead each issue gets a small page that quotes the lines behind each claim, links the full logs at their existing permalinks and ends with the per-step `Models used:` line for the issue text. The bodies link them through PROOF_URL.
- #11350 point (c): the R4.2 and 8-RPM sentences were dropped; the claim now rests on the cause and the Arch maintainer's confirmation in the thread.
- #11325 is unchanged from the earlier run (STOPPED.md).

### Proof folders for the publisher

- proof-for-publish/QubesOS__qubes-issues__11319-v3/ (README.md by Claude Opus 5.5)
- proof-for-publish/QubesOS__qubes-issues__11350-v3/ (README.md by Claude Opus 5.5)
- proof-for-publish/QubesOS__qubes-issues__11351-v3/ (README.md by Claude Opus 5.5)

Style check of the pages (`--kind issue`, outputs in proof-for-publish/style-check-*-v3.txt): 0 FAIL. Their WARNs are all on the `Models used:` line (models-line, S6 long sentence and semicolons), which is where the hold asked for the per-step list, and on the one-sentence disclosure, whose form is required.

## Style checker

All four queued bodies: 0 FAIL. WARNs: #11318 none. #11319 and #11350 one each, S6 on the disclosure sentence, which the 15 Dec rule requires to be one sentence. #11351 two: the same S6, and W11 on step 3, which names the three GUI protocol messages a tester has to send, so the identifiers stay.

## Checks done

- No duplicates: these are edits of our own open issues; no other open queue item targets them (the 14 Dec items for #11318 and #11319 are held and never posted; XEN-11325-RFC is a held mail).
- Nobody quoted any of the five bodies; #11318, #11319, #11325 and #11351 have no comments. On #11350 the only quote is of besendorf's comment.
- No finding is disputed: on #11350 an Arch Linux maintainer confirmed the regression, and marmarek's word rules out a QSB, not the kind.
- No mentions were added.

## Open

- #11325 needs one writer run that returns text. Runs 5 to 7 (16 Dec 06:20, 08:38 and 09:38 UTC) got the 404 from cloud project `minifren` on every attempt. Run 7 ran on Claude Fable 5.1 as the gate's model and got the same 404, so pointing the gate at Fable 5.1 doesn't help; probably the gateway's routing of both Claude models to that project has to be fixed first. FACTS.md is ready; the next writer should point to the xen-devel post, not our patch file (marmarek on QubesOS/qubes-vmm-xen#227).
- Follow-up for the shared tool, not changed from this lane: prose_writer.py exits 1 on any first-attempt timeout and skips its retries, in every lane.

## Models (this lane)

| step | model |
|---|---|
| fact sheets, checks, restorations, queue items | Claude Opus 5.5 (this session; part of it ran through the ai-gateway route of the same model after a provider retry) |
| issue text | Claude Opus 5.5 via prose_writer.py (MODEL.txt: claude-opus-5-5) |
| cut and reader rounds, plan critiques (round 2 of #11319 and #11350) | GPT 6.3 Astra |
| hold fixes of 16 Dec: plans, body edits, restorations, the three proof pages | Claude Opus 5.5 (this session) |
| writer run 7 for #11325 and its record (STOPPED.md, this summary, STATUS), 16 Dec 09:37 to 09:45 UTC | Claude Opus 5.5 (this session). Opus 5.5 declined one turn at 09:38 UTC; the refusal fallback tried Claude Fable 5.1 on both routes, which returned only provider errors, and Opus 5.5 finished the turn |
| earlier steps | from RESUBMIT-ATTRIB/attribution.json, in each item's models field |

## Hold answer for #11318, 16 Dec 07:2x UTC (Claude Opus 5.5)

The 07:1x hold found two missing points: no PLAN.md, and no round on the new title. PLAN.md is now in ISSUE-qubes-issues-11318/. Round 3 was one cut-only prose round on body.md and title.txt, with PLAN.md as context. It came back clean (GPT 6.3 Astra cut and reader, 0 open points). The cut title is taken: "Named disposables lose their disposable template's firewall rules after qubesd restarts [sec:mid]". Two required facts were restored in the body, as in round 2: where the test ran (Qubes OS 4.3.2) and "not on real hardware". style-check: 0 FAIL, 0 WARN. No plan-kind round ran, because council.py's three rounds are used up. The item notes ask the orchestrator to waive it, as it did for #11351, or to grant round 4. The [sec:mid] tag on the #1000 rework title belongs to that PR's rework lane; this lane changed nothing there. The item file was updated in place at 07:22Z.

Models for this step: PLAN.md, restorations and item update by Claude Opus 5.5 (this session, anthropic/claude-opus-5-5); cut and reader by GPT 6.3 Astra.

- 16 Dec 08:38 UTC: writer run 6 for #11325 failed like run 5. All four route attempts got the Opus 5.5 404 from project minifren, exit 3, no text. #11325 stays skipped (ISSUE-qubes-issues-11325/STOPPED.md). The other four items were not touched.
- 16 Dec 09:42 UTC: writer run 7 for #11325 (started 09:38 UTC, gate on Claude Fable 5.1) failed the same way. Attempts 1 and 3 ran on `anthropic/claude-fable-5-1`, attempts 2 and 4 on `ai-gateway-anthropic/claude-opus-5-5`. All four got the 404 from project minifren, exit 3, no text. #11325 stays skipped and as first posted (ISSUE-qubes-issues-11325/STOPPED.md). The other four items were not touched. skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-16 09:41 UTC.
