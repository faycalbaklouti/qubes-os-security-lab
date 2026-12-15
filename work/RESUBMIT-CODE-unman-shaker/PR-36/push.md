# push.md: unman/shaker#36 (pr-keep)

Nothing to push: the code stays exactly as it is on the PR.

| | |
|---|---|
| PR | https://github.com/unman/shaker/pull/36 |
| head branch | `git-check-repo-argument` on our fork `faycalbaklouti/shaker` |
| base | `main`, `963a992539822518245dfb40533f909e33cac51e` |
| head commit | `45a08709459b30a9d7b90869b3eef21c7cba59ee` (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed with C639016166787AC6 on 12 Dec) |
| tree | `bf2de5749eca4d585f9f6fac39f383ead6e1a239`, the tree of the clean shape round (`COUNCIL/RESUBMIT-CODE-unman-shaker-36/round-2/TREE.txt`) |
| bundle | `unman-shaker-36-keep.bundle`: this one commit on `refs/heads/git-check-repo-argument`, prerequisite `963a992` (`logs/bundle-verify.txt`) |

Don't amend, rebase, re-sign or force-push `45a0870`. The shape round reviewed this exact tree, and both proof pages
installed its `git/qubes.Git` byte for byte (SHA-256 `b9dc3002...`).

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/unman/shaker refs/pull/36/head refs/heads/main
# 45a08709459b30a9d7b90869b3eef21c7cba59ee refs/pull/36/head, 963a992539822518245dfb40533f909e33cac51e refs/heads/main (15 Dec 12:19 UTC)
```

Also check that nobody has commented or reviewed since: at 12:19 UTC on 15 Dec there was no comment and no review
(snapshot of 12:04 UTC: 0 comments, 0 reviews, last update 2026-12-12T13:43:07Z, which was ours).

The judge's steps:

1. Publish the new proof folder `proof-for-publish/unman__shaker__git-repo-argument-debian/` (README by Claude Opus
   5.5; `style-check --kind issue --sec` 0 failures 0 warnings; `render_md.py --check` 0 errors 0 warnings; three PNGs,
   which go through LFS).
2. Have the prose step write the body again from `FACTS.md` (regenerate, don't append), with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/c0f8d995d825c813c6a1a86c368a4f70b79b410d/proofs/unman__shaker__git-repo-argument-debian/README.md replaced by the
   README permalink. Run D6 and `style-check --kind pr-body --repo unman/shaker --title "git: serve only the repository
   named in the qrexec call [sec:mid]"` on it.
3. Re-judge the tag with the new default-rule result (FACTS.md, "The change as it is now"). The live title ends with
   `[sec:mid]`; keep the title otherwise.
4. Edit the body in place once. No push and no reply: nobody asked for a change.
