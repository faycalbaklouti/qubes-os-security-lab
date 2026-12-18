# Page 45, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "If the kernel inside one of your HVM qubes is compromised, it can make the Xen 4.19 hypervisor follow a NULL pointer and stop the whole c...". As in rounds 1 and 2: the plain version avoids the noun stack "HVM qube kernel".
1. Rejected: DELETE "This is not a security vulnerability under the Qubes threat model.". The brief asks each page to say plainly that the findings are not security vulnerabilities under the Qubes threat model.
2. Rejected: REPLACE "It is still worth fixing quickly: on Xen's own scale, a guest that can crash the host is XSA material, and the attacker here is a qube th...". The brief asks each page to say why it is still worth fixing.
3. Accepted: REPLACE "Xen correctly marks the guest as crashed. But the function that does the check (`hvm_mmio_accept()`) then still answers "yes, this access...".
4. Accepted with a change: REPLACE "For the steps past the end of the window, the emulator asks "which IO-APIC is this?", gets "none" (a NULL pointer), and uses it anyway.", applied as "Beyond the window, the emulator finds no IO-APIC and uses the NULL pointer anyway.". Shorter, as proposed, but "uses the NULL pointer anyway" keeps the plain wording of the old page instead of "dereferences".
5. Accepted: DELETE "The hypervisor itself then faults and the computer stops.".
6. Accepted: DELETE "No controllable write and no information leak were found.".
7. Accepted: REPLACE "Only **HVM** qube kernels can trigger it: only HVM qubes get an emulated IO-APIC.".
8. Accepted: REPLACE "The extra NULL checks of `0012` in `vioapic_read()` and `vioapic_write()` are optional hardening.".
9. Accepted: REPLACE "XSA-549 itself was not run in the nested test, which used `0012`.".
10. Rejected: REPLACE "A hostile review removed the draft's `ASSERT_UNREACHABLE()`.". The sentence needs its article: "A hostile review".
11. Rejected: REPLACE "Another hostile review traced what happens after the fix when a device model (an "ioreq server") also covers the address. The rejected ac...". The current wording says who traced it and how, in two clear sentences.
12. Rejected: REPLACE "Evidence, kept separate by kind". As in round 2: "kept separate by kind" tells the reader that the evidence tiers are kept apart.
13. Rejected: REPLACE "The run had help from the test set-up: a small custom PVH dom0 created the guest with raw hypercalls, without libxl, a stubdomain QEMU or...". As in rounds 1 and 2: "The run had help from the test set-up" keeps the evidence tier.
14. Rejected: REPLACE "The `stdvga` libFuzzer harness (`stdvga.c` + `intercept.c` + `ioreq.c`) found the bug. It stopped at input 6,107". As in round 2: "found the bug" says that this harness is where the finding came from.
15. Rejected: DELETE "The only outcome found here is a fatal fault at `NULL + 0x18`, with no privilege gain, no controlled memory write and no data leak, and i...". The section gives both reasons for readers who arrive through its anchor.
16. Accepted: REPLACE "It is kept out of folder `01` **only because it has not been triggered on a running hypervisor**, so no security impact was demonstrated,...".
17. Accepted: REPLACE "The IO-APIC crash `0012` has no matching bulletin because the tracker marks such denial of service "No", as it did for XSA-463.".
18. Accepted: REPLACE "Patch `0001` fixes a race of two vCPUs of an HVM guest on the emulated interrupt controller (PIC), which can leave it in a state where Xe...".
19. Accepted: REPLACE "As an optional mitigation for `0002` and `0003`, verified only in nested Xen, adding `loglvl=warning/info` to the Xen command line rate-l...".
20. Rejected: REPLACE "Patch `0004` fixes a timer check that reads one element past a two-element array, which an HVM guest kernel can reach.". The cut makes it unclear whether the kernel or the check reads past the array.
21. Accepted: REPLACE "Patch `0005` is a backport of upstream `5b1185cf26`".
22. Rejected: DELETE ", added to the series later,". "added to the series later" explains why the build statement covers only the first 18 patches, which the reader asked about.
23. Accepted: REPLACE "The tests were a stateful `xenstored` libFuzzer harness".
24. Accepted with a change: REPLACE "A hostile review found three bugs in the first draft and fixed them:", applied as "A hostile review fixed three bugs in the first draft:". "A hostile review", so the sentence has its article.
25. Accepted with a change: REPLACE "Patch `0018` fixes a live update that was started by a ring connection that is later ignored, and stayed "pending" forever, holding back ...", applied as "Patch `0018` fixes a live update that stayed "pending" forever, holding back every new transaction, when `xenstored` later ignored the ring connection that started it.". As in round 2: it is `xenstored`, not Xen, that ignores the connection.
26. Accepted: REPLACE "It is dom0 only, with no security impact demonstrated.".
27. Rejected: REPLACE "After installing a Xen build that contains XSA-549 or this series, confirm that the installed `xen-hypervisor` version is the one that sh...". As in round 2: `rpm -q` shows the version, not what it contains.
28. Rejected: DELETE "One model reviewed all 19 patches for code and policy without running Qubes or nested Xen.". The Limits section lists what the reviews did not do; readers shouldn't need the fold for it.
29. Rejected: REPLACE "The proof files its result as Class A1 / A2 / B / C.". The cut leaves a label instead of a sentence.
30. Rejected: REPLACE "To re-run it from a clone of this repository:". Pages 28, 30 and 34 to 44 use "To re-run it from a clone of this repository:" before this kind of command.
31. Rejected: DELETE "Corrections on 18 December 2026: ". The date stays: the corrections of every page are dated.
32. Accepted: REPLACE "A completed `anthropic/claude-fable-5-2` [review]".
33. Accepted: REPLACE "The review files use internal tracking IDs:".

## Reader

The reader restated the lead. Answer 5: (a) Whether Qubes shipped XSA-549 after the check of 16 December 2026 is not in the records; the page dates the claim (follow-up in SUMMARY.md). (b) No nested run with XSA-549 was done; the page says so (follow-up). (c) `0019`: the page says that it was added later and that the patch folder's README records its build and test. (d) The control-flow summary called the crash a "data read", but the live trace faults in `vioapic_write` on a store; it now says "data access", as the proof does, here and in the same sentence on page 37.

## Other changes after this round

The control-flow wording under answer 5. This is the third and last round for this page, and its result was clean.
