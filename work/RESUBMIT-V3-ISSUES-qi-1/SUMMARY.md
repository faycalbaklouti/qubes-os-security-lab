# RESUBMIT-V3-ISSUES-qi-1

Rework of our open issues QubesOS/qubes-issues#11318, #11319, #11325, #11350 and #11351 to the 15/16 Dec standard. skills loaded: qubes-description-quality, clear-human-communication, qubes-submission-council (writer card /srv/lanes/WRITER-CARD.md) 2026-12-16 01:33 UTC.

| issue | written or skipped and why | council result | queue item |
|---|---|---|---|
| [#11318](https://github.com/QubesOS/qubes-issues/issues/11318) | written; new title without prefix, points to qubes-core-admin#1000; then, as the orchestrator's priority judge decided (PRIORITY-11318/VERDICT.md), tag [sec:mid] and "named disposables" in title and lead | round 1 clean (GPT 6.3 Astra cut + reader); round 2 on the changed text clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11318.json |
| [#11319](https://github.com/QubesOS/qubes-issues/issues/11319) | written; new title, [sec:mid] kept, points to qubes-core-admin#999 | round 1 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11319.json |
| [#11325](https://github.com/QubesOS/qubes-issues/issues/11325) | skipped: prose_writer.py returned no text in four runs (empty, two hangs, then a 1800 s timeout on the first route that crashed the script before its route retry, because `run_writer` doesn't catch `subprocess.TimeoutExpired`); the current body stays; see ISSUE-qubes-issues-11325/STOPPED.md | not run | none |
| [#11350](https://github.com/QubesOS/qubes-issues/issues/11350) | written; nobody quoted the body; marmarek's last word (no QSB for community templates) noted, kind stays sec | round 1 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11350.json |
| [#11351](https://github.com/QubesOS/qubes-issues/issues/11351) | written; new title, [sec:high] kept, points to qubes-gui-daemon#193 | round 1 blocking (what the change does), round 2 clean | JUDGE-QUEUE/items/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-11351.json |

Council records: /srv/qubes-lab/runs/completion-20261212/COUNCIL/RESUBMIT-V3-ISSUES-qi-1-qubes-issues-<N>/ (each round has SUMMARY.md and RESPONSES.md). After each clean round I restored only required facts the cuts removed (the D4.1 grounds "what was shown" and, on #11351, "what they control"); every restoration is quoted in that round's RESPONSES.md.

## Style checker

All four queued bodies: 0 FAIL. WARNs: #11318, #11319, #11350 none. #11351 one, W11 on step 3: it names the three GUI protocol messages a tester has to send, so the identifiers stay.

## Checks done

- No duplicates: these are edits of our own open issues; no other open queue item targets them (the 14 Dec items for #11318 and #11319 are held and never posted; XEN-11325-RFC is a held mail).
- Nobody quoted any of the five bodies; #11318, #11319, #11325 and #11351 have no comments. On #11350 the only quote is of besendorf's comment.
- No finding is disputed: on #11350 an Arch Linux maintainer confirmed the regression, and marmarek's word rules out a QSB, not the kind.
- No mentions were added.

## Open

- #11325 needs one writer run that returns text. The ai-gateway route (`ai-gateway-anthropic/claude-opus-5-5`) was never reached for this item, so it is the next one to try. FACTS.md is ready; the next writer should point to the xen-devel post, not our patch file (marmarek on QubesOS/qubes-vmm-xen#227).
- Follow-up for the shared tool, not changed from this lane: prose_writer.py exits 1 on any first-attempt timeout and skips its retries, in every lane.

## Models (this lane)

| step | model |
|---|---|
| fact sheets, checks, restorations, queue items | Claude Opus 5.5 (this session; part of it ran through the ai-gateway route of the same model after a provider retry) |
| issue text | Claude Opus 5.5 via prose_writer.py (MODEL.txt: claude-opus-5-5) |
| cut and reader rounds | GPT 6.3 Astra |
| earlier steps | from RESUBMIT-ATTRIB/attribution.json, in each item's models field |
