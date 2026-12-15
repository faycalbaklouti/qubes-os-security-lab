# Push instructions for the judge: QubesOS/qubes-gui-daemon#199, revision of 15 Dec 2026

Not a security item: kind `bug`. The change keeps qube windows working on an X server without access to `/dev/xen/privcmd`; it makes no permission tighter and shows no boundary crossing.

## What is pushed

One commit that replaces the PR's only commit, `5d74d55e743fe842b1b93adeb00b59825e56675d`.

| | |
|---|---|
| Bundle | `PR-199/qubes-gui-daemon-199-rev.bundle`, ref `refs/heads/fix/shmoverride-optional-privcmd-9717` (the PR's head branch), range `4d8c2519..` |
| Commit (unsigned) | `681f5f3a8e46c76c53be988213ce45b9a6e7e6fe` |
| Tree, as reviewed in the shape round | `6b6f4e381cda2e1f2605838c2a61284cc4e8d4a3` |
| Parent | `4d8c2519ec7037d4cf7199404505418d343e401d` (`main`, unchanged on 15 Dec 2026) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | `shmoverride/shmoverride.c`, 11 insertions, 2 deletions (the PR head has 3 files, 247 insertions, 7 deletions) |
| Same commit as a patch | `PR-199/0001-shmoverride-keep-mapping-grant-refs-without-privcmd.patch` |
| Commit message | `PR-199/commit-msg.txt` (`style-check --kind commit-msg`: 0 failures, 0 warnings) |
| Written by | Claude Opus 5.5 (code, message), lane RESUBMIT-CODE-gui-daemon-w2b |

## Steps

1. Re-read the PR. Expected: open, head still `5d74d55e`, no comment, no review. If somebody has written since, stop and send their request to this lane.
2. In a clone of the fork: `git fetch PR-199/qubes-gui-daemon-199-rev.bundle fix/shmoverride-optional-privcmd-9717` and check out `FETCH_HEAD`. Compare `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the identity above.
3. Sign the commit (`git commit --amend --no-edit -S`). The tree must not change. `git log -1 --format=%B` must equal `PR-199/commit-msg.txt`, with no `Co-authored-by` or `Signed-off-by` line.
4. `git push --force-with-lease=fix/shmoverride-optional-privcmd-9717:5d74d55e743fe842b1b93adeb00b59825e56675d <fork> HEAD:fix/shmoverride-optional-privcmd-9717`. One commit, no second commit on top.
5. Publish `proof-for-publish/QubesOS__qubes-gui-daemon__199-revision/` as `proofs/QubesOS__qubes-gui-daemon__199-revision/` (PNG files through Git LFS). `style-check --kind issue` on its README: 0 failures, 3 warnings (file names). Put the permalink where FACTS.md says `PROOF_URL`.
6. Replace the PR body with the text the prose step writes from `PR-199/FACTS.md`, one edit; the title becomes the commit subject plus the tag (`[bug:low]` unless the priority judge says otherwise): "shmoverride: keep mapping grant refs without privcmd [bug:low]".
7. No comment on the PR: nobody asked anything.

## If something has changed

- `main` has moved and the commit still applies: push as above, no rebase. If it no longer applies, return the item to this lane.
- A review or a comment by a person has arrived: don't push; queue their request for this lane.

## Records

- Decision and plan: `PR-199/DECISION.md`, `PR-199/PLAN.md`; facts for the text: `PR-199/FACTS.md`.
- Council: `COUNCIL/RESUBMIT-gui-daemon-w2b-199/` on the lab host (and `/srv/lanes/council/RESUBMIT-gui-daemon-w2b-199/` on aws2): round 1 plan, rounds 2 and 3 patch, round 4 shape on the tree above. Every round has SUMMARY.md and RESPONSES.md.
- Proof: the proof folder above; tracker notes for what stayed out: `TRACKER-NOTES.md`.
