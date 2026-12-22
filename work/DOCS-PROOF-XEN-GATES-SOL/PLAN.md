# Xen x86 emulator conformance proof

Xen's userspace emulator gives different results from native execution for two instruction groups. The tracker needs a proof page that shows those differences without implying a guest-level test or a verified fix.

1. Lead with the two mismatches and link output from each build. This makes the proof easy to scan and keeps the underlying comparisons available.
2. Put the full transcripts inline. That keeps the evidence on one page but makes the two outcomes harder to find, especially on a phone.
3. Link to the prior run directory. That would avoid copies, but the tracker base does not include it.

Use option 1. Sections 3 and 4 of the tracker's `AGENTS.md` require plain descriptions, original traces and separate evidence tiers. Show the key values in the body and put the decisive lines in a fold. Record the tested revisions, hardware comparison, compiler, KSM state and controls. Distinguish the upstream suite's 159 passes, 11 skips and early stop at its EVEX `vmovq` failure from the targeted comparisons. Do not characterize this as a live guest reproduction, upstream fix, or security claim.

Add `proofs/xenproject__xen__x86emul-pextr-vpcmpestri/README.md`, `staging.txt`, `qubes-build.txt` and `upstream-suite.txt`. Keep all staging comparison rows and a shorter cross-check excerpt, omitting identifying headers and labels. Copy the upstream-suite transcript unchanged. Include a Models used table and the final disclosure sentence. Leave `proofs/README.md` unchanged.

Check all links, ignored paths, whitespace and issue style. Inspect desktop and phone renders in light and dark mode and inspect the open trace fold. Review the final patch through council and hand it off without publishing or queueing anything.

The active goal is limited to the instruction-conformance evidence. The other two bugs and their evidence are excluded from this handoff.
