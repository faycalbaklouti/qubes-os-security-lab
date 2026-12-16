# push.md: BawdyAnarchist/quBSD#14 (pr-revision)

One new commit with the same tree as the PR's current head, plus a new title and a new body. Nobody asked for a change, so there is no reply.

| | |
|---|---|
| PR | https://github.com/BawdyAnarchist/quBSD/pull/14 |
| head branch | `fix/host-eval-and-xephyr-clipboard` on the fork `faycalbaklouti/quBSD` |
| base | `main` (upstream `19a380f020bbe4329ff0e1ee1841b5d696db2156` on 16 Dec; the commit's parent is `ff1a07743fd786125dd58dc0c4f7180b4e0eabd4`, which `main` contains) |
| PR head seen | `286891d54e1e81392872bb0bddd7c9bd98072251` (`git ls-remote`, 16 Dec 03:42Z, and the GitHub snapshot of 03:03Z) |
| new commit | `2887993071a6a244c5aaf82b782a4b0841e977e6`, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| tree | `30ed3291b92d969a1ac5044eb8c32c7bcec36df2`, the same as `286891d`, and the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-BawdyAnarchist-quBSD-PR-14/round-2/TREE.txt`) |
| bundle | `quBSD-14-v3.bundle` (sha256 `9935c3226c70511485d90685663f013772e9032e6cfd4db380717d144054ba44`): `refs/heads/fix/host-eval-and-xephyr-clipboard` at `2887993`, prerequisite `ff1a077`; checked in a fresh clone of upstream (`logs/bundle-verify.txt`) |
| title | `title.txt`: `Reset Ctrl/Shift state on key release in xephyr-xclip [sec:low]` (was `xephyr-xclip: clear Ctrl/Shift state on key release [sec:low]`) |
| body | `body.md`, which replaces the whole description |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/BawdyAnarchist/quBSD refs/pull/14/head   # still 286891d54e1e81392872bb0bddd7c9bd98072251
git ls-remote https://github.com/BawdyAnarchist/quBSD refs/heads/main      # 19a380f..., or c_code/xephyr-xclip.c on main still sets 1 at lines 771 and 773
```

Also check that #14 has no comment, review or label by anyone else (none in the snapshot of 16 Dec 03:03Z; PR `updatedAt` 2026-12-12T16:28:14Z). If `main` changed `c_code/xephyr-xclip.c` or a maintainer commented, hold the item.

The push: sign the one commit with the same tree and message, then push it with `--force-with-lease=refs/heads/fix/host-eval-and-xephyr-clipboard:286891d54e1e81392872bb0bddd7c9bd98072251`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `30ed3291b92d969a1ac5044eb8c32c7bcec36df2`. Then set the title and body in place, with no comment.

Not rebased onto `main`, on purpose. GitHub reports the PR as mergeable, `git merge-tree --write-tree 19a380f 2887993` exits 0, and `main` hasn't touched `c_code/` since `ff1a077`. Keeping the parent keeps the tree that was tested and shape-reviewed.
