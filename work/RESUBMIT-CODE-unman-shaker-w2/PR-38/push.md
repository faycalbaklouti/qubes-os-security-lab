# push.md: unman/shaker#38 (pr-revision: new code, one commit)

| | |
|---|---|
| PR | https://github.com/unman/shaker/pull/38 |
| head branch | `git-qrexec-stdin` on our fork `faycalbaklouti/shaker` |
| base | `main`, `963a992539822518245dfb40533f909e33cac51e` |
| current head | `abb38d44d9a1b9a87e1a93890d5b4be7c01e3681` (signed, 12 Dec; the `</dev/null` version) |
| new commit | `2020c19892fa49b936ca4208a515b368ac9d416f`, unsigned; author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer |
| tree | `3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7`, the tree of the clean shape round (`COUNCIL/RESUBMIT-CODE-unman-shaker-w2-38/round-3/TREE.txt`) |
| bundle | `unman-shaker-38-revision.bundle`: this one commit on `refs/heads/git-qrexec-stdin`, prerequisite `963a992` (`logs/bundle-verify.txt`) |
| commit message | `commit-msg.txt`, subject "Sys-git - fix git hanging on clients where /bin/sh is bash" |

The commit replaces the PR's only commit: line 5 of `git/git-qrexec` drops the subshell and `exec cat` instead of giving them `</dev/null`. `git diff --shortstat 963a992`: `1 file changed, 1 insertion(+), 1 deletion(-)`, as before.

Before pushing, check that nothing moved and nobody wrote on the PR:

```
git ls-remote https://github.com/unman/shaker refs/pull/38/head refs/heads/main
# abb38d44d9a1b9a87e1a93890d5b4be7c01e3681 refs/pull/38/head, 963a992539822518245dfb40533f909e33cac51e refs/heads/main (15 Dec 15:25 UTC)
```

At 15:25 UTC on 15 Dec there was no comment and no review (snapshot of 13:08 UTC; the last update, 12 Dec 13:42, was ours).

The judge's steps:

1. Publish the proof folder `proof-for-publish/unman__shaker__git-qrexec-log-line/` (README by Claude Opus 5.5). Put its permalink where PROOF_URL stands in FACTS.md.
2. Fetch the bundle into a clone of the fork, sign the commit with C639016166787AC6 without changing it otherwise (`git commit --amend --no-edit -S` keeps the tree), and check `git rev-parse HEAD^{tree}` is `3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7` and the author is still faycalbaklouti noreply.
3. Push once: `git push --force-with-lease=git-qrexec-stdin:abb38d44d9a1b9a87e1a93890d5b4be7c01e3681 origin HEAD:git-qrexec-stdin`.
4. Have the prose step write the body again from FACTS.md (regenerate, don't append: the old body describes the earlier version). Set the title to "Sys-git - fix git hanging on clients where /bin/sh is bash [bug:mid]" (the commit subject plus the tag; re-judge the priority). Run D6 and `style-check --kind pr-body --repo unman/shaker --title "<title>"`, then edit title and body in place once.
5. No reply: nobody asked for a change.
