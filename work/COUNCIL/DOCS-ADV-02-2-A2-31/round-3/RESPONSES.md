# Page 31, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "Nine findings cover bugs in dom0 and Xen code that can crash or hang a daemon, or corrupt its memory.". "Findings" is deliberate: several entries hold more than one defect (round 1, reader answer 5).
1. Rejected: DELETE "To reduce exposure, keep `xen-scsiback` unloaded, as it is by default, and turn off audio for untrusted qubes that don't need it.". The lead must say what to do.
2. Rejected: REPLACE "Hostile verification confirmed all nine as real defects in the audited code but found no demonstrated security vulnerability under the Qu...". Keeps "real defects in the audited code": upstream `v4.3.20` fixed the clipboard defect itself.
3. Rejected: DELETE "They are still worth fixing, because they are memory-safety and lifecycle bugs in code that runs in dom0 or the hypervisor.". The brief asks each page to say why it is still worth fixing.
4. Accepted: REPLACE "Hostile verification, `objdump` of the live 6.18.64 kernel, and sanitizer harnesses that fail before the fixes and pass after them. The q...".
5. Rejected: REPLACE "Three items are in open pull requests or an RFC, the rest not sent, see [Upstream](#upstream)". A semicolon would join two sentences (S6).
6. Accepted: REPLACE "Xen's `libxenvchan` allocates its control structure without zeroing it.".
7. Accepted: REPLACE "On `EAGAIN`, the proxy's input counter drops to `-1`, which wraps the size of a later `memmove`.".
8. Rejected: DELETE "The hostile review refuted two parts.". That the review refuted two claims is a recorded fact.
9. Rejected: REPLACE "The review confirmed one effect: a stubdomain can reliably deadlock dom0's `xenwatch` by keeping the device active across the closing state.". Keeps that the review confirmed the deadlock.
10. Accepted: REPLACE "A fifth finding was only a UBSAN warning. This falls below the QSB bar because Qubes OS 4.3.2 never loads `xen-scsiback`.".
11. Accepted: REPLACE "`qrexec-daemon` reads one entry past its table of 256 pending calls, made worse because it leaks the slots of policy handlers killed by a...".
12. Accepted: REPLACE "These patches apply only to trees up to `v4.3.18`.".
13. Rejected: REPLACE "This audit has not re-tested `v4.3.20` against these cases.". "We" is not the tracker's voice (W10).
14. Accepted: REPLACE "Keep `xen-scsiback` blacklisted or unloaded, which is the default in Qubes.".
15. Rejected: REPLACE "The qrexec fix `11331a` was also verified live in `qrexec-daemon`". The cut would leave a sentence without a verb.
16. Accepted: REPLACE "A separate check tested for attacker control of the instruction pointer (`RIP`).".
17. Accepted: REPLACE "<summary>Results, proof files and commands to rerun both checks</summary>".
18. Accepted: REPLACE "The first proof, `lane-08-11331-dom0-xen-devs-qrexec`, classifies".
19. Accepted: REPLACE "The second proof, `lane-10-11330-gui-agent-pacat-pw`, reports".
20. Accepted: REPLACE "`#11330a` (`qubes-guid -p`) is a local-only flag (`Class B`, `0` guest reachability).".
21. Accepted: REPLACE "<summary>Finding IDs, the hostile reviews and the ledger (links)</summary>".
22. Accepted: REPLACE "The IDs of the other findings are in the [master ledger of the fourth pass]".

## Reader

The reader restated the lead. Answer 5 asks which findings still affect Qubes OS 4.3.2, whether `v4.3.20` resolves the clipboard cases, which results are live, and whether the deadlock was shown live. The page says the clipboard patch applies only up to `v4.3.18` and that `v4.3.20` was not re-tested; it names the one live check (the qrexec fix) and claims no live deadlock. These open questions are recorded as follow-ups in SUMMARY.md.

This was the last round (council cap 3); the page is the round-3 cut text with the rejected cuts above restored.
