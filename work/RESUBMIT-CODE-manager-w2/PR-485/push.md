# push.md: QubesOS/qubes-manager#485 (pr-keep)

Nothing to push: the code stays exactly as it is on the PR.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-manager/pull/485 |
| head branch | `fix/10996-clear-threads` (our fork) |
| base | `main`, `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` |
| head commit | `1ad8f72cc02a13fc0f5e40ba0338208c9dccc01c` (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed with C639016166787AC6 on 13 Dec) |
| tree | `8c730e3f8af4bee4dfa0c0834a099cf25fc90270`, the tree of the clean shape round (`COUNCIL/RESUBMIT-CODE-manager-w2-485/round-1/TREE.txt`) |
| bundle | `qubes-manager-485-keep.bundle`: this one commit on `refs/heads/fix/10996-clear-threads`, prerequisite `55a87fe`, sha256 `1f0b54a24e773f5b48aa8ae97dd3c328c0eee13523659f76d832f83a7fb0dfef` (`logs/bundle-verify.txt`) |

Don't amend, rebase, re-sign or force-push `1ad8f72c`. The shape round reviewed this exact tree, GitLab CI passed on its merge with `main` (pipeline 3191005185), and the proof's patched RPM was built from the same change (proof README, "How it was run" step 3).

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-manager refs/pull/485/head   # still 1ad8f72cc02a13fc0f5e40ba0338208c9dccc01c
git ls-remote https://github.com/QubesOS/qubes-manager refs/heads/main      # 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b, or #485 still merges cleanly
```

Also check that no person has commented on or reviewed the PR since it opened (the snapshot of 15 Dec 13:08 UTC has only Codecov's comment).

The judge's step: have the prose step write the body again from FACTS.md (regenerate, don't append), run D6 and `style-check --kind pr-body --repo QubesOS/qubes-manager --title "Fix crash when a thread finishes during a message box [bug:mid]"` on it, keep the title, and edit the body in place once. No reply is owed: nobody asked for a change.
