# push.md: QubesOS/qubes-gui-agent-windows#15 (pr-keep)

Nothing to push: the code stays exactly as it is on the PR.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-gui-agent-windows/pull/15 |
| head branch | `fix/screen-grants-size` (our fork) |
| base | `master`, `e32cf3a072f760793d6d1440830a6216ca95faf8` |
| head commit | `582914b63b483b152e00bcb162e5f7d548975f27` (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed on 10 Dec) |
| tree | `8c30669529b5ca649e7c070cfc5ed9d5d230a2e7`, the tree of the shape round (COUNCIL/RESUBMIT-CODE-gui-agent-windows-15/round-2) |
| bundle | `qubes-gui-agent-windows-15-keep.bundle`: this one commit on `refs/heads/fix/screen-grants-size`, prerequisite `e32cf3a0` (`logs/bundle-verify.txt`) |

Don't amend, rebase, re-sign or force-push `582914b6`. The maintainer approved this exact commit, GitLab CI passed on it (pipeline 3181760946), and the live proof's `gui-agent.exe` was built from it.

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/QubesOS/qubes-gui-agent-windows refs/pull/15/head   # still 582914b63b483b152e00bcb162e5f7d548975f27
git ls-remote https://github.com/QubesOS/qubes-gui-agent-windows refs/heads/master   # e32cf3a072f760793d6d1440830a6216ca95faf8, or #15 still merges cleanly
```

Also check that there is no comment or review by another person after 2026-12-10T18:48:52Z (omeg's approval, the last one seen; the snapshot of 15 Dec 12:04 UTC had nothing newer).

The judge's step: have the prose step write the body again from FACTS.md (regenerate, don't append), run D6 and `style-check --kind pr-body --repo QubesOS/qubes-gui-agent-windows --title "gui-agent: sync screen size from capture before grants [bug:mid]"` on it, keep the title, and edit the body in place once. Under the 14 Dec stop on non-security submissions, whether that body edit goes out now is the judge's call. No reply is owed: nobody asked for a change.
