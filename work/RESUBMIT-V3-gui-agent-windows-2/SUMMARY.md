# RESUBMIT-V3-gui-agent-windows-2: SUMMARY

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#16](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16) `[bug:low]` | code written again in this lane, identical tree `28c40f81` (the one omeg approved); new commit message, title and body (pr-revision, message-only) | 1 (`b922f5e6`, was `dc8ae589`) | 1 file +6, then 1 file +6 | no unit tests in the repository; EWDK Release builds of master and this tree, 0 warnings; live on bare-metal Qubes OS 4.3.2 (Windows 11 qube, stock QWT 4.3.0): stock, this tree and master as the revert, two passes, normal typing and CapsLock in every arm; Wine harness of the real functions, three arms | `proof-for-publish/QubesOS__qubes-gui-agent-windows__16/` (to publish; README by Claude Opus 5.5) | `JUDGE-QUEUE/items/RESUBMIT-V3-gui-agent-windows-2-PR-16.json` |

Decision and reasons: PR-16/DECISION.md. The plan: PR-16/PLAN.md. Facts: PR-16/FACTS.md. Push steps: PR-16/push.md.

## What changed against the PR
- Code: none. The tree is byte-identical to the approved head. It was written again here because the revision's writer is unrecorded and the commit was created in a Gemini 4 Carbon session.
- Commit message, title and body: new. The new title is `Ignore keycodes outside the keymap [bug:low]`, the commit subject plus the tag, in the repository's usual unprefixed form.
- Proof: new. The PR so far said "Not tested in a live Windows qube". Now it has EWDK builds and a live three-arm run. Stock and master crash on keycode 0x41414141 (`ErrUEF: Unhandled exception c0000005`, same code offset), and the agent is restarted about a second later. This tree logs `HandleKeypress: ignoring invalid keycode 0x41414141` and keeps running.
- Corrected along the way: the earlier fact sheet said the GUI connection drops after the crash. The live run showed that the same GUI daemon window got the keys typed after the restart, so that claim is gone.

## Council record
- RESUBMIT-V3-gui-agent-windows-2-PR-16 round 1, plan: GPT 6.3 Astra, 3 blocking points, all answered. The live run was added for the first point.
- Round 2, shape on tree 28c40f8126bcf6c951ca34147380ec7ff86e199d: GPT 6.3 Astra, ship, 0 blocking (TREE.txt, RESPONSES.md).
- RESUBMIT-V3-gui-agent-windows-2-PR-16-body round 1 (body, title, commit message) and round 2 (body written again with a five-sentence testing fold), cut-only with reader: clean. The final body is round 2's cut text byte for byte, the title is round 1's, and the commit message is round 1's, re-wrapped at 72 (whitespace only).
- Every round has its RESPONSES.md on both hosts.

## Model record (this lane, from out.jsonl and the council records)
| step | model |
|---|---|
| finding | Gemini 4 Neon (attribution.json, 2 Dec, evidence: document) |
| verification | Gemini 4 Neon (2 Dec); EWDK builds, live run and harness re-run here by Claude Opus 5.5 |
| code | first version Claude Opus 5.5 (Lane S7); commit created in a Gemini 4 Carbon session; revision dc8ae589 writer not recorded; written again here by Claude Opus 5.5, identical tree |
| commit message, title, body | Claude Opus 5.5 (prose_writer, clean context), cuts by GPT 6.3 Astra; FACTS.md, trace lines, disclosure and proof README by Claude Opus 5.5 |
| review | plan, shape and prose rounds by GPT 6.3 Astra; maintainer omeg approved the tree |
| kind judgement | Claude Opus 5.5 (`[bug:low]` kept), agreed by GPT 6.3 Astra |

No refusal fallback answered in this lane: all 550 assistant messages are `claude-opus-5-5`.

## Style-check WARNs answered
- Body S6 (line 45): the disclosure must be one sentence.
- Proof README W11 (lines 44, 51, 55): build tool, tree hashes and function names are what a reader of a proof page looks up, so they stay exact. W5 "seamless" (line 68): the name of the Qubes mode, not praise. S6 (line 72): the one-sentence disclosure.
- Commit message and shape: 0 warnings.

