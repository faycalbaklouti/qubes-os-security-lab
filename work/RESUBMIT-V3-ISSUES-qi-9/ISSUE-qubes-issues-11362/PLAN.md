# Plan: body and title of QubesOS/qubes-issues#11362 (rework in place)

Author: anthropic/claude-opus-5-5. Body by /srv/lanes/prose_writer.py in a clean context from FACTS.md.

## Problem
In a Windows qube with Qubes Windows Tools, a standard Windows user can make qrexec-agent run the local side of an allowed qrexec call as SYSTEM or as another local account, because the request carries the account name chosen by the caller. The live body quotes a Wine model run (no live Windows), says "We verified", and has two long folds; since then a real Windows 11 qube on bare-metal Qubes OS 4.3.2 showed the result directly.

## Options for the text
A. Pointer issue: the six template headings; Brief summary says what the user sees, who hits it and when; numbered pasteable steps; one-line Expected and Actual (observations); Additional information as points: cause permalink, the open fix PR, the proof page, one limitation, and one fold with only the decisive lines of the observed run. Full logs stay on the proof page.
B. Same as A without the fold: Actual quotes two or three lines inline, everything else is behind the proof link.
C. Keep the live body and only swap the old "Written with AI assistance." for the one-sentence disclosure.

Trade-offs: A keeps the visible text short and still lets a maintainer check the claim without leaving the page. B is shorter but the live result is then backed only by a link. C keeps the narration, the long verbatim folds and the lab details that the 15 Dec standard removes.

## Maintainers' preference
A. ben (12 Dec): when a PR exists, the PR carries the explanation and the issue stays short. marmarek (15 Dec, status room): text for the package maintainer, testing kept apart from the description. Human reports on this template are short (median 144 words visible, templates.md); the three examples (#11298, #11250, #10819) state the symptom, give numbered steps and quote a few output lines. The user's 15 Dec rule: decisive lines only in the fold, full logs on the proof page.

## This issue
- Kind stays `bug` (SEC-KIND-XFAM: Windows accounts inside one qube are not a Qubes security boundary). The body says so in one plain sentence, without a security-grounds paragraph (D4.2, D4.9).
- Title change: the live title starts with the prefix "Qubes Windows Tools:" (D3.3 forbids a component prefix). New title: "Standard users in a Windows qube can run qrexec service handlers as SYSTEM [bug:low]". Tag unchanged.
- Steps from the run's script (l7b-pr19.ps1): a test service allowed by policy, then `Start-Process` of `qrexec-client-vm.exe` as the standard user with account `(null)`, then read the marker file.
- Fold: lines 13-20 of runs/pr19-before-stock-c.txt, with lab names replaced (said in the fold).
- Drop: the Wine run (overtaken), the "verified by code inspection" sentence.
- Fix: QubesOS/qubes-core-agent-windows#19, which needs QubesOS/qubes-windows-utils#11.

## Decision after round 1 (GPT 6.3 Astra)
Option A, with the accepted points in round-1/RESPONSES.md applied to FACTS.md.
