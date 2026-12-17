# RESPONSES to mail round 1 (cut-only and reader test, GPT 6.3 Astra), EXP-U71-ver-fred-pv-ibpb-entry-mail

Written by Claude Opus 5.5 in the writer lane EXP-U71-F02-MAIL-REV, 17 Dec 2026. The text was also revised for the
plan round-1 points (RESPONSES.md of COUNCIL/EXP-U71-ver-fred-pv-ibpb-entry/round-1), so the next mail round runs on
the revised text, not on this round's cut text.

## Cuts

1. REPLACE "It skips the IBPB on entry from a PV guest, and" WITH "It skips IBPB on PV entry, and". ACCEPTED.
2. REPLACE "that option also turns off the IBPB on context switch." WITH "the option disables IBPB on context
   switch.". ACCEPTED.
3. REPLACE "rest of my audit in a public GitHub repository." WITH "rest of my audit publicly on GitHub.". SUPERSEDED:
   the paragraph was rewritten to say exactly what is public and since when (plan point 3). Its last sentence, "The
   rest of my audit is in the same public GitHub repository.", keeps the content the cut kept.
4. DELETE "The cause is broader than IBPB. ". ACCEPTED.
5. REPLACE "On the way out, restore_all_guest jumps to the ERETU" WITH "restore_all_guest jumps to the ERETU".
   ACCEPTED.
6. REPLACE "So I think this is a security issue under the Xen security policy for" WITH "I consider this a security
   issue under Xen's policy for". REJECTED. "Xen's" puts an s-genitive on a program name (W12). "So" ties the
   conclusion to the reasons just given (W6), and "I think" gives the claim its status as an opinion (W4).
7. REPLACE "Qubes OS R4.4, still in development," WITH "Qubes OS R4.4 (in development)". ACCEPTED.
8. REPLACE "Until this is fixed, booting with fred=0 avoids it." WITH "Booting with fred=0 avoids the bug.".
   ACCEPTED, and the sentence now names its evidence ("as the IDT column of the table below shows"), for plan
   point 9.
9. REPLACE "built with a small instrumentation that counts WRMSR by MSR" WITH "instrumented to count WRMSR by MSR".
   ACCEPTED.
10. REPLACE "covers dom0 too, so the test domain counts." WITH "covers dom0 too.". ACCEPTED.
11. REPLACE "so for those I have only the source and the disassembly." WITH "so only source and disassembly show
    those skips.". ACCEPTED.

## Reader test

- Answers 1 to 4 restate the defect, who is hit, that there is no patch and why the fix is right. No gap.
- Answer 5, first question: whether AMD hardware selects this combination. The revised text answers it. With
  spec-ctrl=ibpb-entry the option itself sets IBPB-on-entry for PV and HVM guests, and ibpb_calculations() then turns
  IBPB on context switch off on any CPU that has IBPB (spec_ctrl.c:247 and 1138-1139). With the default options it
  depends on CPUID bits I couldn't check on Zen 6, and the text gives both outcomes.
- Answer 5, second question: whether a context switch between two domains confirms the missing barrier. Not tested,
  and the text says so twice ("I didn't test ... a second domain", "comes from the boot log and the code, not from a
  count").
- Answer 5, evidence a fix would need for the actions the counter can't see: that check belongs to whoever writes the
  fix; the text names those actions (VERW, RSB stuffing, LFENCE) and says only source and disassembly show them.
- Answer 6, skimmed sentences. "I've published the finding ...": rewritten (plan point 3). "Qubes OS R4.3 ships Xen
  4.19.6 ...": deleted (plan point 8). The two introducing commits: kept, because Xen's AGENTS.md 5.4 asks for "the
  commit that introduced it if known". The disclosure sentence: always stays; it now names the reviewer.
- Answer 7: a plain-text mail has no Testing fold. The reader would open the proof page because the AMD claim rests
  on an Intel emulator; the first paragraph and the AMD paragraph now say that directly.
