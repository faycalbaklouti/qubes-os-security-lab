# Plan: body (and maybe title) of QubesOS/qubes-issues#11365 (rework in place)

Author: anthropic/claude-opus-5-5. Body by /srv/lanes/prose_writer.py in a clean context from FACTS.md.

## Problem
When two qubes with the same manually set IP run at the same time on one net qube, the second one's firewall rules replace the first one's in the net qube; in the test, the first qube's `drop` rule stopped applying and its packets left the net qube. The thread (unman, marmarek) settled the framing: sharing an IP is fine "as long as they are not running at the same time", and `qvm-clone` copying the IP is expected ("Clone is supposed to make a copy of a qube"). The live body uses "static ip", calls the clone the trigger, and has a 200-line fold.

## Options for the text
A. Pointer issue: the six template headings; Brief summary says what the user sees, who hits it and when; numbered pasteable steps; one-line Expected and Actual (observations); Additional information as points: cause permalink, the open fix PR, the proof page, one limitation, and one fold with only the decisive lines of the observed run. Full logs stay on the proof page.
B. Same as A without the fold: Actual quotes two or three lines inline, everything else is behind the proof link.
C. Keep the live body and only swap the old "Written with AI assistance." for the one-sentence disclosure.

Trade-offs: A keeps the visible text short and still lets a maintainer check the claim without leaving the page. B is shorter but the live result is then backed only by a link. C keeps the narration, the long verbatim folds and the lab details that the 15 Dec standard removes.

## Maintainers' preference
A. ben (12 Dec): when a PR exists, the PR carries the explanation and the issue stays short. marmarek (15 Dec, status room): text for the package maintainer, testing kept apart from the description. Human reports on this template are short (median 144 words visible, templates.md); the three examples (#11298, #11250, #10819) state the symptom, give numbered steps and quote a few output lines. The user's 15 Dec rule: decisive lines only in the fold, full logs on the proof page.

## This issue
- Read first: marmarek's last word (11 Dec 13:04 UTC). The body follows it: Expected cites his 12:50 UTC comment as the design rule (two qubes may share an IP while not running at the same time); the clone is described as the usual way to get there, not as the bug.
- Quoted text: unman quoted the term "static IP"; it came from the old title, which was renamed on 14 Dec (the rename event keeps it visible). No sentence of the body is quoted in a comment, so the body can use "manually set IP" throughout. The quotes in the comments are of unman's own sentences.
- Title option (council to weigh): keep "Starting a clone of a qube with a manually set IP overwrites the running source qube's NetVM firewall rules [bug:low]", or change to "Two running qubes with the same manually set IP replace each other's firewall rules in the net qube [bug:low]", which follows marmarek's framing and the project term "net qube". I lean to the change: the title then names the state maintainers agreed is wrong, not the clone they called expected.
- Steps: the commands of the test case (proof logs/sadmin.sh case 1011), with plain qube names. Fold: lines 15-38 of logs/before-stock.txt.
- Drop: the online-ip-change and implementation narrative (PR carries it).
- No mention added (issue already open).

## Decision after round 1 (Gemini 4 Neon; GPT 6.3 Astra returned nothing)
Option A. Title changed to "A qube started with the IP of a running qube replaces its firewall rules [bug:low]" (70 characters before the tag). Points answered in round-1/RESPONSES.md and applied to FACTS.md.
