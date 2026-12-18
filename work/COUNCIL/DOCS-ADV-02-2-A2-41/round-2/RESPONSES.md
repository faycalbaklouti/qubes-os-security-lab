# Page 41, round 2 (prose): responses (author Claude Opus 5.5)

The cut pass and the reader test were done by GPT 6.3 Astra. Every cut is answered below. Cuts were applied to the page with the round's own wording unless marked otherwise.

## Cuts

0. Accepted: REPLACE "A configured YubiKey login password is still required. Otherwise, any password works.".
1. Accepted with a change: REPLACE "None of these was shown to be a security vulnerability under the Qubes threat model, and three hostile reviews found no default-install Q...", applied as "None of these was shown to be a security vulnerability under the Qubes threat model. Three hostile reviews found no default-install QSB among them.". Two sentences, as proposed, but "was shown to be" stays: findings don't "show" anything.
2. Rejected: DELETE "It was tested with `pamtester`, not on a live lock screen.". As in round 1: the sentence is one of the reasons the verdict gives, next to the comparison with QSB-111.
3. Rejected: REPLACE "They are still worth fixing: the YubiKey bug silently drops the second factor that the user set up, and the IPv6 bug keeps old `accept` r...". The brief asks each page to say why it is still worth fixing.
4. Rejected: DELETE "| Fix | Patches in this repository |". Most pages of this folder have a Fix row; it tells the reader at a glance where the fix is.
5. Rejected: DELETE "| Workaround | A valid 40-character hex secret in the YubiKey key file |". Every page of this folder ends its status table with a Workaround row.
6. Accepted: REPLACE "Not only the shipped, comment-only `yk-secret-key.hex` but **any malformed, invalid-hex (`0xINVALIDHEX`), odd-length (`abc`) or CRLF-edit...".
7. Rejected: REPLACE "Only dom0 root can write the key file, so this needs the file to be left as shipped or mistyped by the user.". As in round 1: "must be left" reads as advice; the sentence states a precondition.
8. Accepted: REPLACE "The fix requires a non-empty 40-hex-character `yk-secret-key.hex` and a valid `yk-Challenge` response before the comparison.".
9. Rejected: DELETE "In a kernel `ip netns` packet capture, `3/3` IPv6 pings leaked before the fix and `0/3` after it.". As in round 1: the packet capture is the decisive result for this bug.
10. Rejected: REPLACE "A local user could trick `qfile-unpacker` (`qfile-unpacker.c`) on `main` into unmounting a cross-device mountpoint.". The file name is the old page's fact, and the branch stays for readers who arrive through the heading.
11. Accepted with a change: REPLACE "The command counts characters in non-comment lines, including newlines. One 40-character secret on its own line gives `41`, and the shipp...", applied as "The count includes newlines but leaves out comments. A 40-character secret on its own line gives `41`, and the shipped comment-only file gives `0`. The count doesn't check that the characters are hex digits.". Shorter, as proposed, without the semicolon.
12. Accepted with a change: REPLACE "This audit's harness with python-fido2 2.2.1 reproduces it.", applied as "This audit's harness reproduces it with python-fido2 2.2.1.". "This audit's harness", so the reader knows whose harness.
13. Accepted: REPLACE "Someone else already reported it with a fix in a comment on [qubes-app-u2f#43][u2f43] on 25 November, and the maintainer acknowledged it,...".
14. Rejected: REPLACE "To re-run them from a clone of this repository:". Pages 28, 30 and 34 to 40 use "To re-run it from a clone of this repository:" before this kind of command.

## Reader

The reader restated the lead. Answer 5: (a) The lead said that anyone at the keyboard can log in, which the `pamtester` test alone doesn't show; it now says that dom0's PAM check passes without the YubiKey, and the verdict keeps the test's limits. (b) The verdict doesn't rest only on the setups being optional: the attacker can't create the bad key file, which only dom0 root can write, and the page compares the case with QSB-111. (c) The IPv6 bug now has a read-only check in `sys-net`, a `grep` of `/etc/resolv.conf` for the scoped link-local nameserver that the page describes; the records give no workaround beyond the fix. (d) The 22 patch files and 21 reviewed bundles: unchanged since round 1, a follow-up in SUMMARY.md.

## Other changes after this round

The lead sentence and the IPv6 check under answer 5. Round 3 reviews the result and is the last round for this page.
