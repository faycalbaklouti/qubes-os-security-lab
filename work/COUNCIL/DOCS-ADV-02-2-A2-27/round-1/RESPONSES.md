# Page 27, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "The GUI daemon that dom0 starts for each qube writes past the end of a heap buffer when a dom0 user passes it a long list of numeric wind...". Sentence 1 must state the bug, the heap overflow, without a code name (D2.1); the cut dropped the overflow and opened with `qubes-guid`.
1. Accepted: REPLACE "Only dom0 users and scripts pass this option, and Qubes itself uses it only for KDE, with string values, so a default system needs no cha...".
2. Rejected: REPLACE "In a default dom0, the members of group `qubes`, who may run the setuid binary, already have passwordless root, so this is dom0 attacking...". "So this is dom0 attacking itself" is the ground in the project's own terms (D4.2).
3. Accepted: REPLACE "No qube can reach the option, and no privilege escalation was demonstrated, also not in disaggregated GUI domains (`sys-gui*`) or hardene...".
4. Rejected: REPLACE "It is still worth fixing: the overflow happens in a setuid-root binary before it drops privileges, and the abort keeps a qube's windows f...". The brief asks each page to say why it is still worth fixing.
5. Rejected: REPLACE "Tag of this audit". Every page of this folder labels the row "Tag of this audit".
6. Accepted: REPLACE "It stays root (`EUID == 0`) through almost all of its startup. In that time it parses the `-p` options and `-C` config files given by the...".
7. Accepted: REPLACE "It then writes caller-controlled 64-bit integers straight past the end of the heap buffer while running as `root`.".
8. Accepted: REPLACE "A list of 3 values writes past the allocation too, but small overruns don't always make glibc abort, and this run saw no abort.".
9. Accepted: REPLACE "The pull request head of 12 December refused the empty item with a clear message. The revision of 16 December changes only the allocation...".
10. Accepted: REPLACE "Before that privilege drop, while **`EUID == 0`**, it does all of the following on caller-controlled or guest-adjacent inputs:".
11. Accepted with a change: REPLACE "The hostile verifier noted that an earlier lab branch commit, `8812a28`, fixed `malloc(nelements * 4)` locally, but upstream `origin/main...", applied as "An earlier lab branch commit, `8812a28`, fixed the allocation locally. Upstream `origin/main` and live Qubes OS 4.3.2 `v4.3.18` remained unpatched, and the daemon still ran as root through most of startup.". "Lab branch commit" instead of "local commit", which doesn't say whose commit it was.
12. Accepted: DELETE "Run these in the system you are checking, not in a source checkout:".
13. Accepted: DELETE "Qubes packaging declares this file setuid (`%attr(4750,root,qubes)`).".
14. Accepted: DELETE "The live lab reported dom0 `qubes-gui-daemon-4.3.18-1.fc41` earlier.".
15. Accepted: REPLACE "If all members of the group are fully trusted administrators, this test doesn't show a privilege boundary crossing.".
16. Accepted: REPLACE "On a hardened dom0 or `sys-gui*`, where non-root members of group `qubes` should not reach `root`, audit the membership of `qubes` carefu...".
17. Accepted: REPLACE "Both bare-metal runs above used builds made from the repository's spec file and installed over the stock 4.3.20 packages, and both put th...".
18. Accepted: DELETE "This repository has two older patches.".
19. Accepted: DELETE "The 11330a patches build.".
20. Accepted: REPLACE "The first evidence was an ASan and UBSan harness compiled directly against the upstream `origin/main` `gui-daemon/xside.c:4545-4622` (`pa...".
21. Accepted: REPLACE "A second, source-bound test reproduced the overflow in the real upstream parser before patch 26, and found no overflow after it".
22. Accepted: REPLACE "The script extracts the function from the upstream source and applies the **actual patch**, and it refuses to pass if the patch doesn't f...".
23. Accepted: REPLACE "A separate check asked whether this and related GUI-agent, audio and notification bugs give an attacker in another qube control of an ins...".
24. Accepted: REPLACE "For `qubes-guid -p` it found no path from a qube at all, because the option is a local command-line flag (Class B).".
25. Accepted: REPLACE "The proof index files the result as Class A1 / B / C: `0` cross-boundary `PC` control before the fixes, and `PC_CONTROLLED = 0` in all ca...".
26. Rejected: REPLACE "On 18 December 2026 the test record was corrected. The page said that no full daemon or RPM rebuild and no live run of the setuid binary ...". "We" is not the tracker's voice (W10).

## Reader

The reader restated the lead. Answer 5 asked which patch matches the pull request: the 16 December revision is the one-line allocation fix, like patch 26, and the page now says so. It also asked whether "only dom0 users" needs a qualifier for `sys-gui*`: it does, and the verdict now says a member of group `qubes` in dom0 or in a GUI qube such as `sys-gui*` can supply the option (the `sys-gui*` case stays marked as untested). The future package version is unknown and the page makes no claim.

Answer 6: the quoted sentences hold the live sudoers check, the revision's commit and tree, the earlier build failure, the control-flow scope and result, the dated corrections and the model line. They stay.

## Other changes after this round

The two clarifications under answer 5. Round 2 reviews the result.
