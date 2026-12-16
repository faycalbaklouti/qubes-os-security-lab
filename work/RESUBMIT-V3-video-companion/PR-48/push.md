# Push instructions for the judge: QubesOS/qubes-video-companion#48

`[bug:low]`, no security claim. Title unchanged: `webcam: exit non-zero on unsupported port IDs [bug:low]`.

## What is pushed

One commit that replaces the PR's only commit, `63d4b5b8c828781664a6569f5b32491637d5bdb3`. The tree is byte-identical to the PR head's tree. The code line was rewritten in this lane by Claude Opus 5.5 because DEEP-ATTRIB records that Gemini 4 Neon wrote the original commit. The commit message is new: the old one claimed unit tests that don't exist in the repository and said there was no live test.

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-video-companion/PR-48/qubes-video-companion-48.bundle`, ref `refs/heads/fix/webcam-reject-unsupported-port`, sha256 `ea47d326008262f2dd954c19f974ad7edb16f0ee435022d2e259274c579655a1`, prerequisite `b9a06e94a758964304aa1cdee7e821c888cecc3b` |
| Commit (unsigned), head | `99a1b4d6e5a131339305c95bb5e016ea84ca311b`, `webcam: exit non-zero on unsupported port IDs` |
| Tree, as reviewed in the shape round | `2f7bda2e7a32117742133ad3cc64d8d6f6336ce4` (council round 3, `TREE.txt`), the same as the PR head `63d4b5b8` |
| Base | `main` `b9a06e94a758964304aa1cdee7e821c888cecc3b`, unchanged since 24 Aug (`git ls-remote`, 16 Dec 04:50 UTC) |
| Author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| Diff against `main` | `1 file changed, 1 insertion(+)` (the PR head: the same) |
| Commit message | `PR-48/commit-msg.as-committed.txt` (what `git log --format=%B` prints) |
| Patch | `PR-48/patches/0001-webcam-exit-non-zero-on-unsupported-port-IDs.patch` |

## Steps

1. Re-read the PR and QubesOS/qubes-issues#11380. Expected: open, head still `63d4b5b8`, no review, no comment, `main` still at `b9a06e94`. If somebody has written since, stop: their request comes first and goes back to an implementation lane.
2. In a clone of the fork `faycalbaklouti/qubes-video-companion`: `git fetch <bundle> fix/webcam-reject-unsupported-port`, then check out `FETCH_HEAD`. Check `git rev-parse 'HEAD^{tree}'` = `2f7bda2e7a32117742133ad3cc64d8d6f6336ce4`, the identity with `git log --format='%an <%ae> | %cn <%ce>' b9a06e94..HEAD`, and that the message equals `commit-msg.as-committed.txt`.
3. Sign without changing the tree: `git commit --amend --no-edit -S`. Check the tree again.
4. `git push --force-with-lease=fix/webcam-reject-unsupported-port:63d4b5b8c828781664a6569f5b32491637d5bdb3 <fork> HEAD:fix/webcam-reject-unsupported-port`. It's a force push because the new commit replaces the PR's only commit, which has no review.
5. Replace the body with `PR-48/body.md`. The title stays. The proof link in the body is the existing tracker permalink (`1c4ca704`, proofs/QubesOS__qubes-video-companion__48/README.md); point it at the commit that adds the 'Models used for each step' table, as the pipeline does.
6. No comment: nobody asked anything, so no reply is owed.
7. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase.
- A review or a comment by a person has arrived: don't push. Queue their request for an implementation lane.
