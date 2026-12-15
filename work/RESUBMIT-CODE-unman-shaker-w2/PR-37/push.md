# push.md: unman/shaker#37 (pr-revision: same tree, new commit message)

| | |
|---|---|
| PR | https://github.com/unman/shaker/pull/37 |
| head branch | `gh-cli-signing-key` on our fork `faycalbaklouti/shaker` |
| base | `main`, `963a992539822518245dfb40533f909e33cac51e` |
| current head | `8958e89375eba105636c5096f717fbc33a2aae80` (signed, 12 Dec) |
| new commit | `77d9a2510e431b862619cef1e1c30dd7d67adc21`, unsigned; author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, author date kept (2026-12-12T07:37:57Z), no trailer |
| tree | `a01e116d5559090dd364cc82c81855f51ef7b334`: the tree of the current head and of the clean shape round (`COUNCIL/RESUBMIT-CODE-unman-shaker-w2-37/round-3/TREE.txt`) |
| bundle | `unman-shaker-37-revision.bundle`: this one commit on `refs/heads/gh-cli-signing-key`, prerequisite `963a992` (`logs/bundle-verify.txt`) |
| commit message | `commit-msg.txt`, subject "Doc, Qubes-builder - update GitHub CLI signing key" |

Only the commit message changes; the files are byte-identical to what the PR has now.

Before pushing, check that nothing moved and nobody wrote on the PR:

```
git ls-remote https://github.com/unman/shaker refs/pull/37/head refs/heads/main
# 8958e89375eba105636c5096f717fbc33a2aae80 refs/pull/37/head, 963a992539822518245dfb40533f909e33cac51e refs/heads/main (15 Dec 15:25 UTC)
```

At 15:25 UTC on 15 Dec there was no comment and no review (snapshot of 13:08 UTC; the last update, 12 Dec 13:43, was ours).

The judge's steps:

1. Publish the proof folder `proof-for-publish/unman__shaker__gh-signing-key-fedora-42-43/` (README by Claude Opus 5.5). Put its permalink where PROOF_URL stands in FACTS.md.
2. Fetch the bundle into a clone of the fork, sign the commit with C639016166787AC6 without changing it otherwise (`git commit --amend --no-edit -S` keeps the tree), and check `git rev-parse HEAD^{tree}` is `a01e116d5559090dd364cc82c81855f51ef7b334` and the author is still faycalbaklouti noreply.
3. Push once: `git push --force-with-lease=gh-cli-signing-key:8958e89375eba105636c5096f717fbc33a2aae80 origin HEAD:gh-cli-signing-key`.
4. Have the prose step write the body again from FACTS.md (regenerate, don't append). Set the title to "Doc, Qubes-builder - update GitHub CLI signing key [bug:mid]" (the commit subject plus the tag; re-judge the priority). Run D6 and `style-check --kind pr-body --repo unman/shaker --title "<title>"`, then edit title and body in place once.
5. No reply: nobody asked for a change.
