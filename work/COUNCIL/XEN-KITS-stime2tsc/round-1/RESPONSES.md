# XEN-KITS-stime2tsc, answers to round 1

Author of the answers and the revised mail: Claude Opus 5.5 (the writer gate fell back from Claude Fable 5.2),
2026-12-15. Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. The Claude Fable 5.2 slot returned
nothing and counts as not done.

## Gemini 4 Carbon

Blocking:
1. Models used: accepted. Verification is by Gemini 4 Carbon (the ASan/UBSan unit test, EXP-U19 record) and
   Claude Fable 5.2 (EXP-U19-ver). Review lists only the three valid critics. The judge rebuilds the line from the
   last clean round.
2. Single call, preconditions and limits: accepted. Paragraph 1 has no hypercall identifier. Paragraph 2 says the
   overflow needs a host TSC of at least 2 GHz and the TSC-deadline timer. It also says the far timer has to be
   the nearest timer on that CPU, which holds when the guest stops its periodic timer and blocks there. CPU 0 runs
   the one-second calibration timer (time.c:2687 and 2127), so it isn't affected. The reproducer uses
   now + 2^62 ns + 1.5 s for a TSC between 2 and 4 GHz instead of the tsc_shift formula, and step 2 says to stop
   the periodic timer and block.

Non-blocking:
- Width: accepted (all prose and path lines are within 75 columns).
- Commit citation: accepted (fd1291a826e1 with its subject).
- IRQ link in the loop: accepted in words ("The timer interrupt fires at once and raises the timer softirq again").
- Guard for the subtraction: rejected. stime2tsc() on staging and stable-4.22 converts only a positive delta
  (`if ( stime_delta > 0 )`), and stable-4.18 to 4.21 clamp a negative delta to 0. The subtraction isn't part of
  the bug.
- Tense mixing: accepted (the behaviour stays in the present, the run in the past).
- "This needs": accepted (explicit subject).
- Pronouns: accepted ("my tracker", "My RFC").
- Possessive and narration: accepted ("the Xen debug key 'd'"; the "I ran the test" paragraph is gone).
- Route decisions: kept.

## Gemini 4 Neon

Blocking:
1. TSC of 2 GHz and the formula: accepted (see Carbon 2). The precondition says "at least 2 GHz", which covers
   exactly 2.0 GHz. The reproducer value is the one for 2 to 4 GHz.
2. Pinning dom0 and the baseline timing: accepted. Step 1 pins dom0 away from the test CPU. The text says
   "Before the timer guest started", which matches far_stockn-dom0.log.
3. Identifier and scope in sentence 1: accepted. The opening names the kernel of an x86 guest, and paragraph 2
   says PV, PVH and HVM guests can make the hypercall, but only PV was tested.
4. Verification boundary: accepted. The scope paragraph says what ran (a 64-bit PV guest, unmodified and
   saturating builds on e1b61f9f54f7, nested under KVM) and what was read (the HVM, PVH, Viridian and vLAPIC
   paths, staging 217b999d4264, the stable branches).
5. Models used: accepted, as Carbon 1.

Non-blocking:
- Width and commit hash: accepted.
- Person and internal phrasing: accepted.
- Timeline split: accepted (the public paragraph names the 12 December Viridian RFC by date and subject).
- Pronouns and tense: accepted.
- Orphan definite noun phrase: accepted ("From the code, this is what happens. stime2tsc() converts ...").
- Heavy subject: accepted ("Two more guest paths reach the same conversion: ...").
- Possessive: accepted.
- Omission marker: accepted (`[...]`).
- Clamping sentence and saturation ceiling: the referent is accepted ("Clamping each guest entry point instead
  ..."). The ceiling is rejected: a patchless report states the property, and the value is the maintainers' choice.

## GPT 6.3 Astra

Blocking:
1. Unrestricted, permanent effect: accepted. The opening states the observed result and its scope (one pinned PV
   guest, 40 seconds, the 'd' key). The general claim is limited in paragraph 2 and in the scope paragraph ("not
   what that does to a whole host under load").
2. "dom0 stopped answering": accepted ("SSH connections to dom0 timed out after the timer was set").
3. "nothing to embargo": accepted ("I'm not asking for an embargo.").
4. RFC link: accepted (named by date and subject, no link).

Non-blocking:
- Subject: kept.
- Opening order: accepted.
- "This needs": accepted.
- "our tracker" and the invitation: accepted.
- Explanation, table and history: partly accepted. The path block and history stay, because they say where the bug
  is, as Xen's reporting guidance asks. The narration is shorter.
- Heavy subject: accepted.
- "have the same code": accepted ("Comparing the source on 15 December ... an older form with the same unchecked
  shift").
- Numbered steps and plain-text evidence: kept.
- Remedy in words: kept.
- Verification sentence: accepted.
- Evidence references: accepted. One link; the 13 December unit test is copied unchanged into the proof folder.
- Models used: kept on one line.
- D6 note: noted.
