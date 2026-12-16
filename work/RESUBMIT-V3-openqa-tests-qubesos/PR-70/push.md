# push.md: QubesOS/openqa-tests-qubesos#70 (pr-keep)

Nothing to push: the code and the commit stay exactly as they are on the PR. The only change on GitHub is one in-place edit of the PR body with `body.md`. The title stays `api: refuse unexpected symlinks in a repo artifact [sec:low]`.

| | |
|---|---|
| PR | https://github.com/QubesOS/openqa-tests-qubesos/pull/70 |
| head branch | `fix/repo-artifact-symlinks` (fork faycalbaklouti/openqa-tests-qubesos) |
| base | `main`, `75ca7bdbab520b1d09b50c30da3a412c19de3ac1` |
| head commit | `077adcd14c34e875e142e5c8c766977e427af154`: author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed by the executor on 14 Dec |
| tree | `e407fbde02ddf49a6655b1862e340c435581597d`, the tree of the clean shape round (`COUNCIL/RESUBMIT-V3-openqa-tests-qubesos-PR-70-shape/round-1/TREE.txt`) and of the published proof |
| last activity by someone else | none: no comment, review or review comment since the PR was opened on 2026-12-14T22:02:23Z |

Don't amend, rebase, re-sign or force-push `077adcd`. The shape round reviewed this exact tree, and the end-to-end runs of the proof ran on it.

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/openqa-tests-qubesos refs/pull/70/head   # 077adcd14c34e875e142e5c8c766977e427af154
git ls-remote https://github.com/QubesOS/openqa-tests-qubesos refs/heads/main      # 75ca7bdbab520b1d09b50c30da3a412c19de3ac1, or #70 still merges cleanly
```

Also check that the PR still has no comment or review by someone else.

Proof: the folder is already published at tracker commit `4c136ed641f0215b16a3496d547ee3b059851530` (`proofs/QubesOS__openqa-tests-qubesos__repo-artifact-symlinks/`), and this lane changes none of its files. The pipeline adds the per-step model table from the item's `models` field. Replace every `PROOF_URL` in `body.md` with the permalink of the README at that commit.

No reply is owed: nobody asked for a change.
