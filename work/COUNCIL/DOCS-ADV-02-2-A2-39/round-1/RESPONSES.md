# Page 39, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted with a change: REPLACE "A qube that uses a USB device from sys-usb can make the kernel of sys-usb use freed memory, by cancelling a USB transfer while it complet...", applied as "A qube with a USB device attached from sys-usb can make the kernel of sys-usb use freed memory, by cancelling a transfer as it completes. Sanitizer tests built from the real source show this, not a run on Qubes, and the bug is unfixed in Linux `6.18.65` and mainline `v7.4-rc5`.". Shorter, as proposed, without code names in the first sentence, and it now says that sanitizer tests show the bug, not a run on Qubes, which answers reader point 5.
1. Accepted: DELETE "Other fixes cover `xen-pciback`, several Xen drivers, and the `v4l2loopback`, `dummy-psu` and `u2mfn` modules.".
2. Rejected: REPLACE "None of these was shown to be a security vulnerability under the Qubes threat model at the QSB bar. Hostile reviews found that no new fin...". The brief asks each page to say plainly that the findings are not security vulnerabilities under the Qubes threat model; the second sentence gives the reviews' reason.
3. Rejected: REPLACE "The attacker of the usbip bug is a compromised qube with a USB device attached from `sys-usb` by `qvm-usb`, and the boundary is the one b...". "can attack" claims more than was shown, and the four grounds name the attacker and the boundary separately.
4. Accepted: REPLACE "The bug was shown with sanitizer tests built from the real source, not live on Qubes, and its finder, `djnn.sh`, made it public on 22 May...".
5. Rejected: DELETE "The netback bug lets any qube stall its net qube, which only denies service.". The paragraph gives the grounds for both tracked findings; this is the netback one.
6. Rejected: REPLACE "They are still worth fixing: the usbip bug corrupts the kernel memory of `sys-usb` from a client qube, and the netback bug lets a qube cu...". The brief asks each page to say why it is still worth fixing.
7. Accepted: REPLACE "The fix snapshots and marks `priv->unlinking` under `priv_lock`, and it credits the public report by `djnn.sh` of 22 May 2026.".
8. Rejected: REPLACE "This bug has the same direction, from a `qvm-usb` client to `sys-usb`.". The sentence names the direction this bug shares with the bulletins; "attacks" claims more than was shown.
9. Accepted: REPLACE "It fixes a `HARDENED_USERCOPY` kernel `BUG` at `mm/usercopy.c:102` that was shown live in a KASAN QEMU guest, and it includes credited ba...".
10. Accepted: REPLACE "A hostile review noted that the standalone `U1` fix of `u2mfn.c` is **not sufficient** while `u2mfn.ko` still ships.".
11. Accepted: REPLACE "The patches are the `20` files in".
12. Rejected: REPLACE "The audit read all 33 Xen kernel driver files line by line, `26,707` lines, as well as `usbip` and Qubes's out-of-tree kernel modules.". "line by line" is the method the old page claims, and the 26,707 lines are those of the 33 driver files only.
13. Accepted: REPLACE "A separate check asked whether these Linux frontend, `pciback` or `qvm-usb` kernel bugs could let an attacker take over an instruction po...".
14. Accepted: REPLACE "What the check found, the proof files and the command to re-run it".
15. Accepted with a change: REPLACE "The proof files its result as Class A1 / Class C: `0` dynamic indirect calls across 5 entire `.ko` modules (442 functions), and VT-d/AMD-...", applied as "The proof files its result as Class A1 / Class C.". "files its result as" as on the other pages; the counts follow below.
16. Rejected: REPLACE "To re-run it from a clone of this repository:". "a repository clone" stacks two nouns, and pages 28, 30 and 34 to 38 use the same sentence before this kind of command.
17. Rejected: REPLACE "On 12 December 2026 the page added the `[RFC PATCH 0/4]` usbip series and v4l2loopback#685 to its upstream status. On 18 December 2026 it...". The cut turns the sentences into a label; full dated sentences read more easily.
18. Accepted: REPLACE "Finding IDs and the hostile reviews (links)".
19. Accepted: DELETE "They found that no new finding crosses a default-install Qubes boundary at the QSB bar.".

## Reader

The reader restated the lead. Answer 5: (a) The usbip bug was shown with sanitizer tests built from the real source, not on a running system; the lead now says so. (b) The Severity row said "kernel memory safety inside one qube", which contradicts the cross-qube usbip bug. It now names the use-after-free in `sys-usb` separately. (c) The patch counts: the folder holds 10 kernel patches, 7 for `dummy-psu`, 1 for `u2mfn`, 1 that drops `u2mfn` from the kernel package and 1 for `v4l2loopback`, 20 in all (counted in the folder). The 10 kernel patches on top of the 14 earlier ones make the 24 stacked patches. The Fix section now says this. (d) `lsmod` lists only loaded modules; the page now points to `modinfo u2mfn` for whether the module is installed.

## Other changes after this round

The Severity row, the `modinfo` sentence and the patch counts under answer 5. Round 2 reviews the result.
