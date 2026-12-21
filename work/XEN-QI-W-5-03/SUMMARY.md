# SUMMARY: XEN-QI-W-5-03

The new-issue item is queued: `JUDGE-QUEUE/items/XEN-QI-5-03-issue.json`. It is a Minor bug report on QubesOS/qubes-issues titled "Compromised stub domain can crash Xen with a zero-vector multi-MSI request [bug:low]". The text was written by this lane's Claude Opus 5.5 session, because the clean-context writer (`prose_writer.py`) was declined four times by the provider's cyber filter. It went through three council rounds with GPT 6.3 Astra, all clean.

## What is queued (R = /srv/qubes-lab/runs/completion-20261212)

| File | sha256 |
|---|---|
| R/XEN-QI-W-5-03/planned/body.md | d1175ae56e005c6283ba727b9669d46526e011953153e906f1dee8ceca3937c4 |
| R/XEN-QI-W-5-03/planned/title.txt | 9d805dc579f7cd7fc11e488ead7581261da11df9a1b54c3ec67f461ad9b416b0 |
| R/XEN-QI-W-5-03/FACTS.md (byte-identical to R/XEN-QI-PRIO-20261221/FACTS-5-03.final.md) | 7160babad9c0929be7811a5cd8d9b5652857b1a363f4508b403b74c041c83a29 |

The item has kind `new-issue`, target `QubesOS/qubes-issues`, template "Minor bug report (Markdown template)", `"priority": "security"`, an empty `not_before` and the proof link from the brief (tracker commit 583df300). Its notes name the priority judge's row: R/XEN-QI-PRIO-20261221/PRIORITY.tsv, item 5-03. I checked the item on the lab host after writing it: the planned hashes match, the title file equals the title, FACTS.md matches the judge's file, the disclosure is the last body line, and every council round and answer file exists.

There is no duplicate (NOTES.md, 09:05Z, re-checked in the queue dirs at 11:14Z). No @ben-grande mention, as the brief and FACTS.md say. No proof-for-publish folder, since the proof page is already published.

## Steps and models (from this lane's transcript)

| Step | Model |
|---|---|
| Facts, kind, priority, template and title | priority judge XEN-QI-PRIO-20261221 (its own records; this lane read only FACTS.md) |
| Finding, live tests, proof page | earlier audit lanes, not in FACTS.md; take them from the proof page's per-step list |
| Duplicate check, PLAN.md, the writer fact subset, body.md, restorations, the three RESPONSES.md, queue item, this summary | anthropic/claude-opus-5-5: all 172 assistant messages of this session. 14 turns stopped by the provider's cyber filter (08:57Z to 10:14Z) were run again on the same model; no other family answered. |
| Text attempts with `prose_writer.py` (4 runs) | anthropic/claude-opus-5-5 in the clean-context writer, declined by the cyber filter every time, so no text came from it |
| Council rounds 1 to 3, cut critic and reader | openai/gpt-6.3-astra (council.py counts a run only when its transcript shows the assigned model) |

The disclosure line matches this: "Written with AI assistance: AI tools found the bug, ran the crash tests and checked the upstream source, and Claude Opus 5.5 wrote this report, which GPT 6.3 Astra reviewed."

## How the text was made

1. PLAN.md chose option B: the six template headings filled from FACTS.md, near the size of human reports.
2. `prose_writer.py` ran four times: three times on FACTS.md (09:06, 09:08, 10:12), then once on `FACTS-writer.md`, a subset of FACTS.md that keeps only what the text needs (10:53). All four writer sessions were stopped in their first answer, once after 27 output tokens, so the filter probably reacts to the facts themselves, not to the draft.
3. The fallback was the one lane XEN-QI-W-9 used: this session wrote body.md from FACTS.md, following the writer card and the brief's section rules.
4. In round 1 (body and title), 7 of 9 body cuts were accepted. Two facts the brief requires were restored: `sys-usb-dm` and the script names. The title had 0 cuts.
5. In round 2, 4 of 6 cuts were accepted, and the same two facts were kept for the same reason.
6. Round 3 was the last allowed. 6 of 8 cuts were accepted and 2 were rejected as claim changes. One would have claimed that sys-net and sys-usb have an MSI-capable device. The other would have dropped "the only effect is a crash", the reason the item isn't a security issue. The final body is the round-3 cut text with those two sentences as in the round-3 input, so the critic saw every sentence (checked by script).

