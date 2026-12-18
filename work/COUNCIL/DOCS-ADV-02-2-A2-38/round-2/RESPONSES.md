# Page 38, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "Every HVM qube on Qubes OS 4.3.2 has a stubdomain that runs QEMU 9.0.2, which lacks upstream fixes from 9.1 to 11.1 for devices these qub...". As in round 1: the noun stack "Every Qubes OS 4.3.2 HVM stubdomain" reads worse, and "for devices these qubes use" limits the claim.
1. Accepted: REPLACE "There is no workaround on this page, because the effects stay inside the qube's own stubdomain.".
2. Rejected: DELETE "Qubes `main` (R4.4) moves the stubdomain to QEMU 11.1.3.". As in round 1: it tells the reader in the lead that the next release has the upstream fixes.
3. Accepted with a change: REPLACE "The `xen-usb` bugs are in code that Qubes builds but doesn't use, and this audit reported them to the Xen security team.", applied as "Qubes builds but doesn't use the affected `xen-usb` code. This audit reported its bugs to the Xen security team, and nothing else on this page went to Xen.". Two sentences, as proposed, without "we". The second now says that only the `xen-usb` bugs went to Xen, which answers reader point 5.
4. Accepted: REPLACE "The backport of upstream commit `6c712a86f6` rejects `nsector == 0` and `nsector > 255`.".
5. Accepted: REPLACE "They also fix two use-after-frees in `host-libusb`: after a failed submit, and in `bh_nodev` on `qvm-usb detach`.".
6. Accepted: REPLACE "These are hardening fixes for QEMU 9.0.2 devices that Qubes `libxl` doesn't instantiate.".
7. Rejected: DELETE "No end-to-end exploit chain from a guest through its stubdomain to the host was demonstrated here, so these fixes stay outside the QSB bar.". The section's "still" builds on this sentence, and readers may arrive through the section's anchor.
8. Accepted: REPLACE "The USB items concern the `-full` package.".
9. Rejected: REPLACE "The packages and sources tested were". The cut leaves a fragment (S6).
10. Accepted with a change: REPLACE "The fixes taken from upstream are credited to upstream QEMU. The patches name these 20 upstream commits: `f91b0544fe`, `cfa70f3a82`, `59f...", applied as "The patches credit upstream QEMU for 20 commits: the 19 named above and `c257745248`.". Checked: the sections name 19 of the 20 commits in the patches, and `c257745248` is the remaining one. "named" instead of "listed".
11. Accepted: REPLACE "A R4.3 backport would need a live run that shows the stubdomain running out of grant pages or memory after repeated resolution changes.".
12. Accepted with a change: REPLACE "Every HVM qube's QEMU runs inside its own unprivileged stubdomain (`<qube>-dm`). A separate check rates control of Xen's or dom0's instru...", applied as "Every HVM qube's QEMU runs inside its own unprivileged stubdomain (`<qube>-dm`). Because of that isolation, a separate check found no path from these bugs to Xen's or dom0's instruction pointer (`PC_CONTROLLED = 0`). It did not test each bug against Xen, so this shows that no path was found, not that none exists.". The cut's "rules out" says more than isolation proves, as the reader noted (answer 5). The sentences now say that no path was found and that this is not proof that none exists.
13. Accepted: REPLACE "The mechanism matrix `M1`–`M12` is explained in".
14. Rejected: REPLACE "To re-run it from a clone of this repository:". Pages 28, 30 and 34 to 37 use "To re-run it from a clone of this repository:" before this kind of command.
15. Accepted: REPLACE "On 18 December 2026 the upstream table was brought up to date from this repository's submission records.".

## Reader

The reader restated the lead. Answer 5: (a) A live test of the patched stubdomain, display-mode changes included: none is recorded, and the status table says the patches were not booted as a stubdomain in dom0 (follow-up in SUMMARY.md). (b) The control-flow conclusion now says that isolation explains why no path was found, not that none exists. (c) Only the `xen-usb` bugs went to Xen; the verdict paragraph now says so.

## Other changes after this round

The changes under answer 5. Round 3 reviews the result and is the last round for this page.
