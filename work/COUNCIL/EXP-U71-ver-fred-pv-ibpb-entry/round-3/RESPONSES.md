# RESPONSES to round 3 (mail, cut-only and reader test, GPT 6.3 Astra), EXP-U71-ver-fred-pv-ibpb-entry

Written by Claude Opus 5.5 in the writer lane EXP-U71-F02-MAIL-REV, 17 Dec 2026. RESULT: clean. This was round 3, the
last round of this item, so no further round runs.

Final text: the round's cut text, byte for byte (cut-xen-fred-ibpb-entry-mail.txt, sha256
9971655d2d4cf3f5cf52b64bd1c0cb43c7309a34da6176df38ef816f3368f829), copied to
EXP-U71-ver/queue/F02/planned/xen-fred-ibpb-entry-mail.txt. Line 18 is the token PROOF_URL, which the publisher fills
with the permalink of the corrected proof README; that fill is the only change allowed after this round (council
skill 5b: a mechanical link fill a judge checks by hash). The cut tool leaves ragged line ends and one double space
("from user mode.  MSR", line 72). The bytes stay as the round left them, so the planned file equals the round's
artifact.

## Cuts applied (7)

1. REPLACE "Xen never issues IBPB for PV guests when it uses FRED and boots with" WITH "Xen issues no IBPB for PV
   guests with FRED and". ACCEPTED. Both preconditions stay in the first sentence.
2. REPLACE "With FRED, entries from and exits to PV guests skip" WITH "The FRED entry and exit paths for PV guests
   skip". ACCEPTED.
3. REPLACE "The same documentation" WITH "It". ACCEPTED. The subject of the previous main clause is the command-line
   documentation, so the pronoun has one antecedent.
4. REPLACE "From reading the code, I expect the same result on AMD" WITH "The code suggests the same result on AMD".
   ACCEPTED. It still marks the AMD result as read from code, followed by "but I haven't tested AMD", which keeps the
   round-1 fix for point (a).
5. REPLACE "The FRED paths are the same for every vendor" WITH "All vendors share the FRED paths". ACCEPTED.
6. DELETE ", as the table below shows" (the Intel sentence). ACCEPTED. The sentence keeps "On the emulated Intel CPU",
   and the table follows.
7. DELETE "The plain spec-ctrl=ibpb-entry covers dom0 too.". ACCEPTED. The quoted documentation sentence ("if it is
   necessary to protect dom0 too") already says that the plain option covers dom0, which is why a PV dom0 test domain
   gets IBPBs under IDT.

## Cuts not applied (7)

The tool found none of these, because each quotes text that runs across a line break in the mail. The reader read the
text without them, and this is the last round, so a cut is taken now only if it fixes an error. None does.

8. "and the command-line documentation calls it fully supported there." to "... fully supported.". NOT TAKEN. Same
   meaning, and the sentence was reviewed as it stands.
9. "In a build with both PV and HVM support, which is the default, it then" to "In the default build with PV and HVM
   support, it then". NOT TAKEN. Same meaning; the current form names the build condition first, as plan round 2
   (point 1) asked.
10. "Booting with fred=0 avoids the bug, as the IDT column of the table below shows." to "Booting with fred=0 avoids
    the bug.". REJECTED. Plan round 1 (point 9) asked that each workaround state its evidence, and this clause is the
    evidence for fred=0.
11. "The boot log and the code show that IBPB on context switch is off, but I didn't measure it." to "I didn't measure
    IBPB on context switch.". REJECTED. That is the wording plan round 2 (point 9) asked for. The paragraph lists what
    wasn't tested, and this sentence keeps the evidence level next to the limit.
12. "I think a fix needs the FRED entry and exit paths to run the PV speculation actions that the IDT paths run." to
    "The FRED entry and exit paths should run the same PV speculation actions as the IDT paths.". REJECTED. Plan round
    2 (point 10) asked that the fix be stated as an untested proposal; "I think" marks it as one (W4).
13. "As an interim step, I suggest that Xen keep IBPB on context switch whenever FRED is in use." to "Until then, Xen
    should keep IBPB on context switch with FRED.". REJECTED for the same reason (plan round 2, point 10: label the
    interim measure as a proposal).
14. "This is a different bug from the other FRED report I sent on 17 December" to "This differs from my other FRED
    report of 17 December". NOT TAKEN. Same meaning.

## Reader test

- Answers 1 to 4 restate the defect, the attacker, the absence of a patch and why the proposed fix is right. No gap.
- Answer 5, confirmation on AMD hardware and what Xen selects by default there: the text says AMD wasn't tested and
  that the default case depends on CPUID bits not checked on Zen 6 parts. Direct measurement of the context-switch
  IBPB and before-and-after results for a fix: the text says the first wasn't measured and that no fix was written or
  tested. No new claim is needed. "The proof link still reads PROOF_URL": the placeholder the publisher fills (above).
- Answer 6, skimmed sentences, all kept:
  - "The rest of my audit is in the same public GitHub repository." It carries the second half of the route decision
    of 17 Dec ("remind that there is no embargo and repo is public"): the whole repository is public, not only this
    page.
  - The two "... path came with <commit>" sentences. Xen's AGENTS.md 5.4 asks for "the commit that introduced it if
    known".
  - "This is a different bug from the other FRED report I sent on 17 December, ...". Plan round 2 asked to retain
    "the distinction from the earlier ERETU report" for triage, and the brief of this lane asks that the two reports,
    sent to the same address on the same day, not be taken for one defect.
- Answer 7: a plain-text mail has no folds; the reader would open the proof page because the measured and inferred
  results differ, and the text says which is which.