Every answer and its reason is in COUNCIL/XEN-QI-5-03-issue/round-{1,2,3}/RESPONSES.md on both hosts (same sha256).

## Style check

`style-check --kind issue --repo QubesOS/qubes-issues --title "<title>" body.md` gives 0 failures and 2 warnings, with 361 visible words (human median 144, p75 225, for information).

- W11 on the Steps to reproduce sentence: the brief requires the names of the commands the proof runs, and those are five file names.
- S6 on the disclosure: it is one sentence by rule (description skill D2.1).

## For the orchestrator and the judge

- The body has no observed-trace fold (description skill D3.7), and the pre-judge held XEN-QI-5-05 for that once. This lane may read only FACTS.md, which has no verbatim log line beyond the crash line quoted under Actual behavior. If the pre-judge asks for the fold, the 5-05 hold fix applies: an orchestrator decision takes the decisive lines from the proof logs at tracker commit 583df300 (the shipped-hypervisor crash and the `-EDOM` result of the rebuild with the count check), then one council round.
- `prose_writer.py` breaks out of its route loop on the first cyber-filter error. So the second route (`ai-gateway-anthropic/claude-opus-5-5`) was never tried for this item. That is noted only; this lane didn't change the tool.
- The council's reader asked twice who reports the bug upstream. FACTS.md records that it isn't reported to the Xen Project and why (the Xen contributor guide treats device-model bugs as ordinary public bugs), and the text says so. Whether to send it upstream is a separate decision.

## Files

Lane dir on the lab host, R/XEN-QI-W-5-03: FACTS.md, FACTS-writer.md, PLAN.md, NOTES.md, SUMMARY.md, STATUS, planned/body.md, planned/title.txt. Council: R/COUNCIL/XEN-QI-5-03-issue/round-{1,2,3} (and /srv/lanes/council/XEN-QI-5-03-issue on aws2). Writer logs: /srv/lanes/XEN-QI-W-5-03/tmp/prose_writer*.log on aws2.


## Hold fix 1 (21 Dec 2026, 11:35-11:39 UTC)

The pre-judge held XEN-QI-5-03-issue in automatic round 1 because it had no observed-trace fold (D3.7). The orchestrator granted the fix in ORCHESTRATOR-DECISIONS.md (11:33 UTC).

- The five lines the judge quoted were copied byte for byte with `grep -F -m1` from the proof logs at tracker commit 583df300: four from shipped-hypervisor/logs/shipped-build.log and one from shipped-hypervisor/logs/test-build-all-seven.log. Each grep matched (rc 0). Nothing else in the logs or the proof was read.
- They went into one `<details><summary>Observed trace (decisive lines; full logs on the proof page)</summary>` fold under Additional information, before "No workaround known.", with the shipped build's lines first. Nothing else changed: a diff against the previous body (sha256 d1175ae5...) shows only the fold.
- The style check gave 0 failures and 2 warnings (the same W11 and S6 as before; see NOTES.md).
- Council round XEN-QI-5-03-issue-body round 1 was clean: openai/gpt-6.3-astra did the cut and reader passes, and the reader was ok. All 5 cuts were rejected because they fell outside the granted one-fold change or removed required facts (RESPONSES.md in /srv/qubes-lab/runs/completion-20261212/COUNCIL/XEN-QI-5-03-issue-body/round-1).
- Re-queued: planned/body.md has sha256 db999b4677e339d2dd85e7a85bc13dfcbe7ffc0a8a04864477c25071cc63f3e1, and the item file was updated in place (newer than its hold). The next judge should redo the anonymous qubes-issues duplicate search, which hit the rate limit at the earlier reads.

Models for this step: anthropic/claude-opus-5-5 (this lane session) copied the lines, wrote the fold and RESPONSES.md, and updated the item. openai/gpt-6.3-astra ran the council round (cut and reader).
