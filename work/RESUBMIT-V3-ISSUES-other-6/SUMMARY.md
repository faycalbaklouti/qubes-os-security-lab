# RESUBMIT-V3-ISSUES-other-6: summary

Lane model: anthropic/claude-opus-5-5 for every assistant message of this session (no refusal fallback seen). The earlier attempt (attempt-1) exited on EMFILE before writing anything; this run started fresh. No VMs, builds or lab jobs were started.

skills loaded: qubes-submission-council qubes-description-quality clear-human-communication (see NOTES.md for the time).

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [Whonix/qubes-whonix#10](https://github.com/Whonix/qubes-whonix/issues/10) | written: symptom, steps, base-run fold, proposed fix #11; title kept | plan round 1 blocking (GPT 6.3 Astra, answered), prose round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-qubes-whonix-10.json |
| [Whonix/whonix-firewall#21](https://github.com/Whonix/whonix-firewall/issues/21) | written: symptom, runnable commands, limit to the gateway interface, proposed fix #22; new symptom title | plan round 1 blocking (answered), prose round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-whonix-firewall-21.json |
| [freedomofpress/securedrop-workstation#2070](https://github.com/freedomofpress/securedrop-workstation/issues/2070) | written in the repository bug template; legoktm's comment quotes nothing, kept untouched; new symptom title | plan round 1 blocking (answered), prose round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-securedrop-workstation-2070.json |
| [mirage/mirage-qubes#83](https://github.com/mirage/mirage-qubes/issues/83) | written: the four bugs #84 proposes to fix, bare-metal fold, pointer to #85; new title | plan round 1 blocking (GPT returned nothing, Gemini 4 Neon critiqued; answered), prose round 2 clean, one fact restored after the cut | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-83.json |
| [mirage/mirage-qubes#85](https://github.com/mirage/mirage-qubes/issues/85) | written: same four questions, evidence status corrected, live fold; title kept | plan round 1 blocking (answered), prose round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-other-6-mirage-qubes-85.json |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-other-6-<repo>-<number>/round-{1,2}/ with SUMMARY.md and RESPONSES.md in every round. Each final body is the round-2 cut text; changes after the cut are listed in that round's RESPONSES.md (whitespace in #85 and #2070, one restored test-scope phrase in #83).

No duplicate work: each issue is ours and already has our open PR (#11, #22, #2071, #84); nothing new was opened or queued besides the five in-place edits. Kind tags unchanged; no change proposed.

## Style-check warnings (0 FAIL on all five)

- lead names code (#10, #21, #2070, #83): the first sentence names the service, command or branch a maintainer greps for; the plain symptom follows in the same paragraph, and the council reader restated the lead correctly each time.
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
