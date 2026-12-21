# XEN-QI-W-5-05 summary

Result: a new-issue item is queued at `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/items/XEN-QI-5-05-issue.json` (sha256 8f67417c4de529f5fd385adae4313f1535bd304ba150238159f7c9e45bc7b7bd). Nothing was posted.

Target: QubesOS/qubes-issues, "Minor bug report (Markdown template)" (P: minor), no @ben-grande mention. Title: `Compromised stub domain can crash Xen when its qube has an MSI-only PCI device [bug:low]`, the priority judge's title, which the council left unchanged.

## Files on the lab host

| file | sha256 |
|---|---|
| `XEN-QI-W-5-05/planned/body.md` (the six template headings, disclosure last) | a13f049541df2f3093e170224f3fb1d2b4b3c9f19723603cab38e6ce3fb89e75 |
| `XEN-QI-W-5-05/planned/title.txt` | 288875f1fc5196c173b9b5881fc2d4bf975e4b6b121446e8caff35f8eb5b71ac |
| `XEN-QI-W-5-05/FACTS.md` (byte-identical to `XEN-QI-PRIO-20261221/FACTS-5-05.final.md`) | 1d80c11fc0561fa7ff68f9914d337bc651f0f382ead1f72979aa5a528fc95cdb |

`PLAN.md` and `NOTES.md` (duplicate check, edits, style-check answers) are next to them, and so is `body.writer.md`, the writer's untouched draft. The council record is in `COUNCIL/XEN-QI-5-05-issue/round-1/`: `SUMMARY.md` says `RESULT: clean`, and `RESPONSES.md` answers every cut and reader point.

## What happened

1. The priority judge's fact sheet was copied unchanged. This lane read no proof page, log, source file, advisory or other issue, and did no web search.
2. The duplicate check found nothing. `docs/submissions.md` (04:05Z), the GitHub snapshot (08:44Z, 231 items) and every JUDGE-QUEUE dir have no item about this bug, and the priority judge's qubes-issues search found only the unrelated closed #3609.
3. `prose_writer.py` wrote the draft. Before the council I moved the title line out of the body, used the fact sheet's exact wording in three places, replaced "nested lab" with the environment (D6 row 8), and reworded sentences for the D0 checks. NOTES.md lists each edit.
4. Council round 1 came back clean: 8 cuts on the body, none on the title, and the reader restated the lead. I took the cut text and restored one sentence, the "QEMU is already compromised" precondition, in the council input's exact wording. It is the precondition that carries the low severity (FACTS.md, "Why bug:low").
5. style-check on the final text gave 0 failures and 2 warnings, answered below.

## Models per step

| step | model |
|---|---|
| facts, kind and priority | priority judge XEN-QI-PRIO-20261221 (models in its own records) |
| finding, live tests, proof page | earlier audit lanes, not recorded in FACTS.md; take them from the proof page's per-step list |
| plan, duplicate check | anthropic/claude-opus-5-5 |
| text draft | anthropic/claude-opus-5-5 (`prose_writer.py`, WRITER-OUT model=claude-opus-5-5) |
| edits before the council, restoration, RESPONSES.md, queue item, this summary | anthropic/claude-opus-5-5 |
| council round 1, cut and reader on body and title | openai/gpt-6.3-astra (every run ok, so every answer came from that model) |

The writer gate found Fable unavailable at the start, so the lane ran on Claude Opus 5.5 (`family.note`). All 55 assistant messages in this lane's transcript are anthropic/claude-opus-5-5. One attempt ended with a usage-policy stop, and the refusal fallback reran it on the same model. No other model family answered for this lane.

## Style-check warnings

- W11 (identifier density) on the Steps to reproduce sentence: the brief requires the names of the commands the proof runs, and file names can't be said in words.
- S6 (long sentence) on the disclosure: the rule makes it one sentence that names what the AI did and the models that wrote and reviewed the text.

## For the judge

- The issue has no fold with log lines. FACTS.md gives only the crash line's key words, so the decisive lines of `05-shipped-build.log`, `05-test-build-all-seven.log` and `05-reverted-build.log` stay on the proof page under bug 05. Adding such a fold is an edit that needs its own council round.
- The text calls the current R4.3 package 4.19.6-9.fc41 affected, as FACTS.md does, and says "tested on" only for the shipped 4.19.6-7.fc41. The reader asked how 4.19.6-9 was established, so check that line against the proof page.
- The body differs from the round-1 cut text by the one restored sentence (RESPONSES.md, cut 3).

## Hold fix 1 (21 Dec, pre-judge round 1)

The pre-judge held the item because the Brief summary claims a live crash but the body had no observed-trace fold. The orchestrator allowed it (ORCHESTRATOR-DECISIONS.md, 09:41 UTC). The body now has one fold at the end of Additional information, "Observed trace (decisive lines; full logs on the proof page)". It holds five lines of the shipped build's log and then two lines of the build with the check, each found with `grep -F -m1` at tracker commit 583df300 and copied byte for byte. The judge's "host and sys-net still running" isn't a log line, so it isn't in the fold. Apart from the fold, the only change is one disclosure clause, which now names Gemini 4 Neon because it reviewed the body in round 2.

The item file is updated in place: `JUDGE-QUEUE/items/XEN-QI-5-05-issue.json`, sha256 d303656bb5bd0bf9dce8a7d33de47c032fd0f1916a53ba4121112358e7d3c7b2, with the new `body_sha256` 89b389b5092964891b978fa57a5b6d805ccc4dc49647a53009c79798636ad4a7. The title and FACTS.md didn't change. Nothing was posted.

| step | model |
|---|---|
| line extraction, fold, plan addendum, disclosure clause, RESPONSES.md, queue update | anthropic/claude-opus-5-5 |
| hold-fix plan round (`COUNCIL/XEN-QI-5-05-issue-holdfix1-plan/round-1`) | openai/gpt-6.3-astra: 3 blocking points on text outside the fold, rejected with evidence |
| council round 2, body | ai-gateway/gemini/gemini-4-neon (GPT 6.3 Astra returned an empty answer): clean, 0 cuts |
| council round 2, title | openai/gpt-6.3-astra: clean |
| council round 3, body and title (disclosure clause) | openai/gpt-6.3-astra: clean, 0 cuts |

Style check on the final body: 0 failures, the same 2 warnings (W11, S6), answered above.

For the judge: round 3 was the last round the council allows. The plan round's blocking points went to RESPONSES.md as rejections rather than to a second plan round, because each one is about text that the orchestrator froze ("Change nothing else in the text").
