# HOLD: unman/shaker#37 (same tree, new commit message)

Internal candidate only. No queue entry, public proof update or permission to push. The template run failed before a valid comparison. Only the council records can establish review status.

| | |
|---|---|
| PR | https://github.com/unman/shaker/pull/37 |
| head branch | `gh-cli-signing-key` on our fork `faycalbaklouti/shaker` |
| base | `main`, `963a992539822518245dfb40533f909e33cac51e` |
| current head | `8958e89375eba105636c5096f717fbc33a2aae80` (signed, 12 Dec) |
| new commit | `77d9a2510e431b862619cef1e1c30dd7d67adc21`, unsigned; author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, author date kept (2026-12-12T07:37:57Z), no trailer |
| tree | `a01e116d5559090dd364cc82c81855f51ef7b334`: also the tree of the current head |
| bundle | `unman-shaker-37-revision.bundle`: this one commit on `refs/heads/gh-cli-signing-key`, prerequisite `963a992` (`logs/bundle-verify.txt`) |
| commit message | `commit-msg.txt`, subject "Doc, Qubes-builder - update GitHub CLI signing key" |

Only the commit message changes; the files are byte-identical to what the PR has now.

Before pushing, check that nothing moved and nobody wrote on the PR:

```
git ls-remote https://github.com/unman/shaker refs/pull/37/head refs/heads/main
# 8958e89375eba105636c5096f717fbc33a2aae80 refs/pull/37/head, 963a992539822518245dfb40533f909e33cac51e refs/heads/main (15 Dec 15:25 UTC)
```

At 15:25 UTC on 15 Dec there was no comment and no review (snapshot of 13:08 UTC; the last update, 12 Dec 13:43, was ours).

No reply owed. See FACTS.md for the limits of the existing evidence.
