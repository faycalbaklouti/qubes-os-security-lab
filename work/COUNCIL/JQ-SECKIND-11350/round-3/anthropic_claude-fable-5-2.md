BLOCKING: none

NON-BLOCKING:
- All three, sentence 2: "built since `f077e5e`" names the precondition by a hash only, so it doesn't say how common it is (D4.1, T7). On #83 and #712 the hash now also comes before the cause paragraph that explains it (T2). The commit is from 4 January 2021 and was merged with QubesOS/qubes-builder-archlinux#52 on 6 January 2021 (commit and PR pages, checked today), so the sentence covers almost six years of builds. A user can compare a date with the build stamp in the template version (`4.3.0-202608190001`), and QSB-122 names affected systems by what a user can identify (qsb-122-2026.txt lines 55-58). | "... built since [`f077e5e`](https://github.com/QubesOS/qubes-builder-archlinux/commit/f077e5ea333915223cfb546d13b72785774976bd) (January 2021) are affected." Link the hash so the date is on the linked page (D6 row 9a); #712 keeps "`qubes-builder-archlinux`" in front of it.
- #83 and #712: "Shown" carries a second result that doesn't show the mirror attacker's effect.
  - #712: "`pacman-key -v` in one AppVM accepted a signature that a sibling AppVM made with the key read from the template's disk" puts a reduced relative inside a relative clause (S6) and restates Verification table row 3 (T6). Under "Security grounds" it also reads as the AppVM-to-AppVM path the plan dropped with option A.
  - #83: "the build scripts at stock `02f6d3b` left the pacman master secret key on disk after `09_cleanup.sh` (below)" restates the block two paragraphs down and the Verification paragraph (T6).
  - The trade-off is an item-specific "Shown" against one proposition per sentence. The project states a security point in one sentence (PRS.md s. 6). ben-grande wrote "PR description is too verbose" (https://github.com/QubesOS/qubes-core-agent-linux/pull/679) and that "reading descriptions feels like a burden, due to repetitiveness" (https://github.com/QubesOS/qubes-core-admin/pull/905).

  | In both PRs: "Shown: in QubesOS/qubes-issues#11350, pacman in the published R4.3 template installed a package from a test repository signed with the copied key." Each PR's own result stays in its block or table. If #712 keeps its clause, end it "that a sibling AppVM made with the same key" (fingerprint `3FF924EE...71BA` is on both pages).
- #11350, "Shown": "signed with the copied key (`SigLevel = Required`)" hangs the repository's setting on the key and ends the sentence on a gloss instead of the result (S2). The body's own sentence has it after "a test repository" (T3). | "... installed a package from a test repository (`SigLevel = Required`) signed with the copied key."
- Edit check: at 14:02 UTC today the live titles and bodies of all three items matched BODIES-CURRENT.md. #11350 had 11 comments, the last by another person on 10 Dec; #83 had none; #712 had only codecov. | Re-fetch and compare right before each PATCH, as planned, and keep the read-back diff.

CHOICE: B, with the changes above.
- **Against C:** it leaves `[sec:high]` titles without grounds, and maintainers ask "what security issue is" when they are missing (https://github.com/QubesOS/qubes-issues/issues/9044).
- **Against A:** it names traffic interception, which QSB-122 rules out under default HTTPS (qsb-122-2026.txt lines 83-84; `04_install_qubes.sh` line 30 enables `https://mirrors.kernel.org/`). It also names an AppVM that has no way to deliver a package.
- **For B:** its attacker and effect are the security team's own (lines 48-50 and 99-100) and those of `arch-chroot-lite` lines 22-24. I checked each cited line today and they match.
- **Tag:** `sec` at `high` follows andrewdavidwong's `security` and `P: major` labels. marmarek's comment (https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7585578905) rules out a QSB, not the kind.
- **Insert-only:** it leaves the overlap with each cause sentence (T6). Maintainers would take that over rewritten text on a thread where a reader already found our prose hard to follow (https://github.com/QubesOS/qubes-issues/issues/11350#issuecomment-7583397382).

VERDICT: ready after the non-blocking changes
