# Page 37, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted with a change: REPLACE "On Qubes R4.3, once Xen has used up its domain IDs, the next qube start fails and leaves a lock held, and no qube can then be stopped, pa...", applied as "When Xen runs out of domain IDs on Qubes R4.3, the next qube start fails and leaves a lock held. No qube can then be stopped, paused or unpaused until a hard power-off.". "No qube can then be stopped": the qubes don't stop themselves, the user can't stop them.
1. Rejected: REPLACE "The fix is the open pull request [qubes-vmm-xen#226][pr226].". "open" tells the reader that the fix hasn't shipped, which is why the workaround follows.
2. Accepted with a change: REPLACE "The page also covers missing bounds checks in a Xen interrupt hypercall, and 16 smaller hypervisor and boot-loader bugs.", applied as "A Xen interrupt hypercall also lacks bounds checks, and 16 smaller bugs affect the hypervisor and boot loaders.". One sentence, and "smaller" keeps the weight of the 16 bugs against the two main ones.
3. Rejected: REPLACE "The attacker is a compromised device-model stubdomain of a qube with PCI passthrough, such as `sys-net-dm` or `sys-usb-dm`, which crosses...". The cut says the attacker "can cross into Xen" on release builds, which the page did not show on Qubes; the reader raised the same point (answer 5). The paragraph now says what would be attacked and what was shown.
4. Rejected: REPLACE "They are still worth fixing: the lock leak turns a refused qube start into a machine that has to be powered off, and the interrupt bug co...". The brief asks each page to say why it is still worth fixing.
5. Accepted: REPLACE "Qubes R4.3's patch `1011` gives each new domain a fresh domain ID and never reuses one.".
6. Accepted: REPLACE "Running qubes such as `vault` and `work` can't shut down cleanly, and the machine needs a hard power-off.".
7. Accepted: REPLACE "This was reproduced live on a throwaway nested Xen `4.19` build. With the fix, those error paths leave through `domctl_lock_release()`, a...".
8. Accepted with a change: REPLACE "The version of patch 1011 in `qubes-vmm-xen` `main`, on Xen 4.22 `domid.c`, is correct (harness).", applied as "A harness found that the version of patch 1011 in `qubes-vmm-xen` `main`, on Xen 4.22 `domid.c`, is correct.". Says what the harness found without the parenthesis, and keeps "the version of patch 1011".
9. Accepted: REPLACE "On Qubes, this bug was shown only by source review and structure layout, because the virtual machines that run the Qubes tests have no IO...".
10. Rejected: REPLACE "So it goes to the Xen security process first, and it stays below the QSB bar until a live proof on bare metal with an IOMMU.". "the Xen security process" names where the report goes; "Xen security" is vaguer.
11. Accepted: REPLACE "A hostile review noted a remaining defect on the same hypercall: it has no duplicate check or entry cap, so a compromised stubdomain can ...".
12. Accepted: REPLACE "The `INVEPT` bug (`S1B-04`) is broken since `8eb2235599` (2015) and unfixed in `staging`.".
13. Accepted: DELETE "The `FEMMS` bug (`S1B-03`) matters on old AMD hosts.".
14. Accepted with a change: REPLACE "The remaining over-read of the input in `lz4_uncompress()` of `unlz4` was closed later by patch `0011` in [Advisory 45](45-MEDIUM-xen-r43...", applied as "Patch `0011` in [Advisory 45](45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md) later fixed the remaining over-read of the input in `lz4_uncompress()` of `unlz4`.". No possessive on a code name.
15. Accepted: REPLACE "Every Qubes R4.3 system has the lock leak until the fix ships. It shows only when the domain IDs run out.".
16. Accepted with a change: REPLACE "The audit read `74,295` lines of Qubes's `xen-4.19.6-7` line by line:", applied as "The audit read these parts of Qubes's `xen-4.19.6-7` line by line, `74,295` lines in all:". "line by line" is the method the old page claims, so it stays; the repetition goes.
17. Accepted: DELETE "None of the findings met the QSB bar, which needs a live demonstration.".
18. Accepted: REPLACE "A separate check asked whether these Xen bugs could give a guest or stubdomain control of Xen's instruction pointer (`RIP`). They can fre...".
19. Accepted with a change: REPLACE "The proof files its result as Class A1 / A2 / B / C: `0` dynamic indirect calls across 9 `xen-syms` builds, and `0` function pointers in ...", applied as "The proof files its result as Class A1 / A2 / B / C.". "Class" stays, as in the proof index.
20. Accepted: REPLACE "On 18 December 2026 the upstream table was brought up to date from this repository's submission records: neither the Xen security team no...".

## Reader

The reader restated the lead. Answer 5: (a) The page said that a compromised stubdomain "crosses into Xen" while also saying nothing was shown on Qubes. The grounds now say what the attacker would be and which boundary is at stake, that the only demonstration was a crash of upstream Xen `staging` in QEMU, and that on Qubes the bug is confirmed in the source only. The verdict paragraph is split in three. (b) `xl list` shows only running domains, so its highest ID can lag behind the counter after disposables exit. The page now says that the ID of a qube started now shows how many IDs were used. (c) Shutdown after exhaustion with the fix: the page says the lock leak hung before the fix and returned a clean error after it on the nested Xen; the records don't describe a shutdown of other qubes after that (follow-up).

## Other changes after this round

The rewritten grounds, the split verdict paragraph and the `xl list` sentence under answer 5. Round 2 reviews the result.
