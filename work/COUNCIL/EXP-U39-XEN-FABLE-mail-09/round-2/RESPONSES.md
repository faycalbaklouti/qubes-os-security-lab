# Responses to council EXP-U39-XEN-FABLE-mail-09, round 2

Author: Claude Opus 5.5. The revised text was written at 17:13 UTC on 15 Dec, after this round's critiques. These answers were written at 21:23 UTC, in a new session, after checking the 17:13 text against every point and making the small edits named below. Round 3 judges the result. Two valid critiques (GPT 6.3 Astra, Gemini 4 Neon); Gemini 4 Carbon timed out.

## GPT 6.3 Astra

BLOCKING 1, the reset failure. Fixed. The mail now says: "libxl logged twice that it couldn't reset this device ("The kernel doesn't support reset from sysfs"), and the detach still succeeded. The stale entry is state in Xen, not in the device, but I didn't test a device that libxl can reset." Source: `logs/shipped-build.log` lines 27-29 (`pci_detach_rc=0` after the two reset errors).

BLOCKING 2, "So one guest denies service to another domain". Fixed. The sentence is gone. Paragraph 2 now says what was observed: "While that vector was masked, dom0 got no interrupts from the device and didn't see a USB tablet that was plugged in. After the old guest unmasked it, dom0 saw the tablet." Source: in `logs/shipped-build.log`, dom0's xHCI interrupt count stays at 41 while the old guest holds the mask (`TABLET_SEEN_AFTER_STALE_MASK=no`) and rises to 79 after the unmask (`TABLET_SEEN_AFTER_STALE_UNMASK=yes`).

Non-blocking, subject: accepted. "old owner keeps access to MSI-X mask bits after forced detach".

Non-blocking, the condition stated twice: accepted. "This requires an administrator to force the detach (xl pci-detach -f) while at least one of the guest's vectors is still bound".

Non-blocking, "opt-in, which limits how often": accepted. The frequency claim is gone from the mail. CLASSIFY.md keeps the narrower finding for the priority.

Non-blocking, "all logs": accepted. "The reproducer and the test logs are public in my tracker".

Non-blocking, the untested pci_remove_device() consequence: accepted. It is out of the mail.

Non-blocking, "A rebuild ... ran": accepted. "I repeated the test on a build with only one change".

Non-blocking, "nothing reached dom0": accepted. "The mask state in dom0 didn't change, and dom0 saw the tablet."

Non-blocking, versions: accepted. "I ran only Xen 4.19.6. I found the same logic in stable-4.19 through stable-4.22 and staging by reading."

Non-blocking, the sentence repeating the question: accepted. It is deleted, and the question stands alone.

CHOICE (cleanup at deassignment): noted. The mail asks the question and says which way the test build went.

## Gemini 4 Neon

Verdict "ready after the non-blocking changes".

Non-blocking, `of`-phrases: accepted where a single possessive reads better and W12 allows it (at most one possessive per sentence, none on an identifier). Changed at 21:19 UTC: "one of the guest's vectors", "dom0's vectors", "A's vector", "dom0's bits", "the old owner's MSI pirqs" (twice), "the new owner's descriptors". "the vector of entry 0" stays, because the entry number isn't an owner.

Non-blocking, "happens" and tense: fixed in the 17:13 text. The precondition is present tense ("This requires ... is still bound ... doesn't finish the unplug"), and step 4 reads "It prints dom0's bits".

Non-blocking, scope: (1) the "denies service" sentence is gone (Astra 2); (2) step 5 names entry 0 as "the one dom0 uses"; (3) the last paragraph says "The MSI-X table emulation involved is x86-only."

Non-blocking, pronouns and agency: fixed. "I repeated the test", "that drops the table entry too" (the old owner is the subject of that clause's antecedent), and "None of the Qubes patches touches vmsi.c or passthrough/pci.c."

Non-blocking, reproducer details: (1) step 2 now says "With upstream xl, the guest or its device model has to leave the unplug request unanswered until it times out, and I didn't try that." `xl debug-key i` isn't added: `Q` printed the binding in the run, and a second key adds nothing the reader needs. (2) step 4 says the arguments are the BAR, the table offset, the first entry and the number of entries. (3) the cause paragraph gives `vmsi.c:329-398 and 400-490` and `vmsi.c:201-222`. The `XEN_DOMCTL_deassign_device` range isn't added, because the paragraph names the function that owns the state and W11 limits identifiers per sentence.

CHOICE (undo the bindings in Xen, keep the question): noted. The `-ERESTART` point about `pci_clean_dpci_irq()` is a fair design note for the maintainers, and it supports keeping the question open instead of proposing an answer.
