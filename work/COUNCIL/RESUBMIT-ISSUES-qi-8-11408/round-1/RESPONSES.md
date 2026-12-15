# RESUBMIT-ISSUES-qi-8-11408, round 1 (plan): responses

Written by anthropic/claude-opus-5-5, 14 Dec 2026, after anthropic/claude-fable-5-2 declined this turn. The text is ISSUE-qubes-issues-11408/body.md. Facts were checked against the proof README and logs at tracker commit 608db4e1 and against qubes-anaconda-addon d19b7de1.

## openai/gpt-6.3-astra

- B1, "I didn't inject keystrokes" is wrong: accepted. The README shows QMP keystrokes reaching the LUKS prompt. What wasn't tested is input from sys-usb into a dom0 window. The body now says "I didn't test typing from sys-usb into a dom0 window."
- B2, "the same as with the box ticked" has no stock control: accepted. The comparison is gone. Actual shows only the stock values, and the ticked run stays in the PR.
- NB title and release line: accepted. The title stays (CONSTRAINTS.md 1). The release line is "Qubes OS 4.3.2 (qubes-anaconda-addon 4.3.4-1)", without "same code as current main".
- NB steps: accepted. There are three steps naming both boxes. Step 3 adds the journal command that prints the qrexec decision. The cause, the reverse case, the Salt remark, other devices and untested releases are left out.
- NB D2a opening: accepted. The first sentence keeps the opt-out condition, and the consequence uses "could".
- NB screenshot and fold: accepted. One fold holds the screenshot, the setup journal line, the package versions from the first boot and the whole log of the second boot. Each has its raw-log link, and the summary separates the two boots.
- NB D5a wording: accepted. The body says "Systems already installed with the box unticked keep this policy line and kernel option, because initial setup doesn't run again." The Salt claim is left out.
- NB D7 antecedent: accepted. The body says "The screen says of the detected USB keyboards:" and links source lines 699-700 at d19b7de1. It then shows what step 3 prints with the fix.
- NB D8, "finding by unknown" and all models: partly accepted. Every model that completed a critique in any round is named, refusal fallbacks included. `unknown` stays because the brief fixes the line, "earlier steps from attribution.json, `unknown` where it says so", and the other reissued bodies use the same word (CONSTRAINTS.md 6).

## anthropic/claude-opus-5-5

- B1, D8 names only some reviewers: accepted for the names. The review slot lists the earlier reviewer and every council critic with state `ok`. A separate "text review" step is rejected, because the brief fixes the steps of the line (finding, verification, review, text) and CONSTRAINTS.md 6 puts the council critics under "review".
- NB "finding by unknown": rejected, for the reason under GPT D8.
- NB release line: accepted in substance. The line is "Qubes OS 4.3.2 (qubes-anaconda-addon 4.3.4-1)". qubes-maintainer-review 0b.13 asks it to start with "Qubes OS 4.3", and "same code as main" goes stale.
- NB, what the attacker controls: accepted. "This matters when an attacker controls sys-usb, for example through a malicious USB device".
- NB, move the untested sentence to Actual: rejected. D4.1 puts what was shown into Brief summary, and QSBs state limits next to the impact (security-writing.md s. 4). It stays as one short sentence there, reworded as GPT B1 asked.
- NB D5 wording: accepted (see GPT D5a). No hand-edit workaround is given.
- NB D7 behaviour first with a source link: accepted. "dom0 refuses keyboard input from sys-usb." comes first, then the linked quote, then the fixed output.
- NB D6 markers: accepted. The fold keeps the logs' own section markers (`## policy`, `## qvm-ls`). None of them holds a host name, lab qube name or ID. File labels are links to the published logs.
- NB fold summary should say the screenshot is inside: accepted.
- NB PR link sentence: accepted. "Fix and before/after test: QubesOS/qubes-anaconda-addon#30."

## ai-gateway/gemini/gemini-4-neon

- B1, grounds in Brief summary: accepted. The summary gives the attacker (a compromised sys-usb) and what they control (sys-usb, for example through a malicious USB device). It gives the boundary (keyboard input to dom0) and the precondition and how common it is (only installs where the user unticked a box that starts ticked). It gives what was shown and on what (a fresh 4.3.2 install in a KVM VM, the policy `allow` and dom0 logging the connection as allowed), and the limit.
- B2, D8 validity filter, `unknown`, fold before the trailer: accepted, except `unknown` (see GPT D8). The fold sits above the two trailer lines.
- B3, steps and Expected out of sync: accepted. Step 3 runs the journal command, and Expected shows the denied qrexec line of an install with the fix.
- NB release: accepted.
- NB T6/S4: accepted.
- NB W12/W11: accepted. There is no possessive on a screen, program or qube, and no sentence holds more than two identifiers (style_check: 0 warnings).
- NB environment once, graphical setup, non-USB keyboard: accepted. Step 1 asks for a non-USB keyboard and a USB keyboard, and step 2 says graphical initial setup.
- NB fold hygiene: accepted. There is a blank line after `</summary>`, and no internal names (style_check internal: none).
- NB quote "It is pretty hard to read those things as it is.": the sentence is from the same comment on QubesOS/qubes-core-admin#1006 that PRS.md quotes (qubes-maintainer-review 0b.11 quotes both sentences together). The plan's attribution to ben-grande isn't checked here, so the choice below cites the comment without a name.

## Not changed

Title and tag (CONSTRAINTS.md 1); the six headings; the trailer format (CONSTRAINTS.md 6).
