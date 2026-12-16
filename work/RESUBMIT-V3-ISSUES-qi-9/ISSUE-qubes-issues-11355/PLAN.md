# Plan: body of QubesOS/qubes-issues#11355 (rework in place)

Author: anthropic/claude-opus-5-5. The body will be written by /srv/lanes/prose_writer.py in a clean context from FACTS.md.

## Problem
The notification agent in a qube panics and exits when dom0 refuses a notification (for example one with the vendor category `x-gnome.music`), so the sender gets `NoReply` and a notification sent right after fails too. The live body predates the 15 Dec standard: it narrates the cause in code terms, carries a 40-line fold from an older nested-lab run that also covers an unrelated PipeWire check, and ends with the old disclosure line.

## Options for the text
A. Pointer issue: the six template headings; Brief summary says what the user sees, who hits it and when; numbered pasteable steps; one-line Expected and Actual (observations); Additional information as points: cause permalink, the open fix PR, the proof page, one limitation, and one fold with only the decisive lines of the observed run. Full logs stay on the proof page.
B. Same as A without the fold: Actual quotes two or three lines inline, everything else is behind the proof link.
C. Keep the live body and only swap the old "Written with AI assistance." for the one-sentence disclosure.

Trade-offs: A keeps the visible text short and still lets a maintainer check the claim without leaving the page. B is shorter but the live result is then backed only by a link. C keeps the narration, the long verbatim folds and the lab details that the 15 Dec standard removes.

## Maintainers' preference
A. ben (12 Dec): when a PR exists, the PR carries the explanation and the issue stays short. marmarek (15 Dec, status room): text for the package maintainer, testing kept apart from the description. Human reports on this template are short (median 144 words visible, templates.md); the three examples (#11298, #11250, #10819) state the symptom, give numbered steps and quote a few output lines. The user's 15 Dec rule: decisive lines only in the fold, full logs on the proof page.

## This issue
- Title stays: "Notification agent in a qube exits when dom0 rejects a notification [bug:low]". It states the symptom, has no prefix, and ends with the tag the fix PR QubesOS/qubes-notification-proxy#24 shares.
- Steps use the `gdbus` call of the 16 Dec bare-metal run (proof page) instead of the untested `notify-send` form, then `journalctl --user -u qubes-notification-agent`.
- Fold: stock arm lines of revision-2026-12-16/run-rv3n24.log (first call NoReply, second call NameHasNoOwner, the panic and restart lines).
- Drop: the cause narrative (the PR carries it), the "whether vendor categories should be accepted" aside, the unrelated PipeWire part.
- Cause pointer: the `todo!()` arm at v1.1.2-r4.3 line 356. Restart after 1 s comes from the unit file (RestartSec=1s).
- No comments on the issue, so nothing quoted to keep. No mention added.

## Decision after round 1 (GPT 6.3 Astra)
Option A, with the accepted points in round-1/RESPONSES.md applied to FACTS.md.
