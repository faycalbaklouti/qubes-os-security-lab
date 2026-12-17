# SG-D3-D6-BODIES-FACTS: four security issue bodies (17 Dec 2026)

One of the four bodies was rewritten and queued. The other three stopped at the writer step.

| Issue | Result | Record |
|---|---|---|
| QubesOS/qubes-issues#11413 | queued as `JUDGE-QUEUE/items/SG-D3-D6-BODIES-FACTS-qubes-issues-11413.json` (issue-edit; the title stays) | `ISSUE-qubes-issues-11413/` |
| QubesOS/qubes-issues#11363 | blocked: the writer declined again ("Cyber safeguards flagged this message", Claude Opus 5.5, 02:41:54Z) | `ISSUE-qubes-issues-11363/STOPPED.md` |
| linuxboot/heads#2280 | blocked: the writer declined again (same message, Claude Opus 5.5, 02:43:07Z, after three provider 404s) | `ISSUE-heads-2280/STOPPED.md` |
| QubesOS/qubes-issues#11325 | blocked: no text, because all 8 writer attempts in two runs got a provider 404 right after reading the fact sheet | `ISSUE-qubes-issues-11325/STOPPED.md` |

No item was retried after a decline, and no model outside Claude wrote any text.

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
