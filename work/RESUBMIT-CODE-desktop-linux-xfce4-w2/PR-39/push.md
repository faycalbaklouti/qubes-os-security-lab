# push.md: QubesOS/qubes-desktop-linux-xfce4#39 (pr-keep)

Nothing to push: the code stays exactly as it is on the PR.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-xfce4/pull/39 |
| head branch | `fix-ctrl-alt-l-lock` (our fork faycalbaklouti/qubes-desktop-linux-xfce4) |
| base | `main`, `ca3b66e8c793c9b0e51f04227128d3a7a83f38fd` |
| head commit | `4fdf2b8c6999e8ddc88f1bc2e40b6edc0da7fd2a` (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed with C639016166787AC6 on 13 Dec) |
| tree | `838f32e190b479976d8fcb96384f661a4b6e21e7`, the tree of the shape round (`COUNCIL/RESUBMIT-CODE-desktop-linux-xfce4-w2-39/round-2/TREE.txt`) |
| bundle | `qubes-desktop-linux-xfce4-39-keep.bundle`: this one commit on `refs/heads/fix-ctrl-alt-l-lock`, prerequisite `ca3b66e`, sha256 `14c99562c21b9e63d3fb692a2d65fd0ea7da2bd9795742464dde91a2336b6f11` (`logs/bundle-verify.txt`) |

Don't amend, rebase, re-sign or force-push `4fdf2b8c`. The shape round reviewed this exact tree, GitLab CI passed on it (pipeline 3192441411, 23 jobs), and the proof's test build came from commit 2649e04, which has the same tree (`logs/tree-check.txt`).

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-desktop-linux-xfce4 refs/pull/39/head   # still 4fdf2b8c6999e8ddc88f1bc2e40b6edc0da7fd2a
git ls-remote https://github.com/QubesOS/qubes-desktop-linux-xfce4 refs/heads/main      # ca3b66e8c793c9b0e51f04227128d3a7a83f38fd, or #39 still merges cleanly
```

Also check that nobody has commented on or reviewed the PR since it opened (the snapshot of 15 Dec 14:13 UTC has no comments and no reviews), and that QubesOS/qubes-issues#10688 has no new comment that changes the picture.

The judge's step: have the prose step write the body again from FACTS.md (regenerate, don't append), run D6 and `style-check --kind pr-body --repo QubesOS/qubes-desktop-linux-xfce4 --title "Stop binding Ctrl+Alt+L to both lock and logout [bug:mid]"` on it, keep the title, and edit the body in place once. No reply is owed: nobody asked for a change.
