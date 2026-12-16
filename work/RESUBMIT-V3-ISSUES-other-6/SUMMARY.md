# RESUBMIT-V3-ISSUES-other-6: summary

Lane model: anthropic/claude-opus-5-5 for every assistant message of this session (no refusal fallback seen). The earlier attempt (attempt-1) exited on EMFILE before writing anything; this run started fresh. No VMs, builds or lab jobs were started.

skills loaded: qubes-submission-council qubes-description-quality clear-human-communication (see NOTES.md for the time).

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [Whonix/qubes-whonix#10](https://github.com/Whonix/qubes-whonix/issues/10) | written: symptom, steps, base-run fold, proposed fix #11; title kept | plan round 1 blocking (GPT 6.3 Astra, answered), prose round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-qubes-whonix-10.json |
| [Whonix/whonix-firewall#21](https://github.com/Whonix/whonix-firewall/issues/21) | written: symptom, runnable commands, limit to the gateway interface, proposed fix #22; new symptom title | plan round 1 blocking (answered), prose round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-whonix-firewall-21.json |
| [freedomofpress/securedrop-workstation#2070](https://github.com/freedomofpress/securedrop-workstation/issues/2070) | written in the repository bug template; legoktm's comment quotes nothing, kept untouched; new symptom title | plan round 1 blocking (answered), prose round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-securedrop-workstation-2070.json |
| [mirage/mirage-qubes#83](https://github.com/mirage/mirage-qubes/issues/83) | written: the four bugs #84 proposes to fix, bare-metal fold, pointer to #85; new title. Pre-judge hold (lead pointed at list numbers) answered: the lead now says what breaks | plan round 1 blocking (GPT returned nothing, Gemini 4 Neon critiqued; answered), prose round 2 clean, prose round 3 clean (new lead, PLAN.md addendum as context) | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83.json |
| [mirage/mirage-qubes#85](https://github.com/mirage/mirage-qubes/issues/85) | written: same four questions, evidence status corrected, live fold; title kept. Pre-judge hold was only the proof page's model list (models_step.py's step); text unchanged, item notes updated | plan round 1 blocking (answered), prose round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-85.json |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-other-6-<repo>-<number>/round-{1,2}/ with SUMMARY.md and RESPONSES.md in every round. Each final body is the round-2 cut text; changes after the cut are listed in that round's RESPONSES.md (whitespace in #85 and #2070, one restored test-scope phrase in #83).

No duplicate work: each issue is ours and already has our open PR (#11, #22, #2071, #84); nothing new was opened or queued besides the five in-place edits. Kind tags unchanged; no change proposed.

## Style-check warnings (0 FAIL on all five)

- lead names code (#10, #21, #2070; #83 no longer has it after round 3): the first sentence names the service, command or branch a maintainer greps for; the plain symptom follows in the same paragraph, and the council reader restated the lead correctly each time.
- W11 identifier density (#10, #83, #85): the identifiers are the functions, files and values the steps or questions are about; replacing them with words would make the steps unrunnable or the questions vague.
- S6 semicolon (#10, #21, #85) and long sentence (#85): the semicolons sit inside a parenthetical or a short workaround sentence the council kept; changing them after a clean round would need another round for no gain in meaning.
- W12 possessive "#84's" (#85): one possessive on a PR number, kept as the council left it.

## Models used for each step (from this session and the council records)

| step | model |
|---|---|
| plans, FACTS, edits before council, responses, queue items, this summary | Claude Opus 5.5 (this lane) |
| text drafts (prose_writer) | Claude Fable 5.1, all five |
| plan critique round 1 | GPT 6.3 Astra (#10, #21, #2070, #85); Gemini 4 Neon (#83, GPT returned no critique) |
| prose round 2 cut pass and reader | GPT 6.3 Astra, all five |
| earlier steps | from RESUBMIT-ATTRIB/attribution.json, written into each item's models field (unknown where it says so) |

## Holds of 16 Dec 04:54 UTC (resumed run)

- mirage-qubes#83: the opening paragraph was rewritten so the first sentence says what breaks for a unikernel author. PLAN.md got a round-3 addendum (options A to C, B chosen). Round 3 ran as a prose round with PLAN.md as context, because the council skill allows three rounds in all. It came back clean: 3 cuts accepted, title unchanged, one trailing space removed after the cut (RESPONSES.md in round-3). Style-check: 0 FAIL, 1 WARN (W11 on item 4, the identifiers a maintainer greps for). The item was requeued with round 3 in council_record.
- mirage-qubes#85: text unchanged. The hold's only point was the proof page's per-step model list, which models_step.py adds from the item's models field. The lane didn't edit the proof page. The models field has one key per step and matches RESUBMIT-ATTRIB.
- Both: the models records were checked against RESUBMIT-ATTRIB/attribution.json (finding unknown in both). The proof-page model list and the link repoint are left to the pipeline, as the brief says.
- Models in this resumed run: Claude Opus 5.5 (this lane: plan addendum, new lead, responses, items); GPT 6.3 Astra (round-3 cut and reader).

## Hold of 16 Dec 08:17 UTC (resumed run, 09:02 UTC)

- mirage-qubes#83 and #85: already posted by post_apply.py at 08:09 UTC (JUDGE-QUEUE/done/). Their earlier holds were answered in the run above, so nothing more was done for them.
- qubes-whonix#10: the pre-judge held it because the first sentence named the service and stated no problem. PLAN.md got a round-3 addendum (options A to C, B chosen: open with what breaks). prose_writer.py redrafted only the opening paragraph. It reported model=claude-opus-5-5, not Fable. This lane split its first sentence and took code out of it. Prose round 3 (GPT 6.3 Astra, PLAN.md as context) came back clean with 4 cuts accepted and the title unchanged. RESPONSES.md is in round-3. body.md is the round-3 cut-body.md exactly (sha256 0ada7995...), and the round-2 body is kept as body.round2.md. style-check: 0 FAIL, 4 WARN (the lead WARN is gone). The 3 W11 WARNs are the steps' paths and values and the version line, which the steps need to stay runnable. The S6 semicolon is in the unchanged workaround sentence that rounds 2 and 3 kept. The item was updated in place at 09:10 UTC with round 3 in council_record and models.review/text updated.
- Models in this run: Claude Opus 5.5 (this lane: plan addendum, edits, responses, item, summary; also prose_writer's drafting run); GPT 6.3 Astra (round-3 cut and reader).

| issue | this run | council result | queue item |
|---|---|---|---|
| Whonix/qubes-whonix#10 | opening rewritten for the hold | prose round 3 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-qubes-whonix-10.json (updated 09:10 UTC) |
| mirage/mirage-qubes#83 | posted 08:09 UTC, nothing to do | round 3 clean (earlier) | done/ |
| mirage/mirage-qubes#85 | posted 08:09 UTC, nothing to do | round 2 clean (earlier) | done/ |
