# push.md: unman/shaker#36 (pr-keep)

Nothing to push. The commit and the title stay exactly as they are on the PR; only the body is replaced.

| | |
|---|---|
| PR | https://github.com/unman/shaker/pull/36 |
| head branch | `git-check-repo-argument` on the fork `faycalbaklouti/shaker` |
| base | `main`, 963a992539822518245dfb40533f909e33cac51e |
| head commit | 45a08709459b30a9d7b90869b3eef21c7cba59ee (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, signed with C639016166787AC6 on 12 Dec, no trailer) |
| tree | bf2de5749eca4d585f9f6fac39f383ead6e1a239, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-unman-shaker-PR-36/round-1/TREE`) |
| title | unchanged: `git: serve only the repository named in the qrexec call [sec:mid]` |
| body | `PR-36/body.md`, with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fa1a92c41743ff09149564351190451bfcfc20f6/proofs/unman__shaker__git-repo-argument-debian/README.md replaced by the permalink of the published README |

Don't amend, rebase, re-sign or force-push 45a0870: the shape round reviewed this exact tree, and the proof page
installed its `git/qubes.Git` byte for byte (SHA-256 `b9dc3002...`).

Before the body edit, check that nothing moved and that nobody wrote on the PR since 16 Dec 01:30 UTC:

```
git ls-remote https://github.com/unman/shaker refs/pull/36/head refs/heads/main
# expected: 45a08709459b30a9d7b90869b3eef21c7cba59ee refs/pull/36/head
#           963a992539822518245dfb40533f909e33cac51e refs/heads/main
```

Steps:

1. Publish `proof-for-publish/unman__shaker__git-repo-argument-debian/` (same path as the page of 15 Dec; only
   README.md changed: the model line now covers the steps of 16 Dec). The three PNGs are unchanged and go through LFS.
2. Replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/fa1a92c41743ff09149564351190451bfcfc20f6/proofs/unman__shaker__git-repo-argument-debian/README.md in `body.md` with the permalink of that README.
3. Edit the PR body in place once. No push and no reply: nobody asked for a change.
