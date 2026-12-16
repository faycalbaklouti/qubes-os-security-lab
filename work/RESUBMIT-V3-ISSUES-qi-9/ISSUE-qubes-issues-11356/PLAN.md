# Plan: body of QubesOS/qubes-issues#11356 (rework in place)

Author: anthropic/claude-opus-5-5. Body by /srv/lanes/prose_writer.py in a clean context from FACTS.md.

## Problem
A qube's GUI daemon in dom0 exits, and all that qube's windows disappear, when `_NET_CURRENT_DESKTOP` on the dom0 root window points past the end of `_NET_WORKAREA`. The live body explains the code path in the summary, embeds two screenshots, narrates two runs and an Xvfb run, and ends with the old disclosure line.

## Options for the text
A. Pointer issue: the six template headings; Brief summary says what the user sees, who hits it and when; numbered pasteable steps; one-line Expected and Actual (observations); Additional information as points: cause permalink, the open fix PR, the proof page, one limitation, and one fold with only the decisive lines of the observed run. Full logs stay on the proof page.
B. Same as A without the fold: Actual quotes two or three lines inline, everything else is behind the proof link.
C. Keep the live body and only swap the old "Written with AI assistance." for the one-sentence disclosure.

Trade-offs: A keeps the visible text short and still lets a maintainer check the claim without leaving the page. B is shorter but the live result is then backed only by a link. C keeps the narration, the long verbatim folds and the lab details that the 15 Dec standard removes.

## Maintainers' preference
A. ben (12 Dec): when a PR exists, the PR carries the explanation and the issue stays short. marmarek (15 Dec, status room): text for the package maintainer, testing kept apart from the description. Human reports on this template are short (median 144 words visible, templates.md); the three examples (#11298, #11250, #10819) state the symptom, give numbered steps and quote a few output lines. The user's 15 Dec rule: decisive lines only in the fold, full logs on the proof page.

## This issue
- Title stays: "qubes-guid exits when _NET_CURRENT_DESKTOP points past the end of _NET_WORKAREA [bug:low]". qubes-guid is the program the user meets in logs; no `component:` prefix; tag shared with QubesOS/qubes-gui-daemon#196.
- Steps: open one window of a test qube, run the two `xprop` commands, with a warning that every running qube's daemon sees them (so on a test system, or restore right away); restore commands included.
- Expected names its source: the existing "window manager bug?" path in update_work_area() already keeps the old work area for a short property.
- Fold: stock lines of run11356.log (the ErrorHandler lines and exit status 1). The PR arm is one sentence pointing to the proof page.
- Limitation kept (one sentence): in the test an X client set the properties directly; I don't know a window manager that leaves this state on its own.
- Screenshots move to the proof page (they show a lab qube name in the title bar and add nothing a maintainer needs to decide).

## Decision after round 1 (GPT 6.3 Astra)
Option A, with the accepted points in round-1/RESPONSES.md applied to FACTS.md.
