# push.md: QubesOS/qubes-manager#486 (pr-keep)

Nothing to push: the code stays exactly as it is on the PR.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-manager/pull/486 |
| head branch | `fix/10433-name-dot` (our fork) |
| base | `main`, `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` |
| head commit | `5dde992eb9dec686c8a3a5a3f0c3492fa3dd0ac2` (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed with C639016166787AC6 on 13 Dec) |
| tree | `41c8d2aa8478ff8dd69b3d06f559c151795dce31`, the tree of the clean shape round (`COUNCIL/RESUBMIT-CODE-manager-w2-486/round-2/TREE.txt`) |
| bundle | `qubes-manager-486-keep.bundle`: this one commit on `refs/heads/fix/10433-name-dot`, prerequisite `55a87fe`, sha256 `221c877a10bc684036cd02dd0540ee91869a5dde7933d21e1c5f179068c8f5df` (`logs/bundle-verify.txt`) |

Don't amend, rebase, re-sign or force-push `5dde992e`. The shape round reviewed this exact tree, GitLab CI passed on its merge with `main` (pipeline 3191005282), and the proof's patched RPM was built from the same change (proof README, "How it was run" step 2).

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-manager refs/pull/486/head   # still 5dde992eb9dec686c8a3a5a3f0c3492fa3dd0ac2
git ls-remote https://github.com/QubesOS/qubes-manager refs/heads/main      # 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b, or #486 still merges cleanly
```

Also check that no person has commented on or reviewed the PR since it opened (the snapshot of 15 Dec 13:08 UTC has only Codecov's comment).

The judge's step: have the prose step write the body again from FACTS.md (regenerate, don't append), run D6 and `style-check --kind pr-body --repo QubesOS/qubes-manager --title "Accept dots in the clone name and search fields [bug:low]"` on it, keep the title, and edit the body in place once. No reply is owed: nobody asked for a change.
