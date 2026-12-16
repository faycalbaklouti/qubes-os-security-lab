# FINDINGS-EXP-U57, round 3 (prose, last round): responses

Author: Claude Opus 5.5. Critic of both passes: GPT 6.3 Astra. Result: clean (0 open reader points). Input: docs.patch sha256 e635572e... (3 files, 264 insertions, 1 deletion). This input is the final docs.patch, byte for byte; no edit after this round.

## Cuts (30): all rejected

The reader restated the lead of the uncut text in rounds 1 and 2 and of this round's cut text, so no cut is needed for clarity, and taking any would leave the shipped bytes unreviewed. Reasons by kind:

- Cuts that remove a stated limit or untested case: "The signal is one bit of activity ..." (it would leave an empty bullet, which this round's reader noticed), the merged pinning sentence that drops "The observer learns only about the vCPU that ran before it", "The cost on a CPU that switches lazily by default wasn't measured." (third time; round 2's reader asked for it), "Eager switching is the default on the tested Xeon." (says why the Xeon cost result doesn't carry over). Rejected: required facts.
- Cuts that remove a verdict or its evidence tier: "The source confirms the claim, but the nested tests don't.", "The source explains the PKRU case and the defaults.", "The frequency result depends on how the receiver samples its clock." Rejected: they carry findings 6, 1 and 3.
- Cuts that blur a scope: "It confirmed the lazy FPU results ... R4.4 isn't affected by that item" to "R4.4 isn't affected." (this round's reader then asked which item R4.4 refers to), "Where it disagrees with this page, its result stands." to "Its findings supersede ...", "It disagrees with this page in four places" to "Four findings differ", the boot-difference sentences ("can't be told apart" to "obscure", "differ by as much as" to "differ by"). Rejected: the current wording is the precise one.
- Rewordings without a removed claim (the Data leaks sentence, the link sentences, the "Am I affected?" lead-ins, "Other flags vary by CPU.", the host B, boots and probes sentences, "The first record omitted the third group.", the hybrid-CPU and issue-body sentences, the closing sentence of the re-check section). Rejected: same content, and the text passed the reader as it is.

## Reader, question 5

- "R4.4 isn't affected" scope: the shipped text says "found that R4.4 isn't affected by that item" right after the lazy FPU results; the ambiguity comes from the cut text only. No change.
- Finding 4 "closes it" and the 42/64 run: the Findings column states the claims as first posted (rows 3, 5, 6 and 7 are refuted or narrowed the same way); the verdict of row 4 is "holds for the payload: neither receiver decoded it, though one run got 42 of 64; one value tested". The 42/64 run (b2-ddes35-d9a) has a one-sided chance probability of 0.0084 in results.json; among the nine runs, a result that extreme by chance alone is about 7% likely, so the verdict claims no more than "the payload wasn't decoded". No change.
- Only one of the two boot-log lines: both lines print `EAGER_FPU` from the same setting (`opt_eager_fpu`, xen/arch/x86/spec_ctrl.c:660 and :675 in Xen 4.19.6), so one line answers the question; the text's "both lines" wording errs toward checking again after a boot. No change.
- Empty bullet under "What limits it": only in the cut text (cut 3 deleted its sentence). The shipped text has the bullet. No change.
- Issue body: not this lane's item; the audit page says it isn't corrected, and SUMMARY.md lists it as a follow-up.
- Counts, defaults and evidence tiers: re-derived from results.json, tables.md, the first record's page and the Xen 4.19.6 source (see SUMMARY.md, Checks).

## Reader, question 6

Kept: the boundary sentence (security ground), "Other flags ..." / "The other words in these lines depend on the CPU." (users' lines differ), "Nothing was fuzzed." (method scope), "The first record omitted the third group." in its uncut form "Our first record named only the first two groups." (the correction of the CPU list), the lock-hardening numbers and the pointer on the first record's page (that page carries its own evidence), and "Written with AI assistance." (required disclosure).

## Question 7

No Testing and verification fold on tracker pages; the proof record is linked from all three pages.
