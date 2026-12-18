# Page 41, round 1 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted with a change: REPLACE "In dom0 setups that use the optional YubiKey login package, an empty, malformed or CRLF-edited secret file lets the login go through with...", applied as "With the optional YubiKey login enabled in dom0, an empty, malformed or CRLF-edited secret file lets anyone at the keyboard log in without the YubiKey.". "anyone at the keyboard", as the old page put it, and "the YubiKey" instead of "the key".
1. Accepted: REPLACE "A YubiKey login password, if one is set, is still required. Without one, any password is accepted.".
2. Rejected: DELETE "It was tested with `pamtester`, not on a live lock screen.". The sentence is one of the reasons the verdict gives, next to the comparison with QSB-111.
3. Rejected: DELETE "They are still worth fixing: the YubiKey bug silently drops the second factor that the user set up, and the IPv6 bug keeps old `accept` r...". The brief asks each page to say why it is still worth fixing.
4. Rejected: REPLACE "Not only the shipped, comment-only `yk-secret-key.hex` but **any malformed, invalid-hex (`0xINVALIDHEX`), odd-length (`abc`) or CRLF-edit...". The examples are the test inputs the old page names.
5. Accepted: REPLACE "If a YubiKey login password (`login-pass`) is set, that password is still required.".
6. Accepted: REPLACE "This was shown with `pamtester` against the dom0 PAM stack ([proof][yk-proof]). The screen locker and `lightdm` themselves were not run.".
7. Rejected: REPLACE "Only dom0 root can write the key file, so this needs the file to be left as shipped or mistyped by the user.". "it must be left" reads as advice; the sentence states a precondition.
8. Rejected: DELETE "In a kernel `ip netns` packet capture, `3/3` IPv6 pings leaked before the fix and `0/3` after it.". The packet capture is the decisive result for this bug, and readers may arrive through the section's heading.
9. Accepted with a change: REPLACE "`qfile-unpacker` (`qfile-unpacker.c`) on `main` could be tricked by a local user into unmounting a cross-device mountpoint, and it ran `c...", applied as "A local user could trick `qfile-unpacker` (`qfile-unpacker.c`) on `main` into unmounting a cross-device mountpoint. It also ran `chroot(".")` underneath the bind mount.". Two sentences, as proposed, and the file name stays, because it is the old page's fact and the fix section no longer names it.
10. Accepted: REPLACE "The fix refuses that fallback (`47/47` upstream socket tests pass).".
11. Accepted: REPLACE "The command counts the characters in the non-comment lines of the key file, newlines included.".
12. Accepted: REPLACE "The patches are the `22` files in".
13. Accepted: REPLACE "The audit covered 17 of 17 IPC and app repositories".
14. Accepted: REPLACE "Three independent hostile review passes checked all 15 patched repositories".
15. Accepted: REPLACE "Already reported by someone else, so not sent (below)".
16. Accepted: REPLACE "Three separate checks asked whether these bugs could let input from another qube take control of an instruction pointer (`RIP`) or run hi...".
17. Accepted: REPLACE "What the three checks found, the proof files and the commands to re-run them".
18. Accepted: REPLACE "a read-only disclosure with no memory write".
19. Accepted: DELETE "All 24 shell scripts have `0` `eval` calls.".
20. Accepted: REPLACE "On 12 December 2026 the page was corrected in three places.".
21. Accepted: REPLACE "And earlier text said that no password was needed even with `login-pass` set, which is wrong.".
22. Accepted: DELETE "They confirmed `0` default-install QSBs.".

## Reader

The reader restated the lead. Answer 5: (a) The character count can't tell valid hex digits from invalid characters; the Am I affected? section now says so. (b) The verdict was categorical; it now says "None of these was shown to be a security vulnerability", which fits the comparison with QSB-111 that follows. (c) Whether the IPv6 failure was reproduced on Qubes: the records name a kernel `ip netns` packet capture, not a run on Qubes; the Shown by row says "in a network namespace". (d) The 22 patch files and the 21 reviewed bundles: the old page gives both counts and that one file was added on 8 December 2026; the records don't say more (follow-up in SUMMARY.md). (e) "Never run attacker code" went beyond the check; the control-flow summary now says that the check found no way, and why.

## Other changes after this round

The three changes under answer 5. Round 2 reviews the result.
