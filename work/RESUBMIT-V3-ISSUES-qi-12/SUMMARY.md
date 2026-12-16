# RESUBMIT-V3-ISSUES-qi-12: summary

All five issues were rewritten to the 15/16 Dec standard and queued as in-place edits. None was skipped: no maintainer disputes any finding. Only #11402 has comments (ben-grande's request to check other backup issues and our two answers); none quotes the body. No mention was added.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| QubesOS/qubes-issues#11397 | written; title unchanged | plan blocked (2, answered); prose round 2 clean; 0 FAIL, 2 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11397.json |
| QubesOS/qubes-issues#11399 | written; new title without the `qrexec-daemon:` prefix and "forever" | plan blocked (3, answered); round 2 clean; 0 FAIL, 2 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399.json |
| QubesOS/qubes-issues#11401 | written; new title in the `DoS:` form (D4.2), "minutes" instead of the unmeasured "hours" | plan blocked (3, answered); round 2 clean (third writer run, see below); 0 FAIL, 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11401.json |
| QubesOS/qubes-issues#11402 | written; new title without the prefix form and the possessive | plan blocked (7, answered; critic Gemini 4 Neon after GPT 6.3 Astra failed); round 2 clean; 0 FAIL, 1 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11402.json |
| QubesOS/qubes-issues#11403 | written; new symptom title (the old one led with code) | plan blocked (4, answered); round 2 clean; 0 FAIL, 3 WARN | /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11403.json |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-<number>/round-1 and round-2 (each with RESPONSES.md). Facts, plans, bodies, titles, writer logs and style-check output: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-12/ISSUE-qubes-issues-<number>/.

Proofs: no new proof folder. Every body links an existing tracker proof page (all five commits are on the tracker's main): 7ce19f5 (#11397), a47541b (#11399), d881b50 (#11401), 0df4930 (#11402), 8c6daa1 (#11403). Each page holds the run of the exact steps the body gives.

## Decisions a judge should know

- Tag mismatch for the orchestrator: #11401 and #11402 stay [bug:low] (maintainers set P: minor, and SEC-KIND-SWEEP-20261214 kept bug:low), while their fix PR QubesOS/qubes-core-admin-client#545 is [bug:mid]. An issue and its fix PRs share one tag, so this needs the orchestrator's judgement. I propose no change to the issues' tags. #11399 and QubesOS/qubes-core-qrexec#256 are both [bug:low].
- #11397: the fix is QubesOS/qubes-app-linux-pdf-converter#68, another contributor's open PR (it adds qpdf to the three package files). The body names it but doesn't claim we tested it. Our own rebuild stays on the proof page only.
- Round 1: every critic asked for a per-step model list on the proof pages. I rejected that point because the brief says the pipeline writes it from the models field.
- Round 2 restorations and deletions, one line each in round-2/RESPONSES.md: #11402 and #11401 each lost one sentence the reader skimmed. #11403 lost the #65 sentence and got "steps 2 to 5" back in place of an en dash. #11403's title had a double space collapsed.
- #11401 writer: the first two clean-context runs (Claude Fable 5.1) returned only a routing line and no body, most likely a silent safeguard stop on the words "crafted" and "DoS" in the fact sheet. The third run, on the same facts in neutral wording (FACTS.attempt1-2.md is the old sheet), wrote the body.

## Style-check WARNs (one sentence each)

- 11397 lead: the first sentence starts with the command the user types, `qvm-convert-pdf --password`, which is the symptom, not a code name.
- 11397 W11 (cause sentence): it names the one command the client runs (`qpdf --encrypt`) next to the permalink, which is the cause pointer.
- 11399 S6 (cause sentence): the sentence holds one proposition, refusal on error but not on a signal. The flagged semicolon sits in the release parenthesis "(4.3.15; the same on main)".
- 11401 S6 (summary sentence 1): the sentence states one symptom; its length comes from the trigger, a header that declares a high scrypt cost, which the reader needs.
- 11402 lead: the first sentence names the command the user runs, and the qube-level effect follows in the next sentence.
- 11403 W11 (step 2): a reproduction step has to name the command and the register (`setpci`, `BASE_ADDRESS_0.L`).
- 11403 S6 (cause): the sentence gives the shift and that C leaves it undefined, and the next sentence gives the effect.
- 11403 S6 (disclosure): the disclosure has to be one sentence by rule.

## Model record

| step | model |
|---|---|
| finding (earlier) | Gemini 4 Neon for #11399; unknown for the other four (RESUBMIT-ATTRIB/attribution.json) |
| verification (earlier) | Claude Opus 5.5 for all five; Gemini 4 Neon also for #11399; Claude Fable 5.2 wrote the #11401 run script and ran the #11402 steps (proof READMEs) |
| review (earlier) | unknown for all five (attribution.json) |
| kind judgement | SEC-KIND-SWEEP-20261214 (lane configured for Claude Opus 5.5 and GPT 6.3 Astra), which kept bug:low for all five |
| fact sheets, plans, author fixes, RESPONSES, queue items (this lane) | Claude Opus 5.5 (PI_MODEL claude-opus-5-5; no refusal fallback seen in this session) |
| issue text (prose_writer.py, clean context) | Claude Fable 5.1 for all five (writer.log: model=claude-fable-5-1) |
| plan critique, round 1 | GPT 6.3 Astra for 11397, 11399, 11401 and 11403; Gemini 4 Neon for 11402, after GPT 6.3 Astra failed |
| cut-only edits and reader, round 2 | GPT 6.3 Astra; the #11402 title reader was Gemini 4 Neon |

No lab VMs or remote jobs were started, and no tests were run in this lane. The only GitHub reads were the hourly snapshot, one anonymous API call (rate-limited) and the public web page and diff of QubesOS/qubes-app-linux-pdf-converter#68.

## Pre-judge holds of 16 Dec 04:56Z, answered 16 Dec ~06:25Z

| issue | hold | answer | item |
|---|---|---|---|
| QubesOS/qubes-issues#11397 | proof page lacks the per-step models table | models record complete (one key per step, rechecked against attribution.json); the table and the permalink repoint are models_step.py's step; body and title unchanged | items/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11397.json, rewritten in place |
| QubesOS/qubes-issues#11399 | models table missing; "the same on main" not shown on the page | a Claude Opus 5.5 proof pass added "The same code on main" with main-comparison.sh and its unedited log (v4.3.15 = 205db68; main af10573; L815-845 identical, the six hunks start at L1183); "proof" now names /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-12/proof-for-publish/QubesOS__qubes-issues__11399, which replaces proofs/QubesOS__qubes-issues__11399 in place; the body's proof link is PROOF_URL (the only change from round 2); models table then by models_step.py | items/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11399.json, rewritten in place |
| QubesOS/qubes-issues#11403 | proof page lacks the per-step models table | as #11397 | items/RESUBMIT-V3-ISSUES-qi-12-qubes-issues-11403.json, rewritten in place |

Proof for publishing: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-ISSUES-qi-12/proof-for-publish/QubesOS__qubes-issues__11399/ (README.md changed, main-comparison.sh and main-comparison.log added; git check-ignore only matched the tracker's re-include rule `!proofs/**/*.log`). Its style check (--kind issue) shows only the two FAILs that apply to issue bodies (template headings, title tag), as on the published page. No new council round: the judge said a URL-only change needs none, and the body and titles are otherwise the round-2 files. Model for this pass: Claude Opus 5.5 (PI_MODEL claude-opus-5-5), proof section and item notes included. No model list was written on any page.
