# Page 25, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: DELETE "The other findings on this page are smaller bugs in the U2F proxy, split-gpg2, backup restore, qrexec, Whonix templates and dom0 configur...".
1. Accepted: REPLACE "They are still worth fixing. Each is a real bug in code that ships, and several silently ignore a choice the user made.".
2. Accepted: DELETE "They come from the third review pass of this audit, which searched Qubes OS in 12 parallel reviews.".
3. Accepted: REPLACE "The graphical `qvm-template-gui` has a second gap. It runs a second `qvm-template --yes install` without `--repoid`.".
4. Accepted: REPLACE "An independent review gave the verdict `DOWNGRADED` to LOW, as defence-in-depth hardening.".
5. Accepted: REPLACE "What the bug really changes is your channel choice: it overrides `enabled = 0` or `--disablerepo` with authentic, upstream-signed testing...".
6. Accepted: REPLACE "This was verified with a mocked unit reproduction, not with a live install trace.".
7. Accepted: REPLACE "The patch makes dom0 work out the set of enabled repositories itself, honouring".
8. Accepted: REPLACE "It rejects disabled or unknown repository names, and it doesn't fall back to `args.keyring` for an unknown repository.".
9. Accepted: REPLACE "<summary>Code locations and the functions involved</summary>".
10. Accepted: DELETE "Three are in the U2F proxy, and one group is in split-gpg2.".
11. Accepted with a change: REPLACE "This item is new in the third pass and rated MEDIUM in its narrow context.", applied as "It is rated MEDIUM in its narrow context.". A full sentence instead of the fragment "Rated MEDIUM in this narrow context."
12. Accepted: REPLACE "`ctap.ClientPin` is denied by default in Qubes 4.3, so this needs a policy that an administrator wrote by hand.".
13. Accepted: DELETE "This item is also new in the third pass.".
14. Accepted: REPLACE "This is a gap in defence-in-depth schema stripping, and a functional bug.".
15. Accepted: REPLACE "A compromised qube that stores a backup, without the passphrase, can make dom0 delete a chunk that the restore has already verified.".
16. Accepted: REPLACE "A harness test confirmed that the verified file is deleted. The race window is narrow and was not exploited live, and the records don't e...".
17. Accepted: REPLACE "The earlier attribution is RETRACTED, and the finding remains a gap shown only in a harness.".
18. Accepted: DELETE "The third pass recorded two more observations:".
19. Accepted: REPLACE "There is no cross-qube impact in Qubes OS, because `sys-whonix` drops all IPv6 traffic on `vif*` and disables IPv6 forwarding.".
20. Accepted: DELETE "Five more searches of the third pass found `0` vulnerabilities at the QSB bar after source audits and fuzzing or harness runs. They recor...".
21. Accepted: REPLACE "According to the message layouts, one qube can't make another lose qrexec this way, but that part was not tested.".
22. Accepted: DELETE "No submission is recorded for it.".
23. Accepted: REPLACE "When all 256 slots are full, that is a 1-element read out of bounds at index `256`, confirmed under UBSan.".
24. Accepted: REPLACE "It is an informational hardening no-op, with no security impact demonstrated.".
25. Accepted: REPLACE "The command-line tool `qvm-convert-img` splits `SRC` on the first `:` anywhere in it.".
26. Accepted: REPLACE "When the GUI connection of a stubdomain reconnects, `double_buffer_init()` allocates a new 8192-byte buffer without resetting its offset ...".
27. Accepted: REPLACE "The pull request describes the effect: in dom0, Ctrl+Alt+L opens the logout dialog instead of locking the screen.".
28. Accepted: REPLACE "The check consists of standalone test harnesses and static analysis of the code and binaries.".
29. Accepted: DELETE "The fold lists the components it covered.".
30. Accepted: REPLACE "<summary>What the check covered, the proof files and the command to re-run it</summary>".
31. Accepted: DELETE "It counts `0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts and `0` dynamic-code sinks across 249 Pyt...".
32. Accepted: REPLACE "On 12 December 2026 the page got a per-patch upstream status, now in [Upstream](#upstream).".

## Reader

The reader restated the lead (answers 1 to 4).

Answer 5 asks whether stable and testing repositories share a signing key, which would limit what the fix can enforce. The records don't settle it, and the page makes no claim either way, so the question is recorded as a follow-up in SUMMARY.md rather than answered on the page. It also asks for a live install test; the page already says the finding was verified only with a mocked unit test, not a live install.

Answer 6 (sentences skimmed): every quoted sentence states a rating, a verdict or the reason a finding is worth fixing, which the brief requires, so they stay.

Answer 7: a Testing and verification fold is a PR convention (D2.6) and doesn't apply to this tracker page.

## Other changes after this round

Facts removed by accepted cuts were moved into the Review records fold, not dropped: the third review pass and its 12 parallel reviews (cut 2), that the PIN-command and denied-PIN items were new in that pass (cuts 11 and 13), and that the five searches h01, h04, h06, h09 and h11 found 0 vulnerabilities at the QSB bar (cut 20). The fold's sentence on the qvm-template review now carries the verdict word `DOWNGRADED` (cut 4). These additions go through round 2.
