# Page 37, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "The fix is the open pull request [qubes-vmm-xen#226][pr226].". As in round 1: "open" tells the reader that the fix hasn't shipped, which is why the workaround follows.
1. Rejected: REPLACE "The interrupt bug is in the class of earlier Xen advisories, so this audit reported it to the Xen security team.". "the Xen security team" names who got the report; "Xen security" is vaguer, and the cut isn't shorter.
2. Rejected: REPLACE "The attacker would be a compromised device-model stubdomain of a qube with PCI passthrough, such as `sys-net-dm` or `sys-usb-dm`, and the...". As in round 1: the cut says the attacker "can cross" into Xen, which was not shown on Qubes.
3. Accepted: REPLACE "The only demonstration was on upstream Xen `staging`, booted in QEMU with Intel VT-d, where an unprivileged domain crashed Xen.".
4. Rejected: DELETE "All of them are still worth fixing: the lock leak turns a refused qube start into a machine that has to be powered off, and the interrupt...". The brief asks each page to say why it is still worth fixing.
5. Rejected: DELETE "| Shown by | The lock leak live on a throwaway nested Xen 4.19, the interrupt crash booted on upstream Xen `staging`, and the rest with b...". Every page of this folder has a Shown by row, so readers can compare pages at a glance.
6. Rejected: DELETE "| Fix | Patches in this repository |". Most pages of this folder have a Fix row; it tells the reader at a glance where the fix is.
7. Accepted: REPLACE "But on that error path, and on the `-EINVAL` and `-EEXIST` ones, `XEN_DOMCTL_createdomain` returns without releasing `domctl_lock`.".
8. Rejected: DELETE "Running qubes can't shut down cleanly, forcing a hard power-off.". The sentence turns the hypercall names into what the user sees.
9. Accepted: REPLACE "A harness found that the version of patch 1011 in `qubes-vmm-xen` `main`, on Xen 4.22 `domid.c`, is correct.".
10. Accepted: REPLACE "The bug class is that of XSA-428".
11. Rejected: REPLACE "So it goes to the Xen security process first, and it stays below the QSB bar until a live proof on bare metal with an IOMMU.". "handles it" says more than the record shows: the Xen security team hasn't answered.
12. Accepted: REPLACE "VMX: with `vpid=0` set or VPID hidden, Xen never runs `INVEPT` after any EPT or P2M map change, for the whole host uptime".
13. Accepted: REPLACE "AMD 3DNow!: `FEMMS` needs `get_fpu()` under lazy FPU switching, and without it the host can crash".
14. Rejected: REPLACE "later fixed the remaining over-read of the input in `lz4_uncompress()` of `unlz4`.". As in round 1: no possessive on a code name.
15. Accepted: REPLACE "Domain IDs are handed out in order, so the ID of a qube you start now shows how many IDs have been used since boot.".
16. Accepted: REPLACE "To keep an untrusted qube from churning disposable domain IDs without confirmation before the fix, clear its `default_dispvm`".
17. Accepted: REPLACE "The patches are the `20` files in".
18. Rejected: REPLACE "The sources tested were". The cut leaves a fragment (S6).
19. Rejected: REPLACE "The audit read these parts of Qubes's `xen-4.19.6-7` line by line, `74,295` lines in all:". "line by line" is the method the old page claims; "covered" could mean any kind of review.
20. Accepted with a change: REPLACE "On a throwaway nested Xen `4.19`, the lock leak hung before the fix and returned a clean error after it.", applied as "On a throwaway nested Xen `4.19`, the toolstack hung before the fix, and after it the failed domain creation returned a clean error.". The old page's "live hang -> clean error" is about the toolstack hanging, not domain creation; the new wording keeps both halves right.
21. Accepted: REPLACE "which is exactly the fix of this audit's earlier".
22. Rejected: REPLACE "The GRUB mail's message ID is". The cut leaves a label instead of a sentence.
23. Accepted: REPLACE "What the check found, the proof files and the command to re-run it".
24. Rejected: REPLACE "The proof files its result as Class A1 / A2 / B / C.". The cut leaves a label instead of a sentence.
25. Rejected: REPLACE "To re-run it from a clone of this repository:". "a repository clone" stacks two nouns, and pages 28, 30 and 34 to 36 use the same sentence before this kind of command.
26. Accepted: REPLACE "Finding IDs and the hostile reviews (links)".
27. Accepted: REPLACE "They found that none of the findings meets the live-demonstrated QSB bar, and `16-opus` noted the unbounded `digl`/`girq` allocation.".

## Reader

The reader restated the lead. Answer 5: (a) After a failed creation with the fix: the records say the dom0 lockup was gone in the live nested-Xen test; they don't describe stopping, pausing and unpausing each qube (follow-up in SUMMARY.md). (b) No interrupt claim was verified on a Qubes host with an IOMMU, as the page says. (c) The status table: the source has all seven rows in one table, and the render pass checks it. The Threat model row still said the bug "crosses" into Xen, which was not shown on Qubes; it now says the bug is at that boundary.

## Other changes after this round

The Threat model row under answer 5. Round 3 reviews the result and is the last round for this page.
