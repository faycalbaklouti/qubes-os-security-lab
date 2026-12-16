# PLAN: answer the pre-judge hold on QubesOS/qubes-issues#11330 (16 Dec)

skills loaded: qubes-submission-council, qubes-description-quality, clear-human-communication 2026-12-16T08:10Z

## Problem

The queued body's release line reads "R4.3, qubes-gui-daemon-4.3.20-1.fc41 (4.3.18-1 fails the same assertion)." No page the body links shows 4.3.18: the proof page and run.txt cover stock 4.3.20 only, and the #191 proof page tests 4.4.0 builds.

## Evidence

- The only 4.3.18 evidence is the old trace traces/29-live-gui-11316-11330ab-pre-and-post-fix.txt at tracker commit d99ad3fb. It shows the empty-element case only (`c:1,,2`, exit 134, assertion at xside.c:4367). It has no 4.3.18 run of the 1000-value case.
- The earlier round-4 plan chose a short issue that points to the fix PR QubesOS/qubes-gui-daemon#191 (maintainers' steer, 12 Dec: the PR carries the explanation).

## Options

1. Drop the parenthetical. The line becomes "R4.3, qubes-gui-daemon-4.3.20-1.fc41." It removes words and adds none. The reader loses that an older build fails too, Both failures were reproduced on 4.3.20-1.fc41, so that build is enough to reproduce, and the fix targets main.
2. Link the old trace from the release line. It keeps the fact, but puts a second permalink in a one-line field and points to a trace that covers only one of the two cases. "the same assertion" would need care so it isn't read as covering the malloc abort.
3. Move the 4.3.18 fact into Additional information with the link. It costs a new sentence and one more link for a fact that doesn't help reproduce either failure. The older trace covers only the empty-element case.

## Maintainers' preference

Release lines on qubes-issues are short: the three example issues filed with the same template (QubesOS/qubes-issues#11250, #11298, #10819) give only the release in that field. ISSUES.md section 1.3 and a maintainer's request for the installed package version in QubesOS/qubes-issues#11086 support adding the tested package version, and nothing beyond it. That favours option 1.

## Choice

Option 1: drop "(4.3.18-1 fails the same assertion)". The rest of the body stays byte for byte as queued (round-4 cut text with PROOF_URL already replaced by the 135db2a permalink). Title unchanged.

## Process

Rounds 1-4 of the main item are used (council.py refuses rounds above 4). This plan runs as item RESUBMIT-V3-ISSUES-qi-8-qubes-issues-11330-holdfix round 1 (--kind plan), and the changed body with the unchanged title as round 2 (--kind issue) of the same item. The 06:42Z decision line concerns 11396 only. The pre-judge asks for an orchestrator decision line naming this change. The lane can't write that line, so the queue item's notes ask the orchestrator for it.

## Decision after round 1

Option 1, as above. The critic's blocking point is answered in round-1/RESPONSES.md: title and body go into the prose round, and the decision line is requested from the orchestrator in the item's notes.
