# Page 45, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "If the kernel inside one of your HVM qubes is compromised, it can make the Xen 4.19 hypervisor follow a NULL pointer and stop the whole c...". The plain version avoids "dereference" and the noun stack "HVM qube kernel".
1. Accepted: REPLACE "By default the HVM qubes are `sys-net` and `sys-usb`, plus any Windows or other HVM qube.".
2. Accepted: REPLACE "This was shown in an isolated nested Xen 4.19.6 test machine, not on a real Qubes desktop, and it is a crash only: no data was read or ch...".
3. Rejected: DELETE "It is still worth fixing quickly.". The brief asks each page to say why it is still worth fixing.
4. Accepted: REPLACE "One patch of the series, `0013`, is different: it is in the class of a Qubes bulletin and stays below the bar only because it was not tri...".
5. Accepted: REPLACE "When a guest touches an emulated device, Xen first checks that the whole access fits inside that device's address window. The emulated IO...".
6. Accepted: REPLACE "Xen notices this and marks the guest as crashed, which is correct.".
7. Accepted with a change: REPLACE "The only guard is an `ASSERT`, and release builds, including the one Qubes ships, leave `ASSERT`s out.", applied as "The only guard is an `ASSERT`, which release builds, including the one Qubes ships, leave out.". No possessive on a project name; the sentence keeps "the one Qubes ships".
8. Accepted: REPLACE "The fault is always a read or write near address 0 (`NULL + 0x18`). While Xen runs an HVM guest, that address range is not mapped, so the...".
9. Accepted: DELETE "On a default install that is `sys-net` and `sys-usb`, and Windows and other HVM standalone qubes as well.".
10. Accepted: REPLACE "It also makes `vioapic_read()` and `vioapic_write()` check at run time that an IO-APIC was found, and otherwise refuse the access.".
11. Accepted with a change: REPLACE "The run was live and nested, with help from the test set-up: a small custom PVH dom0 created the guest with raw hypercalls, with no libxl...", applied as "The run had help from the test set-up: a small custom PVH dom0 created the guest with raw hypercalls, without libxl, a stubdomain QEMU or a real Qubes dom0.". "with help from the test set-up" keeps the evidence tier: the run was assisted by a custom dom0.
12. Accepted: REPLACE "The source-bound ASan/UBSan test `t11` runs the unmodified Xen source in a user-space harness, in the release-build configuration.".
13. Accepted: DELETE "To read the nested logs, note what a hostile review found.".
14. Accepted: DELETE "That line does not tell the two runs apart.".
15. Accepted: REPLACE "The deciding signal is the Xen panic: present before the fix, absent after.".
16. Accepted: REPLACE "This rule explains the placement of `0012`, and of `0001`, `0002`, `0003` and `0014`, only.".
17. Accepted: REPLACE "The IO-APIC crash `0012` has none, because the XSA tracker marks such denial of service".
18. Accepted: REPLACE "The kernel of **every default Qubes PVH and HVM qube** can reach it (`untrusted`, `work`, `personal`, `sys-firewall`, `sys-whonix`, `sys-...".
19. Accepted: REPLACE "Only PV guests can reach it, which on Qubes means a device-model stubdomain that is already compromised.".
20. Accepted: REPLACE "A hostile review notes that the mitigation is only partial on 4.19, whose `memory_type_changed()` lacks newer upstream conditions.".
21. Accepted: REPLACE "That includes a bzip2 heap write overflow, and an LZ4 multi-chunk write overflow that a hostile review found.".
22. Accepted: REPLACE "A hostile review extended the fix to delayed live-update requests and to stale stubdomain target links.".
23. Accepted: DELETE "It is a follow-up from a hostile review.".
24. Accepted with a change: REPLACE "An earlier note here said that a hostile review showed it cannot read out of bounds. A later review found that too strong, because the ol...", applied as "The earlier claim that out-of-bounds reads were impossible was too strong. The old code copied the path before checking it, so a concurrent reader might in theory read past the shared buffer. This was not tested.". "in theory" stays: the read past the buffer was not shown.
25. Accepted: DELETE "They are exactly the qubes that Qubes already treats as likely to be compromised.".
26. Accepted: REPLACE "This reduces exposure by construction, because PVH guests are created without these emulated devices, but it was not tested as a mitigation.".
27. Accepted: REPLACE "There was no test on a real Qubes dom0, and none with libxl, a stubdomain QEMU or an ioreq server.".
28. Accepted: REPLACE "The package freshness of the live Qubes OS 4.3.2 lab (`latest` + `security-testing`) was not checked by this lane or its reviewers.".
29. Accepted: REPLACE "This audit found the bug independently and reported it on 10 December, but XSA-549 (CVE-2026-142566) credits someone else.".
30. Accepted: REPLACE "A separate check asked whether these Xen bugs could give a guest control of Xen's instruction pointer (`RIP`). They can freeze domain cre...".
31. Accepted: REPLACE "The proof files its result as Class A1 / A2 / B / C:".
32. Accepted: DELETE "So all 18 patches have completed dual `claude-fable-5-2` and `gemini-4-carbon` reviews.".

## Reader

The reader restated the lead. Answer 5: (a) What each patched build produces: the Verify section now says that with `0012` only the guest crashes, and that with XSA-549, which refuses the access, there is no `FATAL PAGE FAULT` either. (b) The Workaround row now gives the same condition as the section: Linux HVM qubes without PCI devices. (c) The 19th patch: `0019` is the bunzip2 follow-up `F1` of the review, added later; the series section and the review records now say so, from the patch folder's README. The build statement about 18 patches is the old page's and stays. (d) The running version: the Verify section now says to check `xl info` after the reboot.

## Other changes after this round

The four changes under answer 5. Round 2 reviews the result.
