# XEN-KITS-vpic, answers to round 1

Author of the answers and the revised mail: Claude Opus 5.5 (the writer gate fell back from Claude Fable 5.2),
2026-12-15. Valid critiques: GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon. The Claude Fable 5.2 slot returned
nothing and counts as not done.

The input of round 1 was the aws copy of `vpic/mail.txt`. The revision answers every point below. It is still a
patchless report to security@xenproject.org alone (PLAN.md, decision after round 1).

## Gemini 4 Carbon

Blocking:
1. Fix wording and prototype: accepted. The fix paragraph now says the byte that holds poll must never be written
   without the vPIC lock. It describes the tested build exactly: poll is tested and cleared with the lock held in
   `vpic_ioport_read()`, and only then is `vpic_intack()` called. It cites the e1b61f9f54f7 run of 1,000,000
   iterations first, then the fd1959f8f6f5 run of 12 December. Nothing points at `vpic_intack()` as the place to
   clear poll.
2. Mechanism: accepted. The BUG_ON now fires in the `vpic_intack()` call of the same poll read, after the stale
   store put special_mask_mode back to 0 while the output stayed asserted.
3. Public date and person: accepted. The mail now says the bug is public since 5 December (tracker d43756b8)
   and the first logs since 12 December. "our" became "my".
4. Models used: accepted. Tests are by Claude Fable 5.2 (the 14 December builds) and Claude Opus 5.5 (the 15
   December runs). Review lists only the three critics with valid round-1 critiques. The judge rebuilds the line
   from the last clean round. The S6 length warning stays: the brief wants one physical line, and every step has
   to be named.

Non-blocking:
- Attacker privilege and guest type: accepted (the kernel of an x86 HVM guest, and PVH and PV have no emulated PIC).
- Macro in the opening: accepted (paragraph 1 says "a bug check in its vPIC code").
- Modality and meta-narration: accepted ("From the code, I think this is the race"; "I ran the test" removed).
- Call site line: accepted (vpic.c:365).
- Commit citation: accepted (00a70f44a68c with its subject; no sentence starts in lowercase).
- XTF preconditions: partly accepted. The three steps stay, and step 1 names the in-service, masked and pending
  interrupts. The test source in the proof folder has the rest.
- Console excerpt: accepted (banner line with debug=n, `[...]` for the cut, no possessive on Xen).
- 12 December commit URL: accepted. The 12 December logs are copied unchanged into the new proof folder
  (logs/2026-12-12/vpic), so the mail links only that patch-free folder.
- Existential and invitation: accepted ("I'm not asking for an embargo." replaces both).

## Gemini 4 Neon

Blocking:
1. Fix description and tree parity: accepted, same change as Carbon 1. The e1b61f9f54f7 fixed run comes first, so
   the before and after runs are on the same tree.
2. Crash mechanism and direction: accepted. The mail says the OCW3 write enables special mask mode and raises
   the output, and the stale store disables it again while the output stays asserted.
3. Verification scope: accepted. "I ran the test" and the code-reading sentence are gone. The scope paragraph
   says the runs were nested under KVM and none on bare metal. Staging 217b999d4264 and the stable branches were
   compared by source only, and the race without the serial port wasn't tried.
4. Models used: accepted, as Carbon 4.

Non-blocking:
- Subject restated: accepted (the body opens with the observed result).
- Long second sentence: accepted (split).
- ISA precondition: accepted (IRQ0 from the PIT and IRQ4 from the serial port).
- Person, jargon and year: person and jargon accepted. The year is rejected: the Date header carries it, and
  xen-devel mails use day and month.
- W12 and banner: accepted.
- Call path, slave PIC and width: line 365 and the 75-column width are accepted. The slave PIC isn't mentioned,
  because no claim was made or tested for it.
- Noisy commit URL: accepted (see Carbon).
- Models used phrasing: partly accepted. "finding and first reviews" stays, because the source records name four
  models for those shared steps. Tests and review are fixed.

## GPT 6.3 Astra

Blocking:
1. Inference marked late: accepted ("From the code, I think this is the race."; the "next read" claim is gone).
2. "within 20 seconds": accepted ("The test harness saw the panic about 20 seconds after the test reported that
   its setup was ready").
3. "I ran the test.": accepted (removed).

Non-blocking:
- Subject repeated: accepted.
- "release build of staging": accepted in substance. "unmodified Xen release build (staging e1b61f9f54f7,
  debug=n)" keeps the Xen term and adds debug=n.
- Public paragraph: accepted.
- Stable comparison: accepted ("Comparing the source on 15 December").
- Older result first: accepted (same-tree result first).
- Code-reading sentence: accepted (removed).
- Evidence labels: accepted (one link, with the folder of the 12 December logs named).
- Models used S6: kept on one line, as advised.
- Editorial choices and CHOICE B: kept.
