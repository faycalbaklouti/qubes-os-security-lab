# Plan: body of QubesOS/qubes-issues#11412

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
- New title without the `qubesctl:` prefix, same [sec:mid], still naming the untrusted backup (user, 14 Dec: the grounds must be clear from the title and lead).
- Fix PR QubesOS/qubes-mgmt-salt#50 is open and may still be revised, so the body names no fix mechanism.
- Lab qube names replaced by role names in the fold, said in the fold summary.

## Choice
B. One cut-only prose council round (council.py --kind prose), at most three.

## Answer to the 16 Dec hold (council item RESUBMIT-V3-ISSUES-qi-4-qubes-issues-11412-hold)
Hold: the proof page has no per-step model list, and the new title (103 characters before the tag) went through no council round. Optional: link the Salt doc page the quoted sentence comes from.

Facts. From the queue item's `models` field, the pipeline writes the model table into the proof page and moves the body's proof link to that commit. The quoted sentence is on https://www.qubes-os.org/doc/salt/ (checked 16 Dec). Live title: "qubesctl: a qube named disp-mgmt-<target> from an untrusted backup gets root in <target> [sec:mid]".

Title options:
A. "A disp-mgmt-<target> qube from an untrusted backup gets root in <target> via qubesctl [sec:mid]" (83 before the tag): keeps the attacker (untrusted backup, user 14 Dec), the name the bug depends on, the symptom and the trigger.
B. "A qube restored from an untrusted backup can get root in other qubes through qubesctl [sec:mid]": plainer, but drops the name and overstates (only the named target is reached).
C. Keep the 103-character title. Rejected by the hold.

Body: link "Salt documentation" to the doc page and drop the stray trailing space on that line; nothing else changes.

Preference: titles state the symptom with no component prefix, and the security grounds must be clear from title and lead (user, 14 Dec, about this issue).

Choice: A, then one prose round on title.txt and body.md (round 2).


Decision after round 1 (RESPONSES.md): title "Untrusted backup qube named disp-mgmt-<target> gets root in <target> [sec:mid]" (68 characters before the tag), and the canonical doc link https://doc.qubes-os.org/en/latest/user/advanced-topics/salt.html#configuring-a-qube-s-system-from-dom0; round 2 reviews title and body together.