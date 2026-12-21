# XEN-QI-W-2 summary

One new-issue item for QubesOS/qubes-issues is queued for the judges: `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/XEN-QI-2-issue.json`. Nothing was posted.

| Field | Value |
|---|---|
| Title | Compromised stub domain can leave a freed page mapped in its HVM qube [sec:high] |
| Template | Bug report (Markdown template), so `P: default`; item priority `security` |
| Body | `XEN-QI-W-2/planned/body.md`, sha256 d1d22eb2e74db7bbd57ddc417458b9274a195e7f6cf27704a617eb0ba2909e23 |
| Facts | `XEN-QI-W-2/FACTS.md`, byte-identical to `XEN-QI-PRIO-20261221/FACTS-2.final.md` |
| Priority judge row | `XEN-QI-PRIO-20261221/PRIORITY.tsv`, item 2 |
| Proof | the two published proof pages FACTS.md lists, linked in the body; this lane has no proof-for-publish folder |
| Order | file it before the #11325 issue-edit, so that the edit can link back (FACTS.md); noted in the item |

Duplicate check: not a duplicate. Our ioreq items cover other paths: #11325, #11422, the closed #11327 and qubes-vmm-xen#227/#228. No XEN-QI-2 entry existed in any queue directory before this one (details in NOTES.md).

## How the text was made

1. PLAN.md weighs three options and picks B: the security grounds and the effect in plain words first, and the code pointer under Additional information, as QSB Impact sections and maintainers' issues do.
2. `prose_writer.py` was refused twice by the model's cyber safeguards (claude-opus-5-5, exit 4). So the lane's own writer model wrote body.md from FACTS.md only. It opened no proof page, log, source file or other issue.
3. Council round 1 (`--kind issue --context FACTS.md`) ran with openai/gpt-6.3-astra as critic and reader. It made 12 cuts, the reader restated the lead, and the result was `RESULT: clean`. RESPONSES.md in `COUNCIL/XEN-QI-2-issue/round-1/` answers every cut and reader point. The final text is the cut text with one restored sentence (the brief's plain "what breaks for the user" sentence) and two skimmed sentences deleted. Every sentence in it appears word for word in the round's input or cut text.
4. style-check (`--kind issue --sec`) on the final text: 0 failures, 0 warnings, so no WARN needs an answer. The first run's four WARNs (S11, W11 and two S6) were fixed in the text before the round.

## Models per step (from this lane's transcript)

| Step | Model |
|---|---|
| Fact sheet, kind, priority and title (input to this lane) | priority judge XEN-QI-PRIO-20261221 (models in its own records) |
| Duplicate check, PLAN.md | anthropic/claude-opus-5-5 |
| Issue text (body.md) | anthropic/claude-opus-5-5 |
| Council round 1: cut pass and reader test | openai/gpt-6.3-astra |
| RESPONSES.md, final text, style check, queue item, this summary | anthropic/claude-opus-5-5 |

The transcript has 62 assistant turns, all on anthropic/claude-opus-5-5. Two of them were declined (stop=error) and ran again on the same model. No refusal-fallback model of another family answered. The disclosure line names Claude Opus 5.5 as writer and GPT 6.3 Astra as reviewer.

## For the judge

- The command names `expu19v_set_target` and `test-pv64-expu19v-ioreq-check` contain an old lane ID. They are the real names on the published proof page, and the brief asks for the command names.
- Round 1 cut 7 (`DELETE " in the guest"`) hit its first occurrence, in Expected, probably not the one in Actual. It is accepted as applied; the meaning stays clear.
- "I reported the bug publicly without a patch on 16 December" is the account's own report to security@xenproject.org (FACTS.md). The description skill (W10) uses "I" for the author's actions.


## Hold fix, 21 Dec 09:21 UTC

The pre-judge hold on XEN-QI-2-issue is answered, and the item has been updated in place (JUDGE-QUEUE/items/XEN-QI-2-issue.json).

| Hold point | What changed |
|---|---|
| Duplicate search hit the rate limit | The orchestrator's authenticated search (09:10 UTC) found no duplicate. It is recorded in the item's duplicate_search field. |
| Tag high vs mid | The title now ends in [sec:mid], per the second-family priority verdict. The Bug report template is kept. The Brief summary states the limits behind mid: no QEMU exploit shown, not run on Qubes OS, no cross-domain read or write on this path. |
| "I reported the bug publicly" | Now reads: reported to the Xen security team on 16 December, without a patch, and acknowledged that day. |
| Orchestrator's filing conditions | The body says this is upstream Xen code with no qubes-vmm-xen patch, that it was shown on upstream Xen nested in KVM and not on Qubes OS, and that #11325 is related, with a separate root cause. |

Council: plan round 2 blocked on 2 points, which are answered. Text round 3 came back clean. Style check: 0 FAIL, 1 WARN (W11, answered in NOTES.md).

### Models per step (this session, from its transcript: anthropic/claude-opus-5-5 throughout, no refusal fallback)

| Step | Model |
|---|---|
| Hold-fix plan | anthropic/claude-opus-5-5 |
| Plan critique, round 2 | openai/gpt-6.3-astra |
| Text revision | anthropic/claude-opus-5-5 |
| Cut pass and reader test, round 3 | openai/gpt-6.3-astra |
| Responses, style check, queue update | anthropic/claude-opus-5-5 |
| Facts and priority | XEN-QI-PRIO-20261221 and PRIORITY-qubes-issues-XEN-QI-2-issue (models in their own records) |

## Round-2 hold fix (2026-12-21, Claude Opus 5.5)

- The pre-judge found a wrong test name in Steps to reproduce: `test-hvm64-expu19v-ioreq-check`. The linked proof runs `test-pv64-expu19v-ioreq-check` (scripts/ioreq_run.sh, a PV stub domain). The orchestrator decided at 09:28 UTC to change only that one identifier, with no new council round. body.md now differs from the queued copy by that one line.
- Style check re-run: 0 failures, 1 warning. It is the same W11 that NOTES.md already answers.
- New body sha256: 11ad7f798c7b9ac1588ad4874bfeafb98a870e8051a0f182b0db8860c741e5a1. The item file was updated in place (sha256, notes, style_check, hold_fix, models.round2_hold_fix).
- Models for this step: anthropic/claude-opus-5-5 made the correction, ran the check and re-queued the item. No critic ran, as the orchestrator decided.