## Lab use and cleanup
- perf3bm: throwaway qube e2e-rv3gaw2-win (clone of e2e-u33f-win-snap) removed, the test qubes-guid stopped and removed from /tmp. SWAP.log START 07:25:41Z, END 07:46:03Z. No dom0 package, policy or global setting change, KSM run=0. /root/e2e/RV3GAW2 stays as the run record.
- Lab build VM: this lane's C:\rv3gaw2 removed; C:\rc of the other lane untouched.
- aws2: the Wine harness image `rv3gaw2-wine` was removed; scratch stays under /srv/lanes/RESUBMIT-V3-gui-agent-windows-2/tmp.

## Duplicates and replies
No duplicate: docs/submissions.md row 87 and the judge queue hold only our 14 Dec CI comment for #16. No reply is owed: omeg's approval (2026-12-10T16:19:48Z) is the last word from anyone but us.

## Notes for the orchestrator
- The force-push may dismiss omeg's approval of the same tree. The item's notes say so.
- The earlier rework RESUBMIT-CODE-gui-agent-windows left placeholders in its PR-16 DECISION.md and in round 2's RESPONSES.md of COUNCIL/RESUBMIT-CODE-gui-agent-windows-16, and never queued an item. This lane supersedes it.


## Resume 16 Dec 10:0x-10:3x UTC: pre-judge hold answered (pr-body-edit, no push)

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [#16](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16) `[bug:low]` | keep head dc8ae589 as omeg approved it; new body and title only | 1, unchanged (`dc8ae589`, tree `28c40f81`) | 1 file +6, unchanged | unchanged (EWDK builds and live three-arm run above) | tracker 238befc8 `proofs/QubesOS__qubes-gui-agent-windows__16` (model table to be regenerated by the pipeline) | `JUDGE-QUEUE/items/RESUBMIT-V3-gui-agent-windows-2-PR-16-body.json` (pr-body-edit); the pr-revision item is marked superseded |

- Orchestrator's decision (ORCHESTRATOR-DECISIONS.md, 09:42Z) followed: no push, pr-body-edit with the new body and a title_file, pr_head_seen dc8ae589.
- Body changes: the disclosure no longer says the AI wrote the commit message (the PR keeps dc8ae589's message). From plan round 3 I also shortened the subject of sentence 1, reworded the placement sentence and split the trace fold into one plain fold per run with the same lines. Prose round 3 then made 3 cuts, and I deleted the one sentence the reader quoted. Files: PR-16/body-edit.md, PR-16/title-edit.txt, PR-16/PLAN-body-edit.md.
- Council: RESUBMIT-V3-gui-agent-windows-2-PR-16 round 3 (plan, GPT 6.3 Astra) was blocking with 4 points, all answered in RESPONSES.md. It was that item's third round, so no further round was run. RESUBMIT-V3-gui-agent-windows-2-PR-16-body round 3 (prose, body and title, GPT 6.3 Astra) was clean.
- Open point for the orchestrator: the critic blocked the new title, because D2.1 and D6 row 11 want the kept commit's subject (the current title, `vchan-handlers: ignore keycodes outside the keymap tables [bug:low]`). I kept title_file as decided. Removing it from the item keeps the current title, and nothing else changes.
- style-check pr-body on the final body and title: 0 failures, 0 warnings.
- Models in this resume: every step by Claude Opus 5.5 (110 of 110 assistant messages claude-opus-5-5, no refusal fallback), with critiques by GPT 6.3 Astra.

## Hold fix, RESUBMIT-V3-gui-agent-windows-2-PR-16-body (16 Dec 11:30Z)

The pre-judge held the body item because the proof page's model table came from the superseded revision item. Following ORCHESTRATOR-DECISIONS.md (11:17Z), the item's `models` field now records only what ships. The commit dc8ae589 is unchanged and keeps its original authorship from attribution.json: Claude Opus 5.5 wrote the first version (Lane S7), the 10 Dec commit was made in a Gemini 4 Carbon session, and the writer of revision dc8ae589 and its message is not recorded. prose_writer wrote the body and title on Claude Opus 5.5, and GPT 6.3 Astra cut them in rounds 1-3 of the -body council item. I dropped the steps that belong only to the revision item. Body, title and proof link are unchanged; the pipeline rewrites the proof page's table from this field.

| Step | Model (this fix) |
|---|---|
| models record correction | Claude Opus 5.5 (this lane, transcript out.jsonl on aws2) |
