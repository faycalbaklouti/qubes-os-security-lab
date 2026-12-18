# Page 27, round 3 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "The GUI daemon that dom0 starts for each qube writes past the end of a heap buffer when a dom0 user passes it a long list of numeric wind...". Sentence 1 names no code (D2.1).
1. Rejected: REPLACE "In a default dom0, the members of group `qubes`, who may run the setuid binary, already have passwordless root, so this is dom0 attacking...". "So this is dom0 attacking itself" is the ground in the project's own terms (D4.2).
2. Rejected: REPLACE "It is still worth fixing: the overflow happens in a setuid-root binary before it drops privileges, and the abort keeps a qube's windows f...". The brief asks each page to say why it is still worth fixing.
3. Accepted: REPLACE "When it parses `-p PROP=c:v1,v2,...` on 64-bit Linux, `parse_cmdline_prop()` allocates `4 * nelements` bytes instead of `sizeof(long) * n...".
4. Accepted: REPLACE "exit 134 too with the revision of 16 December".
5. Accepted: REPLACE "What qubes-guid does as root before it drops privileges".
6. Accepted: REPLACE "An earlier lab branch commit, `8812a28`, fixed the allocation locally.".
7. Rejected: REPLACE "# Run in the environment being evaluated, not just in a source checkout:". The line is a comment inside the self-check command block, which stays byte for byte.
8. Accepted: DELETE "Three fixes exist, and only the first is upstream:".
9. Accepted: DELETE "Like patch 26, it fixes only the allocation.".
10. Accepted: REPLACE "Patch 26 changes neither token validation nor the privilege-drop sequence.".
11. Accepted: REPLACE "The ASan and UBSan harness used upstream `parse_cmdline_prop()`".
12. Accepted: REPLACE "A separate test checked whether these GUI-agent, audio and notification bugs gave cross-qube instruction pointer (`PC`) control on Qubes ...".
13. Accepted: REPLACE "`#11330a` (`qubes-guid -p`) is a local command-line flag only (`Class B`, `0` guest reachability).".
14. Accepted: REPLACE "To re-run it from a clone of this repository:".
15. Accepted: REPLACE "On 18 December 2026 the test record was corrected. The page said that no full daemon or RPM rebuild and no live run of the setuid binary ...".
16. Accepted: REPLACE "The fourth-pass review, the reproducer and the traces (links)".

## Reader

The reader restated the lead. Answer 5: the status row said "only dom0 users reach it" while the verdict includes members of `qubes` in a GUI qube; the row now says "only local users in dom0 or a GUI qube reach it", which restores consistency rather than adding a claim. Which patch to install: the fixes table names the pull request as the upstream fix, and the rerun instructions say explicitly that they check patch 26.

This was the last round (council cap 3); the page is the round-3 cut text with the rejected cuts above restored.
