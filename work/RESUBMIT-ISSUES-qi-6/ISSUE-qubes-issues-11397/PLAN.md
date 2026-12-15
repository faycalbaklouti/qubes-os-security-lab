# Plan: new body for QubesOS/qubes-issues#11397

Author: anthropic/claude-opus-5-5. Facts and placement: FACTS.md. Current body: current-body.md (328 visible words; FAILs on a KSM note inside the first fold and the missing model line; asks the maintainers to choose between a hard and a weak dependency).

## Problem

Since 14 Dec another contributor's PR (QubesOS/qubes-app-linux-pdf-converter#68) adds the dependency and says it fixes this issue. Our text still discusses which kind of dependency to add, offers a reasoning the PR no longer needs, and carries three folds, one with an internal note.

## Decisions and options

D1, the PR by someone else. a (proposed): one neutral pointer in Additional information, "QubesOS/qubes-app-linux-pdf-converter#68 adds the dependency." b: no mention (GitHub shows the cross-reference anyway). c: comment on its choice of `Requires:`. Trade-off: c is an unsolicited review of another contributor's PR (AGENTS.md: posts about others' code only for a verified security issue or regression); b makes the reader find the link in the timeline.

D2, the dependency question. a (proposed): drop it. b: keep "is your call". Trade-off: the PR has chosen; a question to maintainers that a PR has already answered only adds noise (T4).

D3, workaround. Keep: install `qpdf` in the template (shown working with the shipped package).

D4, evidence. One fold, the P1 run (shipped 2.2.1, no qpdf) from its heading, so the KSM header line isn't shown; the other runs stay on the proof page.

D5, first sentence. a (proposed): "Converting a password-protected PDF fails on a default Fedora template, after the disposable has rendered every page." The option name follows in the steps (D6 row 3).

## Maintainers' preference (evidence)

- ISSUES.md rule 8: Additional information holds a workaround, related issues, the PR link and one fold.
- AGENTS.md (user, 14 Dec): few unsolicited reviews of others' code.
- ISSUES.md s. 4: the team leaves Additional information empty half the time; short is normal.

Choice: D1a, D2a, D3, D4, D5a.

## Decision after round 1

D1a as 'Proposed fix:'; D2a; D3 naming the right template; D4 with a new fold summary; D5a revised ('in a qube based on'). No 'no package installs it'. Every critic point is answered in RESPONSES-round-1.md.

## Decision after round 2

Round 2 was clean; the non-blocking accuracy points were applied (RESPONSES-round-2.md), so round 3 checks the changed text.

## Decision after round 3

Round 3 was clean; three factual non-blocking points were applied (RESPONSES-round-3.md), so round 4 checks the changed text.
