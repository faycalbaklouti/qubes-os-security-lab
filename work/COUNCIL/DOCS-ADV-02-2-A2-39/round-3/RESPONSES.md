# Page 39, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: REPLACE "A qube with a USB device attached from sys-usb can make the kernel of sys-usb use freed memory, by cancelling a transfer as it completes.".
1. Accepted: REPLACE "Sanitizer tests built from the real source show this, not a run on Qubes, and the bug is unfixed in Linux `6.18.65` and mainline `v7.4-rc5`.".
2. Rejected: REPLACE "Hostile reviews found that no new finding crosses a boundary of a default installation at the QSB bar.". The cut stacks nouns ("default-installation boundary violation").
3. Rejected: REPLACE "The attacker of the usbip bug is a compromised qube with a USB device attached from `sys-usb` by `qvm-usb`, and the boundary is the one b...". As in rounds 1 and 2: "can corrupt" claims more than was shown.
4. Accepted: DELETE "It needs `qvm-usb`, which is not the default.".
5. Accepted: REPLACE "Its finder, `djnn.sh`, published it on 22 May 2026.".
6. Rejected: DELETE "The netback bug lets any qube stall its net qube, which only denies service.". As in rounds 1 and 2: the paragraph gives the grounds for both tracked findings.
7. Rejected: REPLACE "They are still worth fixing: the usbip bug corrupts the kernel memory of `sys-usb` from a client qube, and the netback bug lets a qube cu...". The brief asks each page to say why it is still worth fixing.
8. Rejected: REPLACE "The usbip bug is at the boundary between a `qvm-usb` client and `sys-usb`, but `qvm-usb` is not the default and it wasn't reproduced live...". "crosses" claims more than was shown on Qubes.
9. Accepted: DELETE "Here the client is a `qvm-usb` qube and the provider is `sys-usb`.".
10. Rejected: REPLACE "Patches `0003`–`0007` fix these:". The cut leaves a fragment (S6).
11. Accepted: REPLACE "That is log noise and taint only, unless `panic_on_warn=1`.".
12. Accepted: REPLACE "The fix drops the unused `u2mfn.ko`, whose `/proc/u2mfn` has mode `0666`, from `stable-6.18`, as on `main`.".
13. Accepted: REPLACE "The usbip bug needs a USB device attached to the attacking qube, so attach USB devices with `qvm-usb` only to qubes you trust.".
14. Accepted: REPLACE "The netback bug has no workaround short of the fix.".
15. Accepted: REPLACE "The 10 kernel patches were stacked on 14 earlier verified patches from this repository, 24 in all.".
16. Rejected: REPLACE "The audit read all 33 Xen kernel driver files line by line, `26,707` lines, as well as `usbip` and Qubes's out-of-tree kernel modules.". The old page claims a line-by-line reading only for the 33 driver files; the cut extends it to `usbip` and the modules.
17. Rejected: REPLACE "The proof files its result as Class A1 / Class C.". The cut leaves a label instead of a sentence.
18. Rejected: REPLACE "To re-run it from a clone of this repository:". Pages 28, 30 and 34 to 38 use the same sentence before this kind of command.
19. Rejected: REPLACE "On 12 December 2026 the page added the `[RFC PATCH 0/4]` usbip series and v4l2loopback#685 to its upstream status. On 18 December 2026 it...". The cut leaves a label instead of a sentence.

## Reader

The reader restated the lead. Answer 5: (a) The verdict and the grounds paragraph seemed to contradict each other. The grounds paragraph now says why the audit still tracks the two bugs as security findings for the upstream projects: each crosses from one qube into another, the usbip bug into the kernel of `sys-usb` in a non-default setup and the netback bug into the net qube, which it can only stall. (b) "Cut the network of every other qube" was more than the records show; the worth-fixing sentence now says that a qube can stall the net qube that other qubes share. (c) The `xen-pciback` effects come from the sanitizer suites, as the Shown by row says, not from a running system. (d) The status table carries the page's date, 18 December 2026; the upstream table gives the state of the submissions on 17 December 2026, as on every page of this folder.

## Other changes after this round

The two clarifications under answer 5. This is the third and last round for this page, and its result was clean.
