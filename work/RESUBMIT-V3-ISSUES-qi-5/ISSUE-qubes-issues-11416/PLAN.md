# Plan: body of QubesOS/qubes-issues#11416

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Text written by /srv/lanes/prose_writer.py in a clean context from FACTS.md and three human qubes-issues reports filed with the same template (#11298, #11250, #10819; maintainers answered all three).

This plan was written after the prose round (round 1), to answer the pre-judge's hold: the council record had no PLAN.md. It records the choices the body already follows, and the plan round (round 2) checks them.

## Problem
The live body predates the 15 Dec standard: it ends with a `Models used:` line instead of the one-sentence disclosure, and parts narrate instead of pointing. The issue is `[sec:low]`, and its fix PR QubesOS/qubes-mgmt-salt-dom0-virtual-machines#102 (same tag) is open.

## Options for what the reader needs first and what stays visible
A. Pointer issue: six template headings, the four security grounds first in Brief summary, pasteable steps, one-line Expected and Actual, Additional information as points (cause, workaround, fix PR, proof link, related #11323), no fold.
B. A plus one fold at the end with the decisive observed lines (policy file still has the sys-gui rwx lines, the Admin API call returns 0, the new qube exists). Full logs stay on the proof page.
C. Keep the live body and only swap the `Models used:` line for the disclosure sentence.

Trade-offs: A is shortest but claims a live result with nothing visible to back it. B adds about 12 folded lines, which a reader opens only to check the claim. C keeps the narration of the live body.

## Maintainers' preference
B. ISSUES.md rule 8 (from the tracker's own history): Additional information holds the workaround, related issues, a cause pointer, the PR link and the one folded trace when the issue claims a live result. The fold itself is the user's rule (15 Dec, "Decisive lines only") and description skill D3.7, not a documented maintainer preference. ISSUES.md rule 3: the release field carries the package version. User, 14 Dec, about #11412: say on what grounds a `sec` item is a security issue in its lead, so Brief summary opens with attacker, boundary, precondition and what was shown (D4).

## This issue
- Title stays as it is: "sys-gui keeps global write access after its permissions are lowered to ro [sec:low]". It states the symptom, names the attacker's position (sys-gui), has no component prefix and ends with the tag the fix PR shares. No title change, so no title.txt.
- Priority stays low: sys-gui is opt-in, and the bug needs a later downgrade of its permissions (uncommon).
- The body names the fix only as "removes the other value's policy lines"; the PR carries the rest.
- No @mention (the issue is already open). No comments on the issue, so no quoted sentence to keep.

## Choice
B, as in body.md (round-1 cut text with the "what was shown" ground restored, see round-1/RESPONSES.md).

After the plan round (round 2, GPT 6.3 Astra, choice B): its decisions are applied to body.md (round-2/RESPONSES.md): the release field names R4.3.2 and the full package version, the lead no longer repeats them, the scope names the GPU and VNC variants as sharing the state (they were rendered, not set up, so the body doesn't claim they were shown), and the cause and fix lines say "lines left from an earlier value" instead of "the other value". Round 3 is a prose round on the revised body, the last allowed.
