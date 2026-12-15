# Push instructions for the judge: QubesOS/qubes-gui-daemon#201, code kept, commit messages reworded (15 Dec 2026)

Not a security item: kind `bug`, as the cross-family check SEC-KIND-XFAM decided on 14 Dec (`held/SEC-KIND-SWEEP-20261214-QubesOS-qubes-gui-daemon-201.md`): keyboard input stays with the locker and no input capture was shown.

## What is pushed

The same tree as the PR head, with both commit messages rewritten. The old subject of commit 2 had 63 characters and failed the commit-message check, and both messages now say "qube" and end with the bare issue line.

| | |
|---|---|
| Bundle | `PR-201/qubes-gui-daemon-201-rev.bundle`, ref `refs/heads/guid-xfce4-screensaver` (the PR's head branch), range `4d8c2519..` |
| Commits (unsigned) | `cb42c0fed3b3c1acbcc03972722714b157c70dac` "Recognize xfce4-screensaver as a screensaver by default", then `ddaad4b728afaf123169d93cc8fc3e0471cfbb0a` "Keep qube popups below the lock screen when they are mapped" |
| They replace | `2cd53ce87138a9c796731262d1efbc86a705543a`, `deb2196a9b7acc65a1bc32ed3274e8e094440f5d` (same trees: commit 1 `96fa6d7a`, head `6ec1c6d2`) |
| Tree of the head, as reviewed in the shape round | `6ec1c6d21e4030be79a64b3b4a2a2d4c894bf5a3` |
| Parent | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; author dates of 13 Dec kept |
| Diff against `main` | `gui-daemon/xside.c`, 18 insertions, 16 deletions (unchanged) |
| Same commits as patches | `PR-201/0001-Recognize-xfce4-screensaver-as-a-screensaver-by-defa.patch`, `PR-201/0002-Keep-qube-popups-below-the-lock-screen-when-they-are.patch` |
| Commit messages | `PR-201/commit-msg-1.txt`, `PR-201/commit-msg-2.txt` (`style-check --kind commit-msg`: 0 failures, 0 warnings each) |
| Written by | Claude Opus 5.5 (the code on 13 Dec in lane IF9; the messages in this lane) |

## Steps

1. Re-read the PR. Expected: open, head still `deb2196a`, no comment, no review. If somebody has written since, stop and send their request to this lane.
2. In a clone of the fork: `git fetch PR-201/qubes-gui-daemon-201-rev.bundle guid-xfce4-screensaver`, check out `FETCH_HEAD`; `git diff deb2196a9b7acc65a1bc32ed3274e8e094440f5d FETCH_HEAD` must be empty, and the head's tree must equal the one above.
3. Sign both commits (`git rebase --exec 'git commit --amend --no-edit -S' 4d8c2519`). The trees must not change; the messages must equal the two files, with no trailer lines.
4. `git push --force-with-lease=guid-xfce4-screensaver:deb2196a9b7acc65a1bc32ed3274e8e094440f5d <fork> HEAD:guid-xfce4-screensaver`.
5. Publish `proof-for-publish/QubesOS__qubes-gui-daemon__201-stacking/` as `proofs/QubesOS__qubes-gui-daemon__201-stacking/` (the stacking test on `main` of 15 Dec); the earlier lock-screen proof is already published (`proofs/QubesOS__qubes-gui-daemon__xfce4-screensaver-popups/` at dff2dc43). Put the permalinks where FACTS.md says `PROOF_URL` and `PROOF2_URL`.
6. Replace the PR body with the text the prose step writes from `PR-201/FACTS.md`, one edit; the title keeps the tag `[bug:mid]` unless the priority judge says otherwise.
7. No comment on the PR: nobody asked anything.

## If something has changed

- QubesOS/qubes-gui-daemon#194 (Janik Besendorf) changes the same two default-list lines: if it is merged first, the two lines need a rebase (a text conflict, both names belong in the list); return the item to this lane.
- Our QubesOS/qubes-gui-daemon#193 is queued with a revision next to the same `XMapWindow()` call; the two merge without a conflict and build together with `-Werror`.
- Two older items about this PR are still in `items/`: `TIGHTEN-POSTS-20261214-r13-QubesOS-qubes-gui-daemon-201.json` (a body edit, held as superseded by the RESUBMIT rework: never apply it) and `SEC-KIND-SWEEP-20261214-QubesOS-qubes-gui-daemon-201.json` (a retitle to `[sec:mid]`, resolved on 15 Dec as "stay bug, no retitle"). The only body edit is the one in step 6.

## Records

- Decision and plan: `PR-201/DECISION.md`, `PR-201/PLAN.md`; facts: `PR-201/FACTS.md`.
- Council: `COUNCIL/RESUBMIT-gui-daemon-w2b-201/`: round 1 plan, rounds 2 and 3 patch, round 4 shape on the tree above.
