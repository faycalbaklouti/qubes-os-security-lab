# SUMMARY: XEN-QI-W-1

The issue-edit item for QubesOS/qubes-issues#11325 is queued: `JUDGE-QUEUE/items/XEN-QI-1-edit.json` (kind `issue-edit`, priority `security`). It replaces the issue's whole body with the six template headings and changes the title to the priority judge's corrected one. Nothing was posted. The judges and post_apply do that.

R = /srv/qubes-lab/runs/completion-20261212.

| file | where | sha256 |
|---|---|---|
| new body | R/XEN-QI-W-1/planned/body.md | f2116934bf6c971bacd80815cc61026aebde9c95ed78f8c0b8ef19d3471a6d34 |
| new title (in the item's `title` key) | R/XEN-QI-W-1/title.txt | 783d84aa5252383e7f036e6206eb8a682a36ec40932e104f7112cc21a84925fa |
| facts, unchanged copy of XEN-QI-PRIO-20261221/FACTS-1.final.md | R/XEN-QI-W-1/FACTS.md | 719ae9e75d1b39d2c7c346bd5d5b349d6f3cb2bbfa7e52db6df84aa0e40c647c |
| plan | R/XEN-QI-W-1/PLAN.md | |
| lane notes (writer refusals, title conflict, WARN answers) | R/XEN-QI-W-1/NOTES.md | |
| council round 1 | R/COUNCIL/XEN-QI-1-edit/round-1 (SUMMARY.md, RESPONSES.md) | |

New title: `Compromised stub domain can keep a freed page mapped and reach other qubes' memory [sec:high]`

## Points for the judge

1. Title conflict. The brief said "the issue's current title, unchanged", but also "Keep the judge's title ... It has no component prefix". The fact sheet's corrected Decision and Title lines say to replace the live title, which carries the `xen-hypervisor:` prefix. I followed the fact sheet, and the item carries the new title. The live title already ends with `[sec:high]`, so the tag doesn't change. To keep the live title, drop `title` from the item and the verdict.
2. Writer route. `prose_writer.py` was declined twice by the model's cyber safeguards (claude-opus-5-5; work/writer.log and work/writer2.log). So the lane model, Claude Opus 5.5, wrote the body from FACTS.md only, under the writer card. It read no proof page, log, source file, advisory or other issue. No Gemini or GPT model wrote any part of the text.
3. Final text = the council's cut-body.md with one sentence deleted, the one the reader said they would skip ("This breaks Qubes OS stub-domain containment for HVM qubes."), because the summary's second sentence already gives the boundary. No fact was restored. RESPONSES.md answers every cut and reader point.
4. Re-check at post time: the report status ("As of 21 Dec, neither has replied"; the follow-up mail item XEN-11325-followup-mail is held), the Xen branch heads and the newest XSA. The fact sheet asks for a `Related: #<N>` line under Additional information if the XEN-QI item 2 issue is filed first. None was filed at queue time, so the body has no such line, and adding it needs a reviewed edit.
5. Not in the body, for lack of facts: a fold with the decisive trace lines (the fact sheet holds none, and the brief forbids reading the traces), and the observable of the patched run in trace 33 (the fact sheet gives none). The body links traces 23 and 33 and names their commands.
6. Duplicate check: no queue item in items, claimed, done, held, parked, prejudge, held-released or verdicts targets #11325 or uses this id (checked at 07:56 and again right before queueing). The items that mention 11325 are mails, plus one different new issue. docs/submissions.md lists #11325 as our own issue, and this item edits it in place.
7. Proof: every link points at tracker commit 583df300 (advisory 00a, traces 23 and 33, the patch), and the patch link replaces the old floating `blob/main` link. No proof-for-publish folder is needed.

## Style check

`style-check --kind issue --repo QubesOS/qubes-issues --title "<new title>" --sec planned/body.md`: 0 failures, 2 warnings (work/style-final.txt).

- WARN W12 possessive on "`sys-net`'s" (from the critic's cut): kept. It sits on a qube name, the fact sheet writes it the same way, and rewording it after the round would need another review.
- WARN S6 long sentence on the disclosure: kept, because the disclosure has to be one sentence (28 words, under the 35-word split line).

## Models per step

From this lane's transcript (out.jsonl: 41 assistant messages, all `anthropic/claude-opus-5-5`, no refusal fallback) and the council record:

| step | model |
|---|---|
| fact sheet (finding, verification, priority, fact check) | earlier lanes and the priority judge XEN-QI-PRIO-20261221; see their records |
| plan (PLAN.md) | anthropic/claude-opus-5-5 (this lane) |
| text, prose_writer.py attempts | claude-opus-5-5, declined twice by cyber safeguards, no text |
| text, body.md and title | anthropic/claude-opus-5-5 (this lane) |
| council round 1: cut and reader test on body and title | openai/gpt-6.3-astra (all four runs matched the assigned model) |
| responses, final text, queue item | anthropic/claude-opus-5-5 (this lane) |
| style check | style-check tool (mechanical) |

The body's disclosure line reads: "Written with AI assistance: AI analysed the bug, ran the live tests and wrote the patch, and Claude Opus 5.5 wrote this text, which GPT 6.3 Astra reviewed."

STATUS: done: issue-edit item queued


## Hold fix, 21 Dec (resume, fresh session on anthropic/claude-opus-5-5)
Hold: the edit dropped the live #11325 body's before and after trace folds and the after-run result (verdicts/XEN-QI-1-edit.json, 08:37Z).
Fixed: Steps to reproduce now carries one sentence on the after-run result (no stale mapping, PROBE_MAPPED=0; sys-net and sys-usb kept running, sys-net still passed traffic), plus two short folds. The Before fold has 7 lines and the After fold 10. A script copied them from the live body's two folds and checked all 17 verbatim. The rest of the judged body is unchanged apart from the round-2 cuts. The title is unchanged.
Council round 2 ran with the live body as context and came back clean (openai/gpt-6.3-astra); RESPONSES.md is in COUNCIL/XEN-QI-1-edit/round-2. The style check gave 0 failures and 3 warnings, answered in NOTES.md.
Re-queued: JUDGE-QUEUE/items/XEN-QI-1-edit.json, body sha256 3ce02405dde87136502740cb1d4db8d0769dca08f8408ed2787aa6fc72533cee.

Models per step (this session's transcript: anthropic/claude-opus-5-5 only):
| step | model |
|---|---|
| choose and copy fold lines (script), after-run sentence, PLAN hold-fix section | anthropic/claude-opus-5-5 |
| council round 2 (cut and reader, body and title) | openai/gpt-6.3-astra |
| RESPONSES, NOTES, item update | anthropic/claude-opus-5-5 |


## Hold fix 2, 21 Dec (fresh session on anthropic/claude-opus-5-5)
Hold (verdicts/XEN-QI-1-edit.json, 11:51Z): the report history predated the 21 Dec follow-up, and the Related: #11435 line was missing.
Fixed under the orchestrator's decision of 11:59 UTC. The report-history paragraph now gives the 2 Dec report, the 10 Dec follow-up with the patch, the 21 Dec follow-up, and no reply to any of them as of 21 Dec (the claim is narrowed to the report thread, which is what the mailbox check covers). The xen-devel post of 11 Dec stays. One new line, "Related: #11435, a second ioreq path that the Xen 4.19.6 patch doesn't fix.", follows the workaround line. Nothing else in the body or the title changed.
Council: round 3 (plan) blocked on the reply claim, which was fixed. Round 4 (issue, granted past the cap by the orchestrator, recorded in GRANT-ROUND-4) came back clean. Style check: 0 failures, 3 warnings, the same as before.
Re-queued: JUDGE-QUEUE/items/XEN-QI-1-edit.json, body sha256 85ebf20e8236e5619f93cfe327762b98ac7b4c6c3b039c2dfb7ccb1cfe5986da.

Models per step (this session's transcript: anthropic/claude-opus-5-5 only):
| step | model |
|---|---|
| PLAN hold-fix-2 section, changed sentences, RESPONSES, NOTES, item update | anthropic/claude-opus-5-5 |
| council round 3 (plan critique) | openai/gpt-6.3-astra |
| council round 4 (cut and reader, body and title) | openai/gpt-6.3-astra |
| style check | style-check tool (mechanical) |
