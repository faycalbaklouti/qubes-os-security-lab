# push.md: nil0x42/qubes-screenshooter#4 (pr-revision)

One new commit replaces the PR's only commit, with a new title and a new body. Nobody commented on or reviewed the PR, so there is no reply.

| | |
|---|---|
| PR | https://github.com/nil0x42/qubes-screenshooter/pull/4 |
| head branch | `refuse-unstripped-screenshot` on the fork `faycalbaklouti/qubes-screenshooter` |
| base | `master`, upstream `8ac06ad8e06a56d710f1b2b40d07395c57651de7` (16 Dec, `git ls-remote`), which is the commit's parent |
| PR head seen | `4f7b11534bc543e55eefd3e31bf91cb000077ac5` (`git ls-remote` of `refs/pull/4/head` and of the fork branch, 16 Dec, and the GitHub snapshot of 05:11Z) |
| new commit | `ef322ba894e1b7454c3926d02fa1cb10e4dcf2c3`, unsigned, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers |
| tree | `ad49022d93328e2426992120641046ba321e015f`, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-nil0x42-qubes-screenshooter-PR-4/round-3/TREE.txt`) and of the live run |
| bundle | `qubes-screenshooter-4-v3.bundle` (sha256 `19471a177f1dfa9ae240ea2597a7287709fadd329625a0d55266f65e5c13b289`): `refs/heads/refuse-unstripped-screenshot` at `ef322ba`, prerequisite `8ac06ad`; verified in a fresh clone of upstream |
| title | `title.txt`: `Don't send the screenshot if stripping fails [bug:low]` (was `Don't send the screenshot if border or EXIF stripping fails [bug:low]`; now the commit subject plus the tag) |
| body | `body.md`, which replaces the whole description; replace `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/13f990f7e995180d201cd90452e46255da708eeb/proofs/nil0x42__qubes-screenshooter__unstripped-send-v3/README.md` with the permalink of `proofs/nil0x42__qubes-screenshooter__unstripped-send-v3/README.md` |

Before the push, check that nothing moved:

```
git ls-remote https://github.com/nil0x42/qubes-screenshooter refs/pull/4/head refs/heads/master
# 4f7b11534bc543e55eefd3e31bf91cb000077ac5 and 8ac06ad8e06a56d710f1b2b40d07395c57651de7
```

Also check that #4 still has no comment, review or label by anyone else. If it does, or if `master` moved, hold the item.

The push: sign the one commit with the same tree and message, then push it to the fork with `--force-with-lease=refs/heads/refuse-unstripped-screenshot:4f7b11534bc543e55eefd3e31bf91cb000077ac5`. After the push, `git rev-parse HEAD^{tree}` on the branch must be `ad49022d93328e2426992120641046ba321e015f`. Then set the title and body in place, with no comment.

`git diff --shortstat master`: PR head 2 files, 19 insertions, 3 deletions; new commit 2 files, 15 insertions, 3 deletions.
