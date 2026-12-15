# JQ-IF9: judge for the IF9 lock-screen items

STATUS: done (2026-12-13T15:36:27Z)

| Item | Decision | URL |
|---|---|---|
| IF9-qubes-desktop-linux-xfce4-10688 | posted, [bug:mid], Fixes #10688 | https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/39 |
| IF9-qubes-gui-daemon-10465 | posted, [bug:mid], Related to #10465 (not Fixes) | https://github.com/QubesOS/qubes-gui-daemon/pull/201 |
| IF9-qubes-issues-11050-diagnosis | posted (diagnosis comment) | https://github.com/QubesOS/qubes-issues/issues/11050#issuecomment-7675106112 |

Records: JUDGE-QUEUE/done/<id>.md for each item. Final texts as posted: final-10688-pr-title.txt, final-10688-pr-body.md, final-10465-pr-title.txt, final-10465-pr-body.md, final-11050-comment.md.

What the judge changed and why (details in the done records):
- xfce4 #39: the body and commit message said the Ctrl+Alt+L logout entry came from libxfce4ui 4.12.1; it came from a Fedora downstream patch (upstream never had it), now stated with 6d5525c. Folds merged to three, untested Xfce-in-qube scope added, and a release4.3 PR offered instead of opened.
- gui-daemon #201: "Fixes" became "Related to" in the body and in commit 2. xfce4-notifyd's notification windows aren't override-redirect by default, so the reporter's likely setup isn't covered by this guard; the claim about "notification bubbles" was removed. Added the release4.3/main function identity, the untested scope, the #193 overlap, and a note on a re-printed log line.
- #11050: the claim was narrowed to what was reproduced, and the table was clarified.

Signing: 4fdf2b8 (xfce4), 2cd53ce and deb2196 (gui-daemon), all C639016166787AC6 with the noreply identity. Signed trees are identical to the tested commits. GitHub verification valid; policy/qubesos/code-signing success on both PRs.
Matrix inbox (/tmp/opencode/completion-20261212/matrix/matrix-inbox.jsonl) read at 15:24 and again at ~15:33 UTC, right before posting: 12 lines, 4 messages from :invisiblethingslab.com accounts in total, the last at 2026-12-12 17:58 UTC (ben linking qubes-devel msg06016); none after 2026-12-13 00:25 UTC, so nothing asked to stop or slow down.
Public actions logged with log_action.sh: fork created (qubes-desktop-linux-xfce4), two branch pushes, two PRs, one comment.
Scratch: the local clone under /tmp/opencode/JQ-IF9 was deleted after the push, and so were the bare clones used for merge-tree checks on aws (work/).
Follow-ups for the orchestrator: none required. If marmarek or ben answer on #201 or #11050, the one-day wait before revisions applies.
