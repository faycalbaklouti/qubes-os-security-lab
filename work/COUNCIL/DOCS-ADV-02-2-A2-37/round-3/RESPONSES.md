# Page 37, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "The fix is the open pull request [qubes-vmm-xen#226][pr226].". As in rounds 1 and 2: "open" tells the reader that the fix hasn't shipped.
1. Rejected: REPLACE "None of these was shown to be a security vulnerability under the Qubes threat model.". The brief asks each page to say plainly that the findings are not security vulnerabilities under the Qubes threat model.
2. Rejected: REPLACE "The interrupt bug is in the class of earlier Xen advisories, so this audit reported it to the Xen security team.". The page doesn't speak as "we", and "resembles" is weaker than the bug class it shares.
3. Rejected: REPLACE "The attacker would be a compromised device-model stubdomain of a qube with PCI passthrough, such as `sys-net-dm` or `sys-usb-dm`, and the...". As in rounds 1 and 2: "crosses the boundary" was not shown on Qubes.
4. Rejected: REPLACE "On Qubes the bug is confirmed in the source only, and no security impact was demonstrated there.". "there" keeps the limit to Qubes: on upstream `staging` a crash was shown.
5. Rejected: DELETE "All of them are still worth fixing: the lock leak turns a refused qube start into a machine that has to be powered off, and the interrupt...". The brief asks each page to say why it is still worth fixing.
6. Rejected: DELETE "Running qubes can't shut down cleanly, forcing a hard power-off.". As in round 2: the sentence turns the hypercall names into what the user sees.
7. Accepted: REPLACE "The fix routes those errors through `domctl_lock_release()`, preventing the dom0 lockup.".
8. Rejected: REPLACE "On the next-release branch, `QubesOS/xen` `dev-qubes` commit". No possessive on a code name.
9. Accepted: REPLACE "for domains other than the hardware domain".
10. Rejected: REPLACE "The hypercall still lacks a duplicate check or entry cap.". The review names two missing checks, a duplicate check and an entry cap; the cut keeps only one.
11. Rejected: REPLACE "later fixed the remaining over-read of the input in `lz4_uncompress()` of `unlz4`.". As in rounds 1 and 2: no possessive on a code name.
12. Rejected: DELETE "On Qubes R4.3, the boot decompressors see only dom0's own kernel image.". The sentence is why the boot items are hardening, and the fold where the proof repeats it is closed by default.
13. Rejected: REPLACE "The sources tested were". The cut leaves a fragment (S6).
14. Accepted: REPLACE "The audit read these parts of Qubes's `xen-4.19.6-7` line by line, `74,295` lines in all:".
15. Accepted: REPLACE "On a throwaway nested Xen `4.19`, the toolstack hung before the fix, and after it the failed domain creation returned a clean error.".
16. Rejected: REPLACE "The proof files its result as Class A1 / A2 / B / C.". The cut leaves a label instead of a sentence.
17. Rejected: REPLACE "To re-run it from a clone of this repository:". "a repository clone" stacks two nouns, and pages 28, 30 and 34 to 36 use the same sentence before this kind of command.
18. Rejected: REPLACE "The hostile reviews are". The cut leaves a label instead of a sentence.
19. Accepted: REPLACE "was also covered by the completed".
20. Accepted: REPLACE "of 6 December 2026: PASS, with no change needed.".

## Reader

The reader restated the lead. Answer 5: (a) Stopping and pausing qubes after exhaustion with the fix, and ordinary PCI passthrough with the new checks: not in the records (follow-ups in SUMMARY.md). (b) The `cr2=0x18` NULL read is the `vioapic` crash of Advisory 45, which the same proof covers (`p1-xen-419`); the control-flow section now says so. (c) `xl list`: the page already says that it shows only running domains, and that the ID of a qube started now shows how many IDs were used.

## Other changes after this round

The control-flow sentence under answer 5. This is the third and last round for this page, and its result was clean.
