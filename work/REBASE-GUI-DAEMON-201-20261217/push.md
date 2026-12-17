# Push notes for the judge: QubesOS/qubes-gui-daemon#201, rebase of 17 Dec 2026

Kind `[bug:mid]`, no security claim. Rework of an already submitted PR after #193 merged into `main`, not paced (user, 16 Dec: "we want all already submitted brought to the same standard, no pacing on that"). The PR has shown `mergeable_state: dirty` since #193 merged at 13:55 UTC.

## What is pushed

2 commits that replace the PR's head `3ff5bfcc27134a9ae412d931b5135a3663c1c278` (signed, on `main` 4d8c2519), rebased onto `main` cd07eadd.

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/REBASE-GUI-DAEMON-201-20261217/qubes-gui-daemon-201-rebased.bundle`, ref `refs/heads/guid-xfce4-screensaver`, sha256 `7e668fa27f553eb407e29c4fcd9035820971159e77e867c52c57cfdf12875f71`; it needs `cd07eadd039f2108985020fb8c28769a92d650f3` |
| Head commit (unsigned) | `880c3b051a92d91c51543bf26828f8599e4da071` |
| Tree, as reviewed in the shape round | `972b95cfc5d430a80ad695a7662a637d977c19b9` |
| Commit 1 | `dbff44479a49fd264a0d1b50949af7ac81c4f356`, tree `87bacb1d73931bd471860192d804faee84ea3481` |
| Parent of the first commit | `cd07eadd039f2108985020fb8c28769a92d650f3` (`main` = the head of #193, merged 2026-12-17T13:55:01Z) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers; author dates 2026-12-16T07:15:00Z kept |
| Diff against `main` | 1 file changed, 18 insertions(+), 16 deletions(-) |
| Branch and base | `guid-xfce4-screensaver` on the fork, base `main` |
| Title | unchanged: `Keep qube popups below the xfce4-screensaver lock screen [bug:mid]` (no title_file) |
| Body | `/srv/qubes-lab/runs/completion-20261212/REBASE-GUI-DAEMON-201-20261217/body.md` |
| Commit messages | unchanged from the PR's two commits (`commit-msg-dbff4447.txt`, `commit-msg-880c3b05.txt`) |

## Steps

1. Re-read the PR. Expected: open, head `3ff5bfcc27`, no review, no comment, `mergeable_state: dirty` (read 2026-12-17T15:25Z). If anybody has written since, stop: their request comes first and goes back to a lane.
2. Fetch the bundle into a clone of the fork that has `main` cd07eadd (`git fetch <bundle> guid-xfce4-screensaver`), check out `FETCH_HEAD`, and compare `git rev-parse 'HEAD^{tree}'` with the tree above and every commit's author and committer with the identity above.
3. Sign every commit (`git rebase --exec 'git commit --amend --no-edit -S' cd07eadd039f2108985020fb8c28769a92d650f3`); the tree must not change, and each message must equal its `commit-msg-*.txt` with no `Co-authored-by` line.
4. `git push --force-with-lease=guid-xfce4-screensaver:3ff5bfcc27134a9ae412d931b5135a3663c1c278 <fork> HEAD:guid-xfce4-screensaver` (force-push: the PR's commits are replaced and nobody has reviewed them).
5. The proof folder `proof-for-publish/QubesOS__qubes-gui-daemon__201-rebase/` is published as `proofs/QubesOS__qubes-gui-daemon__201-rebase/` by the proof step, which also fills the proof link and the tracker commit of the two screenshot URLs in body.md. Check that body.md has no placeholder left before posting.
6. Replace the body with `body.md`. Title unchanged. No comment: nobody asked anything.
