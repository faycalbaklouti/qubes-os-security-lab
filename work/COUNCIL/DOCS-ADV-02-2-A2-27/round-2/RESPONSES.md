# Page 27, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Rejected: REPLACE "The GUI daemon that dom0 starts for each qube writes past the end of a heap buffer when a dom0 user passes it a long list of numeric wind...". Sentence 1 names no code (D2.1).
1. Rejected: REPLACE "In a default dom0, the members of group `qubes`, who may run the setuid binary, already have passwordless root, so this is dom0 attacking...". "So this is dom0 attacking itself" is the ground in the project's own terms (D4.2).
2. Rejected: REPLACE "It is still worth fixing: the overflow happens in a setuid-root binary before it drops privileges, and the abort keeps a qube's windows f...". The brief asks each page to say why it is still worth fixing.
3. Accepted: REPLACE "On a bare-metal Qubes OS 4.3.2 dom0, installed RPM builds of the daemon behaved like this".
4. Accepted: REPLACE "On x86-64 Linux (`LP64`), `sizeof(long)` is **8 bytes**, as Xlib's `XChangeProperty(..., format=32, ...)` ABI requires, while `malloc(nel...".
5. Accepted: REPLACE "Empty comma-separated tokens hit an assertion instead of being rejected cleanly, a separate validation issue.".
6. Accepted: REPLACE "Linux's limit on the size of a single argument keeps the counter far from a signed `int` overflow in normal command-line use.".
7. Accepted: REPLACE "The PRE and POST lines come from *separate runs*.".
8. Accepted: REPLACE "Check the installed permissions and the members of group `qubes` on **your** system.".
9. Accepted: REPLACE "Removing the setuid bit breaks normal `qvm-start-daemon` startup, unless the daemon is launched with the lock and log permissions it needs.".
10. Accepted: REPLACE "The revision is the one-line allocation fix, like patch 26 below, and leaves the empty item alone.".
11. Accepted: REPLACE "which replaces `malloc(nelements * 4)` with `malloc(nelements * sizeof(*value_c))` and **only** fixes the demonstrated LP64 buffer overflow.".
12. Accepted: REPLACE "As a follow-up for defence in depth, upstream `/usr/bin/qubes-guid` should take only its minimal privileged descriptors up front.".
13. Accepted: REPLACE "After the fix it passed with `RC=0` and zero sanitizer errors".
14. Accepted: DELETE ", and the pull request is not merged yet".
15. Accepted: REPLACE "To check the original one-line fix in patch 26, run the [source-bound sanitizer test]".
16. Accepted: REPLACE "A separate check tested for cross-qube instruction pointer (`PC`) control in these GUI-agent, audio and notification bugs on Qubes OS 4.3.2.".
17. Accepted: REPLACE "What the check found for each bug, the proof files and the command to re-run it".
18. Accepted: DELETE "Treat this as a memory-safety fix, not a proven local-root exploit.".
19. Accepted: DELETE "A root exploit has still not been demonstrated.".

## Reader

The reader restated the lead. Answer 5: the lead said "Only dom0 users", while the verdict includes members of `qubes` in a GUI qube; the lead now says "local users and scripts in dom0, or in a GUI qube". The proof of 16 December covers the pull request's tree (`4e9650aa`), as the page says. To make the three fixes easier to tell apart, the Fix section now opens with a three-row table: the pull request, `11330a` and patch 26, with what each changes and where it is.

Answer 6 is not repeated here; the quoted sentences hold facts the page keeps.

## Other changes after this round

The lead wording and the fixes table under answer 5. Round 3 reviews the result.
