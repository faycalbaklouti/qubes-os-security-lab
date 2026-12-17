# PLAN: report on FRED PV entry/exit skipping the speculation controls (Xen security team)

Author of plan and text: Claude Opus 5.5 (verifier lane, writer gate's model at lane start). Council rounds not run here:
this lane may not start other models; the judge runs them (`council.py --kind plan`, then `--kind mail`).

## Problem (two sentences)
With FRED in use, Xen runs none of the PV entry/exit speculation actions, while the boot log still lists them. With the
documented `spec-ctrl=ibpb-entry`, Xen also drops IBPB on context switch, so PV guests get no IBPB at all; that is the one
consequence in a security-supported configuration (FRED on AMD) we can show.

## Options
A. Report only the narrow AMD case (`ibpb-entry` + FRED = no IBPB). Short, one claim. But hides the cause, so the team
   would rediscover that every PV entry/exit action is skipped, and might fix only `opt_ibpb_ctxt_switch`.
B. Lead with the narrow consequence (the security grounds), then give the cause (all PV actions skipped), the default
   analysis (AMD defaults lose nothing by Xen's own logic; Intel is tech preview), versions, workaround, the emulator
   counts, and the fix in words. Longer, but it is what Xen's AGENTS.md 5.4 lists for a report.
C. Don't send; tracker note only, because the trigger needs a non-default option. Rejected: Xen's AGENTS.md 5.1 says
   "If steps 1 to 3 all say yes, or you cannot rule one of them out, treat it as a security issue", and 5 says "The
   security team would rather see a report that turns out to be an ordinary bug than read about a vulnerability on a
   public list." Steps: unprivileged PV guest (yes), FRED on AMD security supported (docs: "fully supported"), effect
   cross-domain predictor isolation (cannot be ruled out). A command-line precondition set by the admin isn't the
   attacker supplying boot-time input.

## Maintainers' preference (evidence)
- Xen AGENTS.md (staging 5a6de28c70, section 5.4): one-line summary; who can trigger and what they need; affected code
  with file, function and line at a named commit and the path; impact and its limits; affected versions and the
  introducing commit; how far it was verified, what remains an assumption; a fix proposal. So option B.
- Stefano Stabellini, xen-devel 15 Dec (msg01088): Xen takes bug reports without a patch from us, "ideally a short
  description and a reproducer". So the fix is described in words, no diff.
- Route (the 17 Dec 01:45Z route decision recorded in JUDGE-QUEUE item EXP-U56-F01-WRITER-A2): To
  security@xenproject.org alone, no Cc, saying near the top that there is no embargo and that the proof is public.
- Subject in Xen's `component: summary` form without our tag (decision recorded for EXP-U56-F01-WRITER-A2, plan round 1);
  the `[sec:low]` tag lives in the queue item.

## What goes where
- Visible text, in order: consequence and attacker (first paragraph), no-embargo line with the proof link, cause,
  why security on AMD and why defaults are fine, Qubes OS scope (two sentences), versions and introducing commits,
  workarounds, emulator method and the 4-row count table, boot-log lines, untested scope, fix in words, disclosure.
- Proof page only: the scripts, test source, all run logs, the disassembly extract, the per-step model table.
- Left out: how the finding came up, the finder's broader claims we refuted (XPTI/RSB/VERW impact on hardware that
  doesn't need them, "default ON on AMD when any PV mitigation is active"), the Intel HVM early-VMExit NMI window
  (tech preview, NMI not guest-triggerable; one line in the proof README instead).

## Decision
Option B. Text: `planned/xen-fred-ibpb-entry-mail.txt` (style-check --kind mail --repo xen-project/xen: 0 failures,
0 warnings). For the judge: run the council on this plan and on the mail, answer every point, and after the critic
round add that critic to the disclosure sentence ("..., reviewed by <model>, ...").
