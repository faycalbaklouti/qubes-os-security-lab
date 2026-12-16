# push.md: unman/shaker#38 (pr-revision)

Force-push one new commit to the PR branch, then replace the title and the body. No reply: nobody asked for a change.

| | |
|---|---|
| PR | https://github.com/unman/shaker/pull/38 |
| head branch | `git-qrexec-stdin` on the fork `faycalbaklouti/shaker` |
| base | `main`, 963a992539822518245dfb40533f909e33cac51e |
| PR head seen | abb38d44d9a1b9a87e1a93890d5b4be7c01e3681 (`git ls-remote` 2026-12-16T07:00Z) |
| new head | 3f3ae124fe583fb54d4c7583b944bd31585c921f, parent 963a992, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned (the judge signs), no trailer |
| tree | 3ba53389a23e0e600bc0a2d3478c5cec0d2cb3c7, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-unman-shaker-2-PR-38/round-3/TREE`) |
| bundle | `PR-38/git-qrexec-stdin.bundle` (`refs/heads/git-qrexec-stdin`, needs 963a992) |
| title | `PR-38/title.txt`: `Sys-git - fix clone and push hanging on Fedora clients [bug:mid]` (was `git: keep git-qrexec's logging line off git's stdin (fixes Fedora clients hanging) [bug:mid]`) |
| body | `PR-38/body.md`, with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/unman__shaker__git-qrexec-stdin/README.md replaced by the permalink of the published `proofs/unman__shaker__git-qrexec-stdin/README.md` |

Signing changes the commit hash but not the tree: check `git rev-parse HEAD^{tree}` is 3ba53389 after signing. Any
other change to the tree needs a new shape round.

Before the push, check that nothing moved and that nobody wrote on the PR since 16 Dec 07:00 UTC:

```
git ls-remote https://github.com/unman/shaker refs/pull/38/head refs/heads/main
# expected: abb38d44d9a1b9a87e1a93890d5b4be7c01e3681 refs/pull/38/head
#           963a992539822518245dfb40533f909e33cac51e refs/heads/main
```

Steps:

1. Publish `proof-for-publish/unman__shaker__git-qrexec-stdin/` at the same tracker path as the page of 12 Dec. The
   README is new, and `rerun-d516f94/` and `0001-Sys-git-fix-clone-and-push-hanging-on-Fedora-clients.patch` are
   added. The 12 Dec files are unchanged, so old permalinks stay valid. Write the 'Models used for each step' table
   from the item's `models` field into the README.
2. Replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/unman__shaker__git-qrexec-stdin/README.md in `body.md` with the permalink of that README.
3. Sign the commit, check the tree hash, force-push `git-qrexec-stdin`.
4. Edit the PR title and body in place once.
