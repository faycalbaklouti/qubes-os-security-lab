# Responses to round 1, RESUBMIT-ISSUES-qi-4-11375 (QubesOS/qubes-issues#11375)

Round 1 judged the first draft of 14 Dec, by Claude Opus 5.5. These answers and the round-2 text are by Claude Opus 5.5 (15 Dec). Valid critiques: Gemini 4 Neon (4 blocking points) and Claude Fable 5.2 (none). GPT 6.3 Astra and Gemini 4 Carbon failed and aren't counted or named.

What changed most: I ran the steps as written on 15 Dec 2026 (10:26 UTC) in a private Qubes OS 4.3.2 test system, using `sys-firewall` and `sys-net` as installed. Steps, Actual and the fold come from that run, in `proof-for-publish/QubesOS__qubes-issues__11375-steps/` (PROOF_URL in the body).

## Blocking points (Gemini 4 Neon)

1. Inaccurate cause and no antecedent for "The script". Fixed. The script is named, and the two sentences say that it calls its start function with `ipv6` and that the function checks for `ip6tables` when it picks the rules for IPv6 off, each with its permalink.
2. Step 1 didn't guarantee the `qubes-firewall` table. Fixed: the steps use `sys-firewall` itself, and the run shows both tables.
3. The live test was narrated twice, with a lab address and "stock qube". Fixed. The summary is present-tense behaviour only. The live result of the fix is in Additional information once, without the address.
4. Review list filled in early. Fixed: it names Gemini 4 Neon and Claude Fable 5.2 (state `ok`) and `unknown` for the earlier review (attribution.json).

## Non-blocking points

Gemini 4 Neon:
- Heavy subject in sentence 1. Accepted: "Qubes with IPv6 off load the firewall rules meant for IPv6 on."
- Agentless passives and first person for the untested scope. Accepted: "I didn't test IPv6 traffic from downstream qubes."
- Bare commit hash. Accepted: QubesOS/qubes-core-agent-linux@28b95535.
- "In it, as root" frame. Fixed: the steps are dom0 commands.
- Title. Unchanged, as the brief requires; reported in SUMMARY.md.
- CHOICE A (no folds). Not taken: one fold with my own run as written. It has no lab names (only `sys-firewall` and `sys-net`), and D3.7 asks for it.

Claude Fable 5.2:
- "Forwarding stayed blocked" claimed more than the run showed. Fixed: the body says I didn't test downstream traffic, and that in `sys-firewall` the forward chain of the `qubes-firewall` table drops by default, as the output shows.
- Awkward sentence 2. Fixed (moved and rewritten).
- Two terms for one state. Fixed: "IPv6 on" and "IPv6 off" throughout.
- "The script" antecedent. Fixed.
- Bare commit. Fixed.
- The router-advertisement result repeated. Fixed: once.
- "Enabling IPv6 on a running qube wasn't tested". Accepted: dropped.
- Template in step 1. Not added to the steps: they use `sys-firewall` as installed, and the fold shows its template (`default-dvm`).
- "finding by unknown" reads as a gap. Not changed: the brief fixes the form (`unknown` where attribution.json says so).
- "GPT 6.3 Astra" or "6.2". Not applicable now: GPT failed in round 1 and isn't named. Names come from each round's SUMMARY.md.
- The title is a known "no". Unchanged per the brief; SUMMARY.md reports it.
- D3.7 fold. Added, see above.
- spaCy missing on the checker host. On the host that writes this text the checker runs its D0 detectors; style-check.txt has the output.
