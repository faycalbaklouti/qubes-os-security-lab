# SG-D3-D6-BODIES-FACTS: four security issue bodies (17 Dec 2026)

One of the four bodies was rewritten, and the pipeline posted it (#11413, 03:34:30Z). The other three stopped at the writer step. #11363 and heads#2280 stay as first posted, as the orchestrator decided. #11325 got no text again when it was redone on Claude Opus 5.5 on 17 Dec.

| Issue | Result | Record |
|---|---|---|
| QubesOS/qubes-issues#11413 | posted at 03:34:30Z by the pipeline after the `post` verdict of 03:31:44Z (issue-edit, title unchanged, body sha256 `6333deac...`) | `ISSUE-qubes-issues-11413/`, `JUDGE-QUEUE/done/SG-D3-D6-BODIES-FACTS-qubes-issues-11413.md` |
| QubesOS/qubes-issues#11363 | blocked: the writer declined again ("Cyber safeguards flagged this message", Claude Opus 5.5, 02:41:54Z) | `ISSUE-qubes-issues-11363/STOPPED.md` |
| linuxboot/heads#2280 | blocked: the writer declined again (same message, Claude Opus 5.5, 02:43:07Z, after three provider 404s) | `ISSUE-heads-2280/STOPPED.md` |
| QubesOS/qubes-issues#11325 | blocked: no text. The 17 Dec redo on Claude Opus 5.5 ended the same way: this session was declined by cyber safeguards at 03:34Z, and writer run 4 got the provider 404 on all 4 attempts (12 attempts on 17 Dec in all) | `ISSUE-qubes-issues-11325/STOPPED.md` |

No writer step was retried after a decline, and no model outside Claude wrote any text. The one rerun was the #11325 writer, which the orchestrator asked for, because its earlier runs had ended in provider 404s, not declines. I ran it after this session's own decline at 03:34Z, which didn't come from the writer step.

## Live bodies

GitHub snapshot 2026-12-17T02:43:28Z: all four issues are open and have no comments, so no human has quoted any of the text. The bodies were unchanged since 14 or 15 Dec.

| Issue | sha256 of the live body |
|---|---|
| #11413 | `bf5b635c8375953537925a88a0d7a782616439fd40d05fa3aa98ddf47bf49ed4` |
| #11363 | `2c38b919cce3be04727dd44c450b70c2238a5a921daf76d3fb97c7e807fd5f38` |
| heads#2280 | `5465d2c6b5100e5fe36f66eaca253c0fd5fc5e8951eb68fcde9fc02b7e429c88` |
| #11325 | `0a94212cd108c361e928b2a2d5cec25619be5801f011ea8474e6fd8ca65c1007` |

## #11413, the queued item

- The text comes from prose_writer.py (Claude Opus 5.5). Two cut-only council rounds (`--kind issue`, GPT 6.3 Astra) were both clean. The final body is the round-2 cut text byte for byte (sha256 `1fa129a9...`).
- After round 1, I removed command arguments the writer had invented in steps 3 and 4. I also made the tested state exact: an empty devices file made with `lvmdevices --refresh --update`, not the state that PR #31 creates. Those edits were reviewed in round 2 (see `COUNCIL/SG-D3-D6-BODIES-FACTS-11413/round-1/RESPONSES.md`).
- The body links QubesOS/qubes-anaconda-addon#31 (open, by another contributor) as the proposed fix and says it wasn't tested. The item's notes ask the judge to hold it if #31 is merged or closed first.
- style-check `--kind issue` with the title: 0 failures, 0 warnings. The four INFO passives stay, because their subject is the topic (D0 S3).
- models_step.py doesn't pick up this item by itself. Run it for target `QubesOS/qubes-issues#11413` and folder `QubesOS__qubes-issues__btrfs-lvm-devices-file` before the pre-judge.

## Fact sheets

The corrected copies are in each folder's `FACTS.md`: the #11363 proof page at edd0cfe, PR #31 for #11413, #2295 as the only fix for heads#2280, PROOF_URL and the new title for #11325, and one bold Testing and verification fold everywhere. They are ready for a later writer.

## Model record

| Step | Model |
|---|---|
| Fact-sheet corrections, PLAN.md, the edits after round 1, RESPONSES.md, the queue item, these records | Claude Opus 5.5 (this session; every answered message after 02:32Z) |
| #11413 text | Claude Opus 5.5 (prose_writer.py, 02:41:33 to 02:42:46Z) |
| #11363 and heads#2280 text | Claude Opus 5.5 (prose_writer.py), declined |
| #11325 text | Claude Opus 5.5 (prose_writer.py), 404 on all 8 attempts |
| Cut-only council rounds 1 and 2 on #11413 | GPT 6.3 Astra (critique only) |
| Earlier attempts of this lane (01:13 to 02:32Z: reading, checks, notes) | Claude Fable 5.1 (84 answered messages on the anthropic and ai-gateway routes) and Claude Opus 5.5, whose turns hit 14 cyber-safeguard refusals |

The earlier steps of #11413 (finding unknown; verification Claude Fable 5.2 and Gemini 4 Neon; review Claude Opus 5.5) come from `RESUBMIT-ATTRIB/attribution-v1.json` and are in the item's `models` field.

skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-code-quality 2026-12-17T02:34:49Z (also in NOTES.md).

## Duplicate check

All four are our own issues. The older queue items for them are held or done (B2D-heads-2280-update, RESUBMIT-ISSUES-qi-8-qubes-issues-11413, TIGHTEN-POSTS-20261214-r08-QubesOS-qubes-issues-11413, XEN-11325-RFC, and the SEC-KIND items for #11363). No other open item edits these bodies.

## For the orchestrator

- #11363 and heads#2280 need a Claude writer that accepts their fact sheets, for example Fable 5.2 once access is back. Both were also declined on 16 Dec.
- #11325 needs a writer run that returns text. It also needs a proof page with a README, because its proof is a raw trace file, which models_step.py skips.

## Hold fix 1 for #11413 (17 Dec, answers the 03:01Z pre-judge hold)

- Point 2, step 5: fixed. Steps 5 to 7 now split the rename, the first start (which succeeds) and the second start followed by create or resize. Actual says the failures begin at step 7 and happen while the other qube runs. The summary now claims only that start recovers after the qube stops, which is what the proof page shows. The new body is `ISSUE-qubes-issues-11413/body.md` (sha256 `b97635e2...`). The held version is kept as `body.held-1.md`.
- Point 1, model list: left to the pipeline, because this lane can't publish. Run `models_step.py SG-D3-D6-BODIES-FACTS-qubes-issues-11413` before the pre-judge. It writes the section from the item's `models` record (three hold-fix keys added), repoints both 670b137 links in body.md and updates body_sha256.
- Council: PLAN.md got a hold-fix section. Plan round 1 (GPT 6.3 Astra) had one blocking point: retag as `[bug:low]`, because only denial of service was shown. I rejected it with reasons, since the earlier judges and the 03:01Z pre-judge kept `sec:low`, and I flagged it for the orchestrator in the item's notes. Its other points were applied. Cut-only round 2 on the body and the title was clean. The six body cuts were taken. The one-word title cut was rejected, so the live title stays. Records are in `COUNCIL/SG-D3-D6-BODIES-FACTS-11413-holdfix1/`.
- style-check `--kind issue --repo QubesOS/qubes-issues` with the live title: 0 failures, 0 warnings. The INFO passives and the one S2 note stay, because their subject is the topic or the condition comes first on purpose.
- Checked again: the live body is unchanged (`bf5b635c...`, snapshot 02:43:28Z, 0 comments). QubesOS/qubes-anaconda-addon#31 is still open, not merged and not a draft.
- Models: every hold-fix edit, PLAN.md, RESPONSES.md and the item update are by Claude Opus 5.5 (this session). GPT 6.3 Astra did the critiques only.
- skills loaded line is in NOTES.md.

## Redo of #11325 on Claude Opus 5.5 (17 Dec, answers the 03:27Z resume note)

- Result: no text, so nothing was queued. The live body stays as it is (sha256 `0a94212c...`, snapshot 03:47:13Z, 0 comments, so no human has quoted it). STATUS is `blocked: #11325 declined on Opus 5.5`, as the resume note asks.
- The first turn of this attempt (03:28 to 03:34Z) read the records, the queue state and the live thread from the GitHub snapshot. The provider then stopped the next turn with "Cyber safeguards flagged this message". The refusal fallback retried on the two Claude Opus 5.5 routes three times, until 03:59:57Z, and each retry was declined.
- Writer run 4 (04:09:17 to 04:12:16Z) used the same fact sheet (sha256 `8521b978...`, no line over 566 characters) and the same task as runs 2 and 3, with the writer gate on Opus 5.5. Each of its four attempts read the prompt, the fact sheet and the three examples, and the next call got 404 "Publisher model ... was not found" (exit 3). The record is in `ISSUE-qubes-issues-11325/STOPPED.md` and `writer4.out`.
- All 12 writer attempts on 17 Dec ran on Claude Opus 5.5, not on Fable 5.1 as the resume note assumed. They fail only for this item: the #11413 writer got text on the same routes at 02:42Z. I didn't change the fact sheet to get around it, and no other model family wrote any text.
- #11413 needs nothing more. The pre-judge's `post` verdict (03:31:44Z) says both holds are fixed, and post_apply.py set the body at 03:34:30Z.
- #11363 and heads#2280 were left as first posted, as the resume note says.

Model record for this attempt:

| Step | Model |
|---|---|
| Reading the brief, records and queue state; the writer run; these records and STATUS | Claude Opus 5.5 (this session, from 04:04Z) |
| First turn of this attempt (03:28 to 03:34Z) | Claude Opus 5.5, ended by the cyber-safeguard decline; the fallback retries on the two Opus 5.5 routes were declined too |
| #11325 text, writer run 4 | Claude Opus 5.5 (prose_writer.py), no text |

For the orchestrator: #11325 needs a Claude writer that returns text for this fact sheet, for example Fable 5.2 once access is back. Before it is queued, it also needs a proof page with a README. The tracker has no proof folder for this bug (none named for ioreq, #11325 or qubes-vmm-xen#227 and #228), only the raw trace at 26264db and the advisory `00a-HIGH-xen-ioreq-p2m-host-page-uaf.md`, and models_step.py skips both.

skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-code-quality 2026-12-17T04:10:05Z (also in NOTES.md).
