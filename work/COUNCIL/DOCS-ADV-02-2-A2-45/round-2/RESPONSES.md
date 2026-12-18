# Page 45, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "If the kernel inside one of your HVM qubes is compromised, it can make the Xen 4.19 hypervisor follow a NULL pointer and stop the whole c...". As in round 1: the plain version avoids the noun stack "HVM qube kernel".
1. Accepted: REPLACE "An isolated nested Xen 4.19.6 test showed only a crash: no data was read or changed. It did not run on a real Qubes desktop.".
2. Rejected: DELETE "This is not a security vulnerability under the Qubes threat model.". The brief asks each page to say plainly that the findings are not security vulnerabilities under the Qubes threat model.
3. Accepted with a change: REPLACE "It is still worth fixing quickly. On Xen's own scale, a guest that can crash the host is XSA material, and the attacker here is a qube th...", applied as "It is still worth fixing quickly: on Xen's own scale, a guest that can crash the host is XSA material, and the attacker here is a qube that Qubes treats as untrusted (`sys-net`, `sys-usb`).". The worth-fixing statement stays, with the two reasons joined to it.
4. Accepted: REPLACE "The file name keeps MEDIUM so that links keep working.".
5. Accepted: REPLACE "A live run in a nested Xen 4.19.6 test machine, a sanitizer test, a fuzzer and disassembly of the release binary. Not on a real Qubes dom0.".
6. Accepted: REPLACE "Only the kernel of an **HVM** qube can trigger it, because only HVM qubes get an emulated IO-APIC.".
7. Accepted with a change: REPLACE "A hostile review removed an `ASSERT_UNREACHABLE()` from the first draft of this check.", applied as "A hostile review removed the draft's `ASSERT_UNREACHABLE()`.". "A hostile review", so the sentence has its article.
8. Rejected: REPLACE "Another hostile review traced what happens after the fix when a device model". "also … also" in one sentence; the old wording is clear.
9. Rejected: REPLACE "That part was checked by reading the source, not by a test.". The cut leaves a fragment (S6).
10. Rejected: REPLACE "Evidence, kept separate by kind". "kept separate by kind" tells the reader that the evidence tiers are kept apart, which matters here.
11. Rejected: REPLACE "The run had help from the test set-up: a small custom PVH dom0 created the guest with raw hypercalls, without libxl, a stubdomain QEMU or...". As in round 1: "with help from the test set-up" keeps the evidence tier.
12. Rejected: REPLACE "The `stdvga` libFuzzer harness (`stdvga.c` + `intercept.c` + `ioreq.c`) found the bug. It stopped at input 6,107". "found the bug" says that this harness is where the finding came from.
13. Accepted: REPLACE "In the disassembly of the release build (`objdump`, from a hostile review),".
14. Not found in the text: DELETE "The IO-APIC crash `0012` has no matching bulletin because the tracker marks such denial of service \"No\", as it did for XSA-463." (the text had changed).
15. Accepted: REPLACE "The other Xen fixes in the same series".
16. Accepted with a change: REPLACE "It needs the kernel of an HVM qube with 2 or more vCPUs, and default Qubes `sys-net` and `sys-usb` both run with 2 vCPUs.", applied as "It needs the kernel of an HVM qube with at least 2 vCPUs, and `sys-net` and `sys-usb` each have 2 by default.". "the kernel of an HVM qube" instead of the noun stack "an HVM qube kernel".
17. Accepted with a change: REPLACE "Patch `0014` is a backport of upstream `d63b2c60f7` (Jan Beulich).", applied as "Patch `0014` backports upstream commit `d63b2c60f7` by Jan Beulich.". "upstream commit … by Jan Beulich" instead of a possessive on a name.
18. Accepted: DELETE "It is the follow-up `F1` of a review, described below.".
19. Not found in the text: REPLACE "Patch `0018` fixes a live update that was started by a ring connection that is later ignored, and stayed \"pending\" forever, holding bac..." (the text had changed).
20. Accepted: REPLACE "The earlier claim that out-of-bounds reads were impossible was too strong. The old code copied the path before checking it, so a concurre...".
21. Rejected: REPLACE "After installing a Xen build that contains XSA-549 or this series, confirm that the installed `xen-hypervisor` version is the one that sh...". `rpm -q` shows the version, not what it contains; the old wording says to compare the version with the one that ships the fix.
22. Accepted: REPLACE "The reviews confirm the patches and the placement; they do not demonstrate any security impact, so nothing here should be promoted on the...".
23. Accepted: REPLACE "The review of all 19 patches was a code and policy review by one model: no live Qubes or nested-Xen run, and it did not make the `0001` o...".
24. Accepted: REPLACE "This audit found the bug independently, but XSA-549 (CVE-2026-142566) credits someone else.".
25. Accepted with a change: REPLACE "The proof reports Class A1 / A2 / B / C: `0` dynamic indirect calls across 9 `xen-syms` builds, and `0` function pointers in `struct hvm_...", applied as "The proof files its result as Class A1 / A2 / B / C.". "The proof files its result as", as on the other pages; the counts follow.
26. Accepted: REPLACE "What the check found, the proof files and the command to re-run it".
27. Accepted: REPLACE "On 18 December 2026 the page was corrected in two places.".
28. Accepted: REPLACE "The reviews and the internal tracking IDs (links)".

## Reader

The reader restated the lead. Answer 5: (a) The build statement covered the first 18 patches; it now says so, and `0019` has its own record in the patch folder's README. (b) The claim that no Qubes package carries XSA-549 now names its source: the fix-state check of 16 December 2026 that Advisory 82 cites. The lab's package freshness is a different question. (c) XSA-549 itself was not run in the nested test, which used `0012`; the fix section now says so, and the Verify section says what each build should produce and to check `xl info` after the reboot.

## Other changes after this round

The changes under answer 5. Round 3 reviews the result and is the last round for this page.
