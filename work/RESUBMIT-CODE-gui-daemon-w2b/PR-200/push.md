# Push instructions for the judge: QubesOS/qubes-gui-daemon#200, revision of 15 Dec 2026

Not a security item: kind `bug`. A qube can make its own audio daemon abort or grow (denial of service of that qube's audio only); nothing else was shown.

## What is pushed

Two commits that replace the PR's only commit, `91b48a02a2d0c0a47007382fb83bb1f895e35afb`.

| | |
|---|---|
| Bundle | `PR-200/qubes-gui-daemon-200-rev.bundle`, ref `refs/heads/fix/pacat-cmd-flood-coalesce` (the PR's head branch; renaming it would close the PR), range `4d8c2519..` |
| Commits (unsigned) | `1503dbbd0728a74153063e44235b92bced302a2d` "pulse: avoid abort on cork commands without playback stream", then `d36d6e2ef8f76018ca7962062d3a82eac98d2674` "pulse: unref the operation returned by pa_stream_cork()" |
| Tree of the head, as reviewed in the shape round | `ef5f0f0a42de734ceec6790e2cba60d2136fb5d6` |
| Parent | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | `pulse/pacat-simple-vchan.c`, 15 insertions, 7 deletions (the PR head has 65 insertions, 45 deletions) |
| Same commits as patches | `PR-200/0001-pulse-avoid-abort-on-cork-commands-without-playback-.patch`, `PR-200/0002-pulse-unref-the-operation-returned-by-pa_stream_cork.patch` |
| Commit messages | `PR-200/commit-msg-1.txt`, `PR-200/commit-msg-2.txt` (`style-check --kind commit-msg`: 0 failures, 0 warnings each) |
| Written by | Claude Opus 5.5 (code, messages), lane RESUBMIT-CODE-gui-daemon-w2b |

## Steps

1. Re-read the PR. Expected: open, head still `91b48a02`, no comment, no review. If somebody has written since, stop and send their request to this lane.
2. Decide once more between this revision and withdrawing the PR: it was found by code analysis and no user has reported it (C0.2). This lane recommends the revision (DECISION.md); one critic of round 1 preferred withdrawing.
3. In a clone of the fork: `git fetch PR-200/qubes-gui-daemon-200-rev.bundle fix/pacat-cmd-flood-coalesce`, check out `FETCH_HEAD`, compare the head's tree and both commits' identity with the table.
4. Sign both commits (`git rebase --exec 'git commit --amend --no-edit -S' 4d8c2519`). The head's tree must not change; the messages must equal the two files, with no trailer lines.
5. `git push --force-with-lease=fix/pacat-cmd-flood-coalesce:91b48a02a2d0c0a47007382fb83bb1f895e35afb <fork> HEAD:fix/pacat-cmd-flood-coalesce`.
6. Publish `proof-for-publish/QubesOS__qubes-gui-daemon__200-revision/` as `proofs/QubesOS__qubes-gui-daemon__200-revision/`. `style-check --kind issue` on its README: 0 failures, 3 warnings (file names). Put the permalink where FACTS.md says `PROOF_URL`.
7. Replace the PR body with the text the prose step writes from `PR-200/FACTS.md`, one edit, without the "Related to QubesOS/qubes-issues#11330" line. New title for both commits with the tag the priority judge sets, for example "pulse: fix abort and memory leak in cork command handling [bug:mid]".
8. No comment on the PR: nobody asked anything.

## If something has changed

- `main` has moved and the commits still apply: push as above. If they don't, return the item to this lane.
- Our QubesOS/qubes-gui-daemon#198 is queued with a revision of the same file (a6e4c06b); the two merge without a conflict and build together with `-Werror` (`build/make-merge200-198.log` in the proof folder).

## Records

- Decision and plan: `PR-200/DECISION.md`, `PR-200/PLAN.md`; facts: `PR-200/FACTS.md`.
- Council: `COUNCIL/RESUBMIT-gui-daemon-w2b-200/`: round 1 plan, rounds 2 and 3 patch, round 4 shape on the tree above.
- Tracker notes for what stayed out (the reconnect window, the duplicate watch, the `pa_context_drain()` reference, the per-command cost of a flood): `TRACKER-NOTES.md`.
