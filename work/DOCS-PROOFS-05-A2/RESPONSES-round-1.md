# DOCS-PROOFS-05-A2, round 1: answers (author Claude Opus 5.5)

Round 1 ran on `docs.patch` sha256 `a6304d76b17799c9ec8bef4cc76d2d9e24f7aa37acbd5ee487f51536e4612168`. Critic: GPT 6.3 Astra (cut pass and reader test). Result: clean, 0 open reader points. The cuts were applied to the README sources by hand. `git diff --shortstat` before: 26 files changed, 1276 insertions(+), 748 deletions(-); after: see round 2.

## Cuts

| # | Cut | Outcome |
|---|---|---|
| 1 | DELETE "This page records the earlier head." | applied on the eight pages that had it; the title and the status sentence say it |
| 2 | "the test measures pass or fail, not a timing or memory figure." -> "only pass or fail." | rejected: the publication checker fails a sentence that names KSM without a timing or memory word ("KSM outside a timing or memory claim"), and the clause says why the KSM state doesn't affect the result, which every proof must state |
| 3 | the same, capitalised | rejected, as 2 |
| 4 | the second stock run of #705 in active form | applied |
| 5 | DELETE ", as the PR itself says" (#706) | rejected: it credits the "not end to end" caveat to the PR author; without it the page seems to assert a flaw the PR itself disclosed |
| 6 | "starts at session start" -> "starts at login" (#707) | applied with a change, "starts with the desktop session": an app qube has no login step, and the applet was checked 25 s after the session started |
| 7 | DELETE "The table shows whether `applet.py` was running." | applied; the lead names `applet.py` |
| 8 | DELETE the #709 sentence on `qubes-mount-dirs.service` | applied; the lead quotes the journal line with the unit |
| 9 | DELETE the #710 "visible difference" sentence | applied; the lead says what the net qube took |
| 10 | #711 counts sentence | applied |
| 11 | DELETE "All 83 trusted ... remained trusted." (#712) | applied; the regression row gives the count and where |
| 12 | DELETE "Details behind the table:" (#712) | rejected: the list needs a lead-in that ties it to the table |
| 13 | DELETE "This was an offline test." (#712) | applied |
| 14 | DELETE "The three scenarios:" (#9582) | rejected, as 12 |
| 15 | DELETE "The review finding above is about this case." (#9582) | applied |
| 16 | DELETE "Each table is folded, and its line says what it shows." | applied |
| 17 | DELETE "The numbers behind three of the results:" | rejected, as 12 |
| 18 | DELETE the second sentence of "Cause" (long path) | applied; the lead gives the sequence |
| 19 | "This very low-impact regression has a 4-line patch that was not sent upstream." | applied with a change, "This is a real regression with very low impact. Its 4-line patch is recorded here and was not sent upstream.": keeps the verdict "real regression" of the record and where the patch is |
| 20 | #19 boundary sentence | applied |
| 21 | DELETE "The point is that it no longer runs as SYSTEM or as another user." (#19) | rejected: it says why "not started" is the expected result; without it the PR column reads as a failure |
| 22 | DELETE the #20 window-title sentence | applied; the lead and the screenshot caption give the title |
| 23 | #20 regression sentence | applied |
| 24 | #21 regression sentence | applied |
| 25 | DELETE the repeated 15 s sentence (file sender) | applied; the lead and the table give it |
| 26 | #256 shared-column sentence | applied with a change, "Stock and the build with both fixes reverted gave the same results, so they share a column.": "reverted builds" alone doesn't say what was reverted |
| 27 | "The exact lines of the run log behind the table:" -> "Run log excerpts:" | applied |
| 28 | #257 placeholder instruction | applied |
| 29 | #261 column sentence | applied with a change, "Each column pairs the agent and the daemon of the same build.": "matching daemon" is vaguer than the build |
| 30 | #262 scratch directory sentence | applied |
| 31 | RemoteVM three new tests in one sentence | applied |
| 32 | ValidateParser limit sentence | applied |
| 33 | DELETE the repeated scratch-probe sentence (ValidateParser) | applied |
| 34 | qubesdb #88 forwarding sentence | applied |

## Reader

- Answer 5, #709: "says the shipped script is byte-identical to the one tested live, but later describes differences between the installed script and the PR head". Fixed in the status sentence: "says that the revision ships the same `vm-systemd/mount-dirs.sh` change as the head tested here, and that only the unit test was written again." The live test installed that change cherry-picked onto `v4.3.48`, as "How it was tested" says; `backport-equivalence.txt` shows the changed lines are the same.
- Answer 5, #262: "byte for byte" and "differs in its first line". Fixed: the build took the script byte for byte; rpmbuild then rewrote its first line, as in the stock package, so the installed file differs only there.
- Answer 5, forwarding: whether the stop on non-security submissions is still in force and the reason for the hold. Fixed: "It was rated a low-priority bug, not a security fix. Since 14 December 2026 the audit opens new upstream items only for security fixes, so the change stays in this tracker". The stop is in force on 18 December (the lane brief), and rework of items already submitted is not new.
- Answer 6, skimmed sentences: "This page records the earlier head." deleted (cut 1); "Each check sent 4 pings in the net qube under test." deleted (the cells say 4/4). Kept: "The last two rows are the regression checks." (#19; it says which rows are regression checks), "The script is `logs/s705.sh`." and the "Raw logs" and `traces.md` sentences (they say where the raw logs and the script are, which the brief asks pages to lead with), the KSM sentences (cut 2), "All throwaway qubes were removed afterwards." (the cleanup is part of the record), "The window titles show the names of the test qubes." (it explains the lab names in the screenshots), the model line and the disclosure (required).
- Answer 7: these are proof pages, not PR bodies, so there is no Testing and verification fold.

## Change after the round, before the answers above

- #707: the clause "which matters only for the RSS figures" was removed again from the KSM sentence ("KSM is off in this dom0."). The applet's RSS is measured inside a qube, and dom0 KSM doesn't merge guest pages, so the clause was wrong.
