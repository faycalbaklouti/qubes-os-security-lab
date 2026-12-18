# Page 38, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "Every HVM qube on Qubes OS 4.3.2 has a stubdomain that runs QEMU 9.0.2, which lacks upstream fixes from 9.1 to 11.1 for devices these qub...". As in rounds 1 and 2: the noun stack reads worse, and "for devices these qubes use" limits the claim.
1. Rejected: DELETE "Qubes `main` (R4.4) moves the stubdomain to QEMU 11.1.3.". As in rounds 1 and 2: it tells the reader in the lead that the next release has the upstream fixes.
2. Accepted: REPLACE "This audit reported its bugs to the Xen security team, and nothing else on this page went to Xen.".
3. Rejected: REPLACE "They are still worth fixing, because a compromised stubdomain is the first step toward bugs like [Advisory 00a][a00a], which crossed from...". The brief asks each page to say why it is still worth fixing.
4. Rejected: REPLACE "A full QEMU build, `qtest` runs of the real binary, 43 upstream device suites and sanitizer tests. Not booted as a stubdomain in dom0.". As in round 2: the 43 upstream device suites are the main regression evidence.
5. Rejected: REPLACE "What goes wrong in devices that Qubes HVMs use". As in round 2: every page of this folder opens with "What goes wrong".
6. Rejected: REPLACE "The R4.3 HVM GUI agent leaks grant pages". As in round 2: headings in this folder say what goes wrong.
7. Rejected: REPLACE "These fixes harden QEMU 9.0.2 devices that Qubes `libxl` doesn't instantiate.". The next sentence starts with "They", which needs the fixes as its subject.
8. Accepted: REPLACE "No end-to-end exploit chain from a guest through its stubdomain to the host was demonstrated here, so these fixes stay outside the QSB bar.".
9. Rejected: REPLACE "The packages and sources tested were". The cut leaves a label instead of a sentence.
10. Rejected: REPLACE "The patches credit upstream QEMU for 20 commits: the 19 named above and `c257745248`.". "the 19 named above" tells the reader where the other commits are.
11. Rejected: REPLACE "The [record of unsent patches of 12 December 2026][nsa] has the full reasons.". As on page 36: "See the …" reads as an order; the sentence says what the record holds.
12. Accepted: REPLACE "Every HVM qube's QEMU runs inside its own unprivileged stubdomain (`<qube>-dm`). Because of that isolation, a separate check found no pat...".
13. Accepted: REPLACE "It did not test each bug against Xen, so this shows that no path was found, not that none exists.".
14. Rejected: REPLACE "To re-run it from a clone of this repository:". Pages 28, 30 and 34 to 37 use the same sentence before this kind of command.

## Reader

The reader restated the lead. Answer 5: (a) Before-and-after results per fix, the GUI leak and PCI changes included: the page lists the build, qtest and sanitizer results; no per-fix live results are recorded (follow-up in SUMMARY.md). (b) The callback claim: the sentence said that with the patches the bugs "can't corrupt callbacks", which is more than the tests show. It now says that none of the tested cases corrupted a callback. (c) "Unprivileged" is the old page's word for the stubdomain, an unprivileged Xen domain, while the section on why the stubdomain matters lists the target privileges it holds over its own qube; both are the old page's facts, kept as they were.

## Other changes after this round

The callback sentence under answer 5. This is the third and last round for this page, and its result was clean.
