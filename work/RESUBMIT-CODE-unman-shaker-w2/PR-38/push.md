# HOLD: unman/shaker#38 (new code, one commit)

Internal candidate only. No queue entry, public proof update or permission to push. Only the council records can establish review status.

| | |
|---|---|
| PR | https://github.com/unman/shaker/pull/38 |
| head branch | `git-qrexec-stdin` on our fork `faycalbaklouti/shaker` |
| base | `main`, `963a992539822518245dfb40533f909e33cac51e` |
| current head | `abb38d44d9a1b9a87e1a93890d5b4be7c01e3681` (signed, 12 Dec; the `</dev/null` version) |
| new commit | `7f0499438a511a6a5c321ee18df539be7c1357c7`, unsigned; author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, author date 2026-12-15T14:42:55Z, committer date 2026-12-15T16:59:11Z, no trailer |
| tree | `3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7` (tested revision) |
| bundle | `unman-shaker-38-revision.bundle`: this one commit on `refs/heads/git-qrexec-stdin`, prerequisite `963a992` (`logs/bundle-verify.txt`) |
| commit message | `commit-msg.txt`, subject "Sys-git - fix git hanging on clients where /bin/sh is bash" |

The commit replaces the PR's only commit: line 5 of `git/git-qrexec` drops the subshell and `exec cat` instead of giving them `</dev/null`. `git diff --shortstat 963a992`: `1 file changed, 1 insertion(+), 1 deletion(-)`, as before.

Before pushing, check that nothing moved and nobody wrote on the PR:

```
git ls-remote https://github.com/unman/shaker refs/pull/38/head refs/heads/main
# abb38d44d9a1b9a87e1a93890d5b4be7c01e3681 refs/pull/38/head, 963a992539822518245dfb40533f909e33cac51e refs/heads/main (15 Dec 15:25 UTC)
```

At 15:25 UTC on 15 Dec there was no comment and no review (snapshot of 13:08 UTC; the last update, 12 Dec 13:42, was ours).

No reply owed. `logs/live/` is internal evidence, not a published proof page.
