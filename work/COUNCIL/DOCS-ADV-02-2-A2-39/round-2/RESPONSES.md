# Page 39, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "A qube with a USB device attached from sys-usb can make the kernel of sys-usb use freed memory, by cancelling a transfer as it completes.". "the kernel of sys-usb" names the victim; "its provider" makes the reader work it out.
1. Rejected: REPLACE "None of these was shown to be a security vulnerability under the Qubes threat model at the QSB bar.". The verdict paragraph is rewritten instead (answer 5): it keeps the plain statement the brief asks for and now says why each finding falls short, availability included.
2. Rejected: REPLACE "The attacker of the usbip bug is a compromised qube with a USB device attached from `sys-usb` by `qvm-usb`, and the boundary is the one b...". As in round 1: "can corrupt" claims more than was shown, and the grounds name the attacker and the boundary separately.
3. Accepted: DELETE "Sanitizer tests built from the real source showed the bug, not a live Qubes run.".
4. Rejected: DELETE "The netback bug lets any qube stall its net qube, which only denies service.". As in round 1: the paragraph gives the grounds for both tracked findings.
5. Rejected: REPLACE "They are still worth fixing: the usbip bug corrupts the kernel memory of `sys-usb` from a client qube, and the netback bug lets a qube cu...". The brief asks each page to say why it is still worth fixing.
6. Rejected: REPLACE "The usbip bug is at the boundary between a `qvm-usb` client and `sys-usb`, but `qvm-usb` is not the default and it wasn't reproduced live...". "crosses" claims more than was shown, and the cut leaves fragments.
7. Accepted: REPLACE "Sanitizer suites built from the real source that fail before the fixes and pass after, and a booted KASAN guest for `v4l2loopback`".
8. Accepted: REPLACE "This bug has the same direction, from a `qvm-usb` client to `sys-usb`.".
9. Accepted: REPLACE "The fix rejects such offsets. It also guards a NULL `dev_data` in Qubes's `xen-pciback-pm-suspend.patch`.".
10. Rejected: REPLACE "Patches `0003`–`0007` fix these:". The cut leaves a fragment (S6).
11. Rejected: REPLACE "The fix drops the unused `u2mfn.ko`, whose `/proc/u2mfn` has mode `0666`, from `stable-6.18`, as on `main`.". The cut says that `stable-6.18` already drops the module; it is this repository's patch that drops it.
12. Accepted: REPLACE "The `U1` fix alone is **not sufficient** while `u2mfn.ko` still ships.".
13. Rejected: REPLACE "# In a Linux qube (check that obsolete u2mfn / optional dummy_psu / v4l2loopback are not unexpectedly loaded):". The command block is kept byte for byte from the old page.
14. Accepted: REPLACE "The command lists only loaded modules; `modinfo u2mfn` shows whether the module is installed at all.".
15. Rejected: REPLACE "The sources tested were Qubes". The cut leaves a label instead of a sentence.
16. Rejected: REPLACE "The audit read all 33 Xen kernel driver files line by line, `26,707` lines, as well as `usbip` and Qubes's out-of-tree kernel modules.". As in round 1: "line by line" is the method the old page claims.
17. Accepted: REPLACE "`10/10` in the `S3` set and `11/11` in the `S3b` set, whose IDs are listed under [Review records](#review-records).".
18. Accepted: REPLACE "The automated `sashiko-bot` review of the usbip mails flags the missing `Signed-off-by:`, which is expected for these anonymous RFCs.".
19. Rejected: REPLACE "The proof files its result as Class A1 / Class C.". The cut leaves a label instead of a sentence.
20. Accepted: REPLACE "It found `0` dynamic indirect calls and `0` dynamic indirect jumps.".
21. Rejected: REPLACE "To re-run it from a clone of this repository:". Pages 28, 30 and 34 to 38 use the same sentence before this kind of command.
22. Rejected: REPLACE "On 12 December 2026 the page added the `[RFC PATCH 0/4]` usbip series and v4l2loopback#685 to its upstream status. On 18 December 2026 it...". The cut's sentence has no clear verb for its subject; the dated sentences read more easily.

## Reader

The reader restated the lead. Answer 5: (a) The verdict paragraph now says why each finding falls short: the usbip bug needs non-default `qvm-usb`, and the netback and `blkback` items only deny service, which Qubes' XSA tracker does not count as a security issue. (b) The sanitizer sets are `S3` (`10/10`) and `S3b` (`11/11`), with their IDs in the review records. (c) The patch counts: the Fix section now says what the 20 files are and how 10 kernel patches on 14 earlier ones make the 24 stacked patches (counted in the patch folder). The round-1 answer promised this sentence; it went in now. (d) Mitigation: the Workaround section now says to attach USB devices with `qvm-usb` only to trusted qubes, and that the netback bug has no workaround short of the fix.

## Other changes after this round

The rewritten verdict paragraph, the patch counts and the workaround under answer 5. Round 3 reviews the result and is the last round for this page.
