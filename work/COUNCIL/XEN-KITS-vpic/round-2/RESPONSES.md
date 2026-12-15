# XEN-KITS-vpic, answers to round 2

Author of the answers and the revised mail: Claude Opus 5.5, 2026-12-15. Valid critiques: GPT 6.3 Astra and
Gemini 4 Neon. Gemini 4 Carbon timed out (900 s) and counts as not done.

New evidence for round 3 is in `evidence-vpic.md`, section "Added for round 3": a source comparison of
stable-4.17 to stable-4.22 on 15 December, the two test builds, and the console lines. The proof README has the
same table ("Same code on the stable branches") and the publication dates ("When each bug was first published").

## Gemini 4 Neon

Blocking:
1. Stable range and dangling participle: accepted. stable-4.17 is security supported until 2027-12-12 and has the
   same functions. The comparison is now in the evidence file and the proof README. The sentence reads "I compared
   the source on 15 December: stable-4.17 to stable-4.22 have the same vpic_ioport_read() and vpic_intack()."
2. The two test builds: accepted. The fix paragraph now says that in the 15 December build, Xen reads and clears
   poll in vpic_ioport_read() with the lock held. It then drops the lock and calls vpic_intack(), which takes the
   lock itself. It calls the 12 December build "an earlier build on fd1959f8f6f5, which also held the lock for the
   other register reads". "tested tests" is gone.
3. Device-model precondition: accepted. Paragraph 2 now says the guest kernel needs no privileges beyond its own,
   and its device model and the toolstack only do their normal work. It also says the test used IRQ4 from the
   serial port that QEMU emulates.

Non-blocking:
- "(links below)": accepted ("link below").
- IRQ0 in service and masked before the OCW3 step: accepted ("In my test IRQ0 is in service and masked, and IRQ4 is
  pending.").
- 5 December date on the linked page: accepted (proof README, "When each bug was first published").
- Console line skipped: accepted (the "(XEN) CPU:    3" line is included).
- Colon sentence: accepted (split).
- Heavy embedded subject: accepted ("Suppose vCPU 1 enables special mask mode with an OCW3 write between the load
  and the store of that byte.").
- Lowercase sentence start: accepted ("In vpic_ioport_read(), Xen clears ...").

## GPT 6.3 Astra

Blocking:
1. Stable range: accepted, as Neon 1. The comparison now has its evidence and starts at stable-4.17.
2. "It needs ... two ISA interrupts": accepted ("PVH and PV guests don't have an emulated PIC. My test used two ISA
   interrupts: ...").

Non-blocking:
- Subject and opening: kept.
- "release build": accepted ("an unmodified release build (debug=n) of Xen staging e1b61f9f54f7").
- 20 seconds: kept as an observation of that run.
- Public sentence: accepted ("I published the first logs of it crashing staging on 12 December").
- Inference marker and source list: kept.
- Commit reference: kept, with the word "commit".
- Omission marker: accepted (line included instead).
- Universal fix requirement and verb repetition: accepted ("A fix has to make sure the poll read can't undo a
  locked update of the other mode bits.").
- Scope sentence: accepted ("All tests ran nested under KVM, not on bare metal.").
- Link and token: kept.
- Models used: kept on one line. The S6 warning stays for that line.
