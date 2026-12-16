# Plan: body of QubesOS/qubes-issues#11408

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Text written by /srv/lanes/prose_writer.py in a clean context from FACTS.md and three human qubes-issues reports on the same template (#11298 by crass, #11250 by emanruse, #10819 by SaswatPadhi; all answered and diagnosed by maintainers).

## Problem
The live body predates the 15 Dec standard: no one-sentence AI disclosure, long trace folds or harness output, and parts that narrate instead of pointing.

## Options
A. Pointer issue: six template headings, short visible text, link to the fix (PR or patch), proof link, no fold.
B. A plus one fold with the decisive lines of the observed trace.
C. Keep today's body and only append the disclosure sentence.

## Maintainers' preference
B. ben-grande (12 Dec): when a PR exists it carries the explanation, so the issue stays short. The user's rule (15 Dec, "Decisive lines only") and D3.7 ask an issue that claims a live result to carry one fold with the decisive lines. Human reports fixed within 30 days run about 133 visible words (issues-qubes.md). C keeps the narration maintainers called "unfiltered LLM output" (marmarek, 14 Dec).

## This issue
- Title and [sec:mid] stay. Fix PR QubesOS/qubes-anaconda-addon#30 is open; it carries the cause.
- Grounds first (compromised sys-usb, keyboard input to dom0, user unticked the box, policy allow and qrexec allow shown; typing into dom0 not shown).
- Dropped: untested claims (YubiKey detection, Salt re-run), nested-VM details.

## Choice
B. One cut-only prose council round (council.py --kind prose), at most three.

## Answer to the 16 Dec hold (council item RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11408-hold)
Hold: the proof page has no per-step model list. Optional: say whether the policy line alone stops sys-usb input, since the Limitation line also names the kernel options.

Facts. The pipeline writes the proof page's model table from the queue item's `models` field and moves the body's links to that commit. In the fixed install, dom0 logged `sys-usb -> dom0: denied: denied by policy /etc/qubes/policy.d/50-config-input.policy:2` when sys-usb's keyboard connected, so the policy line is what made the decision. That run also had `rd.qubes.hide_all_usb`; no run changed the policy alone.

Options:
A. No body change.
B. Add one clause to the Workaround line: the policy line is what dom0 checks, with the logged denial as evidence. It answers the reader's question without claiming a run we didn't do.
C. Explain what `rd.qubes.hide_all_usb` does. Rejected: not tested here, and the open PR carries the explanation.

Preference: Additional information points, it doesn't narrate (D3); a workaround a maintainer can trust needs its evidence next to it.

Choice: B, then one cut-only prose round on body.md (round 2).


Decision after round 1 (RESPONSES.md): B, worded as "On the fixed install, dom0 denied the keyboard request under this rule (...). Changing the rule alone wasn't tested."