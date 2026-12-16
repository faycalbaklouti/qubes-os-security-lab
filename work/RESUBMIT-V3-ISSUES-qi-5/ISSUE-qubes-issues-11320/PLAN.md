# Plan: title and body of QubesOS/qubes-issues#11320

Author: anthropic/claude-opus-5-5 (writer gate: Fable unavailable at lane start). Body written by /srv/lanes/prose_writer.py in a clean context from FACTS.md and three human qubes-issues reports filed with the same template (#11298, #11250, #10819). Prose round 1 (GPT 6.3 Astra) came back clean. This plan answers the pre-judge's hold of 16 Dec: the record had no PLAN.md, and no council round saw the new title.

## Problem
The live issue predates the 15 Dec standard: its title starts with the component prefix `qubes-core-agent-linux:` and names the rule ("non-vif* forward exemption") instead of the symptom, and the body narrates. The kind is `[bug:mid]` (the pre-judge agrees), and the fix PR QubesOS/qubes-core-agent-linux#705 is open with the same tag.

## Title options (tag `[bug:mid]` in all)
A. Keep the live title: "qubes-core-agent-linux: non-vif* forward exemption allows unsolicited forwarding from uplink into non-vif interfaces". It names the cause, has a component prefix and runs to 116 characters.
B. "Net qubes forward new connections from their uplink to non-vif interfaces" (73 characters before the tag). It states the symptom, but it is over the 70-character guide.
C. "Net qubes forward new uplink connections to non-vif interfaces" (62 characters). It says the same thing as B and fits the guide.

Trade-offs: A matches what people have already seen, but it breaks D3.3 (no prefix, the symptom rather than the cause). B and C state the symptom. C is shorter, and "uplink connections" stays clear to a networking maintainer. "non-vif" is the one technical word, but it is the exact scope of the bug: the body names the examples (VPN tunnel, container bridge, second network card).

## Body options
D. Keep the round-1 body as queued: the six headings, steps that can be pasted, one-line Expected and Actual, and Additional information as points (cause permalink, history of #3644 and #8222, fix PR, workaround, proof), with one fold for the decisive lines.
E. Shorten it to a pointer: the summary, the steps and the PR link only, leaving the cause to the PR.

Trade-offs: E is the shortest, but HW42 has already discussed the cause in the comments. The cause line follows his correction, and the #3644/#8222 constraint is what a fix must keep. D keeps those as one point each.

## Maintainers' preference
- Title: C. ISSUES.md rule 2 / s. 3 asks for one plain sentence under 70 characters before the tag, with the symptom as the subject and no `component:` prefix, because maintainers set the `C:` label. Description skill D3.3 says the same. The issue already carries `C: networking`.
- Body: D. Description skill D3.1 and D3.7 (an issue with an open fix stays short and points to it, but keeps the cause pointer and related issues), and HW42's comments on this issue, which the cause line follows.

## This issue
- No sentence of the live body is quoted in a comment: HW42 quotes only his own text and an older body. Nothing is kept word for word.
- No @mention (the issue is already open).

## Choice
Title C and body D, unless the plan round decides otherwise. Next: a prose round on the exact title and body.

After the plan round (round 2, GPT 6.3 Astra, choice B with "unsolicited" and body D): the title is "Net qubes forward unsolicited uplink packets to non-vif interfaces [bug:mid]" (66 characters), and the body follows its three blocking points: the Qubes firewall as the subject of the scope sentence, the #3644/#8222 constraint without the history, and the fix point reduced to the PR link. The workaround point is gone. Every answer is in round-2/RESPONSES.md. Round 3 is a prose round on the exact title and body, the last allowed.

Round 3 (prose, GPT 6.3 Astra) ended blocking. The title was read alone (2 points, a setup mistake), and the body reader found the fix point empty (1 point). The candidate text in body.r4-candidate.md answers them (round-3/RESPONSES.md). Held for the orchestrator: round 4 needs GRANT-ROUND-4.
