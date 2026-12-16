# push.md: unman/shaker#37 (pr-keep)

Nothing to push. The commit and the title stay exactly as they are on the PR; only the body is replaced.

| | |
|---|---|
| PR | https://github.com/unman/shaker/pull/37 |
| head branch | `gh-cli-signing-key` on the fork `faycalbaklouti/shaker` |
| base | `main`, 963a992539822518245dfb40533f909e33cac51e |
| head commit | 8958e89375eba105636c5096f717fbc33a2aae80 (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, signed with C639016166787AC6 on 12 Dec, no trailer) |
| tree | a01e116d5559090dd364cc82c81855f51ef7b334, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-unman-shaker-PR-37/round-1/TREE`) |
| title | unchanged: `qubes-builder, qubes-doc: update GitHub CLI signing key [bug:mid]` |
| body | `PR-37/body.md`, with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9e795ae6deced8b2939c9c22208c4198ccfbb2b5/proofs/unman__shaker__gh-signing-key/README.md replaced by the permalink of the published README |

The reworded commit 77d9a251 prepared on 15 Dec (`RESUBMIT-CODE-unman-shaker-w2`) is not used: the posted commit
stays (DECISION.md).

Before the body edit, check that nothing moved and that nobody wrote on the PR since 16 Dec 01:30 UTC:

```
git ls-remote https://github.com/unman/shaker refs/pull/37/head refs/heads/main
# expected: 8958e89375eba105636c5096f717fbc33a2aae80 refs/pull/37/head
#           963a992539822518245dfb40533f909e33cac51e refs/heads/main
```

Steps:

1. Publish `proof-for-publish/unman__shaker__gh-signing-key/` (same path as the page of 12 Dec, so the old
   permalink keeps working). README.md is new: it corrects the template releases (qubes-doc uses `fedora-42`), adds
   table B (Fedora 42, 43 and 44 containers, files in `containers/`) and the model line. `logs/` is unchanged.
2. Replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/9e795ae6deced8b2939c9c22208c4198ccfbb2b5/proofs/unman__shaker__gh-signing-key/README.md in `body.md` with the permalink of that README.
3. Edit the PR body in place once. No push and no reply: nobody asked for a change.
