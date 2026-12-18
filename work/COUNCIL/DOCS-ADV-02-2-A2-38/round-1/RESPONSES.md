# Page 38, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted with a change: REPLACE "The stubdomain of every HVM qube on Qubes OS 4.3.2 runs QEMU 9.0.2, which lacks fixes that upstream QEMU made in 9.1 to 11.1 for devices ...", applied as "Every HVM qube on Qubes OS 4.3.2 has a stubdomain that runs QEMU 9.0.2, which lacks upstream fixes from 9.1 to 11.1 for devices these qubes use.". "Every HVM qube … has a stubdomain" instead of the four-word noun stack "Every Qubes OS 4.3.2 HVM stubdomain".
1. Rejected: DELETE "Qubes `main` (R4.4) moves the stubdomain to QEMU 11.1.3.". It tells the reader in the lead that the next release has the upstream fixes.
2. Rejected: REPLACE "The `xen-usb` bugs are in code that Qubes builds but doesn't use, and this audit reported them to the Xen security team.". The report to the Xen security team says why a page about unused code mentions a security report.
3. Rejected: REPLACE "A full QEMU build, `qtest` runs of the real binary, 43 upstream device suites and sanitizer tests. Not booted as a stubdomain in dom0.". The 43 upstream device suites are the main regression evidence, so the row keeps them.
4. Rejected: REPLACE "What goes wrong in devices that Qubes HVMs use". Every page of this folder opens with "What goes wrong", so readers know where they are.
5. Accepted: REPLACE "These devices, `nec-usb-xhci` and `usb-host` through `host-libusb`, serve `qvm-usb`.".
6. Accepted with a change: REPLACE "Qubes starts the `-full` stubdomain only for a qube with the `audio-model` or `stubdom-qrexec` feature, as the [hostile review][review] r...", applied as "Qubes starts the `-full` stubdomain only for qubes with the `audio-model` or `stubdom-qrexec` feature ([review][review]).". "the … feature" stays, so the reader knows these are qube features.
7. Rejected: REPLACE "The R4.3 HVM GUI agent leaks grant pages". Headings in this folder say what goes wrong, not only which component.
8. Accepted: REPLACE "Qubes `libxl` doesn't instantiate these QEMU 9.0.2 devices, so the fixes are hardening only.".
9. Accepted: REPLACE "So a compromised stubdomain can reach bugs from a stubdomain into Xen or dom0 directly:".
10. Rejected: REPLACE "The packages and sources tested were". The cut leaves a fragment (S6).
11. Rejected: REPLACE "The fixes taken from upstream are credited to upstream QEMU:". The sentence says that the backports credit upstream QEMU, which the old page stressed.
12. Accepted: REPLACE "The others are Qubes-specific fixes for".
13. Accepted with a change: REPLACE "The reasons for each patch are in the [record of unsent patches of 12 December 2026][nsa].", applied as "The [record of unsent patches of 12 December 2026][nsa] has the full reasons.". "See the …" reads as an order; the sentence says what the record holds, as on page 36.
14. Accepted: DELETE "A separate check asked whether these QEMU bugs could give a guest control of Xen's or dom0's instruction pointer, or of callbacks in its ...".
15. Accepted: REPLACE "What the check found, the proof files and the command to re-run it".
16. Accepted: DELETE "The proof files its result in two tiers.".
17. Rejected: REPLACE "To re-run it from a clone of this repository:". Pages 28, 30 and 34 to 37 use "To re-run it from a clone of this repository:" before this kind of command.
18. Rejected: REPLACE "On 18 December 2026 the upstream table was brought up to date from this repository's submission records.". The cut turns the sentence into a label; the full sentence reads more easily.
19. Accepted: REPLACE "The hostile review and the coverage ledger (links)".

## Reader

The reader restated the lead. Answer 5: (a) Booting the patched stubdomain and normal use: the page says the patches were not booted as a stubdomain initramfs in dom0; no such run is recorded (follow-up in SUMMARY.md). (b) Grant-page counts for the GUI leak: none are recorded; the upstream table says such a live run would be needed before a backport. (c) The categorical claim: the control-flow section said that none of the bugs "can" control Xen's or dom0's instruction pointer. The proof rates that as absent because of the stubdomain isolation, and the section now says so. (d) The commit lists differed: the old list named 13 commits, while the patches carry all 20 commits named in the sections (checked by searching the patch files). The Fix section now lists all 20.

## Other changes after this round

The control-flow sentences and the commit list under answer 5. Round 2 reviews the result.
