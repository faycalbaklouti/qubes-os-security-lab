# Responses to council EXP-U56-F01-WRITER-A2-README, round 2 (prose)

Round 2 was blocking (3 valid critiques, 1 blocking point). Page judged here: sha256 86b8afa114ad70760dd4df6f51ccacaa3c2832baa8d840049a295a5ced1ec7fc. Revised page: sha256 b587b52d78d2c27f838e84df5f9670544587f0c7c2e6a349c7a8ef247e40ab59 (4,091 words).

## Gemini 4 Neon

- B1 ("controlling the device model alone wouldn't be enough" is an unverified negative claim): accepted and fixed. The sentence came in with round 1 and is gone. Now "An HVM qube can't trigger the path directly. Its device model runs as a user-space process in the stub domain. The tests triggered the path only from a PV guest kernel. They didn't check whether user space in a PV guest, such as that device model, can reach it through LDT support in the guest kernel."
- N1 ("then run the arms" left in step 6): fixed: "then run the three configurations."
- N2 (dom0 and stub domains assumed to be PV; the VM-exit sentence covers only guests): fixed: "Only PV domains take part, on either side: a PV dom0, PV stub domains and PV guests. HVM and PVH domains exit to Xen through VM exits and never write the per-CPU slot involved."
- N3 ("So they have no result." after a sentence whose subject is the tools): fixed: "So those two runs have no result."
- N4 ("The attacker needs one vCPU, its own LDT ..."): fixed: "The attacking PV guest needs one vCPU, its own LDT and the iret hypercall, and no privileges in Xen."

## Gemini 4 Carbon

- N1 ("then run the arms" in step 6): fixed, see Neon N1.
- N2 to N4 (keep the round-1 changes, the order of sections and the folds): kept, no change.

## GPT 6.3 Astra

- N1 ("then run the arms" survived round 1): fixed; round 1 had missed this one.
- N2 ("No output means ..." offers two causes as if they were all): fixed: "No output is inconclusive: Xen may be older than 4.21, such as 4.19 in Qubes OS R4.3, or the boot message may have left the buffer." The version check stays.
- N3 ("the slot still holds" is unconditional): fixed: "the slot can still hold"; for the same reason the security grounds now say "the guest can get the event data of that vCPU instead" (the mail's round 2, GPT N1).
- N4 ("so that line decides the result" is broader than the evidence): fixed: "But the three Xen 4.22.0 builds differ only in that assignment, and changing it decided whether the tests passed in Bochs."
- N5 to N8 (keep the opening, the workaround, the evidence notes and the page structure): kept, no change.

Checks on the revised page: style-check --kind issue --sec: 0 failures, 1 warning (S6 on the one-line Models used line). render_md checks: 0 errors, 0 warnings (browser table-width measurement skipped, no playwright on aws2). No "arm" left in prose; no lab name, lane ID or lab path.
