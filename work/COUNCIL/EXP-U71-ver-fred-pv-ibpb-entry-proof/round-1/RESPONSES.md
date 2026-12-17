# RESPONSES to round 1 (proof README, cut-only and reader test, GPT 6.3 Astra), EXP-U71-ver-fred-pv-ibpb-entry-proof

Written by Claude Opus 5.5 in the writer lane EXP-U71-F02-MAIL-REV, 17 Dec 2026. RESULT: clean.

Final page: the round's cut text, byte for byte (cut-README.md, sha256
744d015f5fe437cf67a208560b7ab5cfe420854c256de7237d5330494ffc5fcf), as README.md of
EXP-U71-F02-MAIL-REV/proof-for-publish/xen__x86-fred-pv-ibpb-entry/ with its SHA256SUMS line updated. The cuts left
a leading space on two paragraph lines and two trailing spaces at the end of the last list item. Markdown renders
them as nothing (render_md.py check: 0 errors, 0 warnings; screenshots looked at), so the bytes stay as the round
left them.

## Cuts (13, all applied, all accepted)

1. DELETE the lead sentence "PV guests get no IBPB at all ...". ACCEPTED. The title states the result, and the next
   two sentences give its cause.
2. "The precondition is FRED in use, ..." to "FRED must be in use, as it is by default on AMD CPUs that support it.".
   ACCEPTED.
3. DELETE "The skip is broader than IBPB.". ACCEPTED.
4. The emulator sentence shortened to "Bochs `7b1baa792be0` emulated one Intel CPU with FRED (`wildcat_lake`).".
   ACCEPTED. Version, model and CPU count stay.
5. "Plain `spec-ctrl=ibpb-entry` covers dom0, so the test domain gets IBPBs under IDT.". ACCEPTED.
6. "See `logs/objdump-fred-paths.txt` for the staging disassembly.". ACCEPTED. The file is in the folder.
7. "Neither `spec_ctrl.c` nor `spec_ctrl_asm.h` checks for FRED.". ACCEPTED.
8. "Tracker commit `676ae588e037` said the default options lose nothing on AMD.". ACCEPTED. The correction stays
   visible: it names the earlier revision, and the next sentence says the claim holds only on CPUs that report the
   listed bits. The old commit stays in the tracker history.
9. "Booting with `fred=0` avoids the problem (see the IDT column).". ACCEPTED. The evidence pointer stays.
10. "Real AMD or Intel FRED hardware and Zen 6 CPUID values.". ACCEPTED.
11. DELETE "That case wasn't tested either.". ACCEPTED. The bullet is under "Not tested".
12. DELETE "FRED on Intel is tech preview." (last bullet). ACCEPTED. The third paragraph of the page says it.
13. "KSM was enabled.". ACCEPTED. The KSM state stays, as the proof rules require.

## Reader test

- Answers 1 to 4 restate what goes wrong, who is hit, what the page does and why counting MSR writes shows it. No gap.
- Answer 5:
  - Title: it names the effect of the option, which the page backs by count for the entry IBPB and by the boot log
    and the code for the context-switch IBPB. The first two paragraphs say which is which, and the title equals the
    mail subject. Not changed.
  - The versions table: its last column is headed "Code" and states what the code of each branch does. "What was
    shown" names the two builds that ran (staging bc0508cfb96d and 4.22.0). Not changed.
  - The last "Not tested" bullet: a code observation about Intel's tech-preview FRED path for HVM guests. It's outside
    this page's claim and listed so that nobody reads it as covered. It stays under "Not tested" as it is.
- Answer 6, skimmed sentences, all kept:
  - "The Xen documentation calls FRED fully supported there." The security-support status is step 2 of Xen's own test
    for a security issue (AGENTS.md 5.1) and one of the security grounds.
  - "I haven't shown a leak." and "I haven't tested AMD." The limits of the claim (claim bar; Xen AGENTS.md 5.3).
  - The two introducing commits. Xen's AGENTS.md 5.4 asks for them.
  - "The scripts also build and run the images of a separate SYSENTER check, including its test-only arm." It explains
    `scripts/apply-f01-fix.py` and the SYSENTER runs in the scripts, so nobody takes that test-only change for a fix
    of this bug.
  - The "Models used:" line. The per-step model list belongs on the proof page (user, 14 and 15 Dec). The style-check
    WARN models-line gets the same answer.
- Answer 7: the page has no folds; the measured and inferred results are in "What was shown" and "Not tested".
