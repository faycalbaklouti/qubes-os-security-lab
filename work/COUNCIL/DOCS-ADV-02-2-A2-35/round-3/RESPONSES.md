# Page 35, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: DELETE "To recover, restart the agent in the qube with `systemctl --user restart qubes-notification-agent.service`.". The lead must say what to do, and for the crash that is the restart command.
1. Rejected: REPLACE "They are availability, robustness, memory-leak or non-default configuration bugs, and three hostile reviews placed them below the QSB bar.". The verdict says who judged the findings; the brief asks each page to say plainly why they are not vulnerabilities.
2. Rejected: DELETE "They are still worth fixing: all three components are installed by default in Qubes OS 4.3.2, and a single rejected notification is enoug...". The brief asks each page to say why it is still worth fixing.
3. Rejected: REPLACE "The agent hit a literal `todo!()` panic whenever dom0 rejected a notification, for example a vendor category containing `-` or digits, su...". As in rounds 1 and 2: the section is where readers look for the exact trigger, so "literal" and the example stay.
4. Accepted: REPLACE "Standard `[a-z.]` categories like `'im.received'` already pass dom0's check.".
5. Accepted: REPLACE "The fix allows `-` and digits, and returns a clean D-Bus error instead of panicking.".
6. Accepted: REPLACE "The final round-2 series was verified in Fedora 41 and 44 containers.".
7. Accepted with a change: REPLACE "The proxy stops reading from a qube with `8` notifications pending until dom0's notification daemon answers one.", applied as "With the fix, the proxy stops reading from a qube that has `8` notifications pending until dom0's notification daemon answers one.". The sentence describes the fix, so it now starts with "With the fix". Without it, the reader could take the limit for the current behaviour, which has no limit.
8. Accepted: REPLACE "and updates the ID map on replaced and new notifications alike, so recycled host IDs don't cause a panic.".
9. Rejected: DELETE "So turning audio off in dom0 doesn't trigger the fallback.". As in round 2: the sentence says what the trace result means, for readers who arrive through the section's heading.
10. Accepted with a change: REPLACE "A lab-assisted live check with `ctypes` and QubesDB saw `get_domid_from_qdb` in the final `libpipewire-module-qubes.so` return `-22` inst...", applied as "In a lab-assisted live check with `ctypes` and QubesDB, `get_domid_from_qdb` in the final `libpipewire-module-qubes.so` returned `-22` instead of `0`.". The module's file name stays, so the reader knows which library was checked.
11. Accepted: REPLACE "In the tests, the misread expiry made a genuine GnuPG 2.4 signature valid for one day fail as `SignatureExpired` one hour after it was ma...".
12. Accepted with a change: REPLACE "With the fix, that signature is accepted until one day after its creation", applied as "The fix accepts the one-day signature until it expires, rejects it after that, and treats `0` as never expiring". Shorter, as proposed, and it now gives the whole result from the Rust build summary, which the reader asked about (answer 5): accepted until expiry, rejected after, and `0` means never.
13. Accepted: REPLACE "Notification proxy: the semaphore caps in-flight dom0 notifications at `8`, with split client `out` / `map` locks.".
14. Accepted with a change: REPLACE "rpm-oxide: the fix corrects the FFI ownership in `RpmKeyring::validate_sig()`, so `RawSignature` and `DigestCtx` are freed.", applied as "rpm-oxide: with the fix, `RpmKeyring::validate_sig()` frees `RawSignature` and `DigestCtx`.". "with the fix" instead of "now": the fix is in this repository's patch, not in a release.
15. Accepted: REPLACE "If a vendor category crashes the agent, run `systemctl --user restart qubes-notification-agent.service` inside the qube to restore notifi...".
16. Rejected: REPLACE "A separate check tested these GUI-agent, audio and notification bugs for cross-qube control of an instruction pointer (`PC`) on Qubes OS ...". The cut stacks four nouns before "control".
17. Rejected: REPLACE "To re-run it from a clone of this repository:". "a repository clone" stacks two nouns, and pages 28, 30 and 34 use the same sentence before this kind of command.
18. Rejected: DELETE "Three items were excluded: an unproven D-Bus ordering claim in the notification proxy, a refuted claim that `rpm-sequoia` on Fedora 41 pa...". Refuted and unproven claims stay visible outside the folds, as the tracker's rules ask for retractions.
19. Rejected: DELETE "## Corrections to this page". The section stays, with the visible exclusions (cut 18).

## Reader

The reader restated the lead. Answer 5: (a) No live run of the final notification series is recorded; the page says the live result used the round-1 binary (follow-up in SUMMARY.md). (b) PipeWire: the page gives the trace where turning audio off yields `-2`, the live check where an invalid property yields `-22`, and the PipeWire build summary, whose tests honour the domain property and are clean under ASan after unload. (c) The expiry fix: the rpm-oxide section now gives the whole result from the Rust build summary. (d) The open pull request is titled "Return an error instead of exiting on UnknownError", which is the agent-crash fix; its diff wasn't checked here. The upstream table says that the proxy and smaller notification fixes have no submission recorded. The findings share a page because the same frontier pass found them.

## Other changes after this round

A leading space left by a round-2 cut is gone. This is the third and last round for this page, and its result was clean.
