# SUMMARY: XEN-QI-W-11 (item XEN-QI-11-issue)

A new-issue item for QubesOS/qubes-issues is queued as `R/JUDGE-QUEUE/items/XEN-QI-11-issue.json` (R = /srv/qubes-lab/runs/completion-20261212). Nothing was posted.

| Field | Value |
|---|---|
| Title | `HVM qube with a passed-through MSI-X device can crash the host [bug:mid]` (the judge's title, unchanged) |
| Template | Bug report (Markdown template), P: default, matching the `:mid` tag |
| Body | `R/XEN-QI-W-11/planned/body.md`, sha256 8383a86adf04da109b5e1a79c082b3891b5af451e4cb2d1e3eecb6ece516dc93, identical to `R/COUNCIL/XEN-QI-11-issue/round-1/cut-body.md` |
| Facts | `R/XEN-QI-W-11/FACTS.md`, the judge's FACTS-11.final.md unchanged (sha256 54b17b0e63783e9f7755adfd3d9b8353210657527a2f1b4f01de99dd31182eaa) |
| Priority judge row | `R/XEN-QI-PRIO-20261221/PRIORITY.tsv`, item 11 |
| @ben-grande mention | no (judge's decision) |
| Proof | https://github.com/faycalbaklouti/qubes-os-security-lab/blob/583df300cd011b8445a5e78475debf73ca7a2725/proofs/xenproject__xen__msix-desc-free-race/README.md |

## What happened

PLAN.md chose the full six-heading template, with the grounds first and "No security impact demonstrated" in the Brief summary. `prose_writer.py` gave no text twice: four model routes answered 404, then the rerun was refused by the model's cyber safeguards. The writer gate still names Claude Opus 5.5 as the only writer. So this lane's own session, running on that model, wrote body.md from FACTS.md only, following WRITER-CARD.md and the description skill. The lane opened no proof page, log, source file, advisory or other issue.

Council round 1 (`--kind issue`) was clean. GPT 6.3 Astra made 8 cuts and its reader test left 0 open points. The cut text is the final body, with no fact restored and no sentence removed. The two sentences the reader would skim stay, because the brief requires them: the proof's command names and the upstream refs. Every point is answered in `round-1/RESPONSES.md`.

Style check (`--kind issue --repo QubesOS/qubes-issues` with the title): 0 FAIL, 0 WARN. Two low INFO hints are left on purpose, with the reasons in NOTES.md.

Duplicate check: none found in submissions.md, the GitHub snapshot, the queue (items, claimed, done, held) or COUNCIL. The fact sheet's own qubes-issues search found only unrelated reports.

## Models per step

This lane's transcript (`out.jsonl`) has 105 assistant messages, all from anthropic/claude-opus-5-5. 14 of them ended in cyber-safeguard declines with no output. No other model family answered in this lane.

| Step | Model |
|---|---|
| Finding, lab runs, test builds, source check | other lanes, not this one; the models are on the proof page (not opened here) |
| Fact sheet, kind and priority, title | priority judge XEN-QI-PRIO-20261221 (its own records) |
| Plan (PLAN.md) | anthropic/claude-opus-5-5 |
| Text (body.md) | anthropic/claude-opus-5-5, this lane's session; `prose_writer.py` produced no text |
| Council round 1, cut pass and reader test | openai/gpt-6.3-astra |
| Duplicate check, copies, queue item, this summary | anthropic/claude-opus-5-5 |

## Open points for the judge

1. The body has no fold with the observed crash lines (description skill D3.7). This lane may read only the fact sheet, so it couldn't quote them, and the proof link carries the logs. A fold added from the proof page needs its own review by another model family.
2. "I reported this bug to security@xenproject.org on 17 Dec, in public from the start" and "No acknowledgement on record as of 21 Dec" come from the fact sheet's "Xen security report" line. Check them against the tracker record.
3. The advisory link (advisory 85, at the same tracker commit as the proof) backs the one-vCPU sentence.
4. The disclosure names Claude Opus 5.5 as the writer and GPT 6.3 Astra as the reviewer. Its clause about the test runs, test builds and source check should match the proof page's per-step table.
