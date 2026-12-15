# push.md: BawdyAnarchist/quBSD#14 (pr-keep)

Nothing to push: the code stays exactly as it is on the PR.

| | |
|---|---|
| PR | https://github.com/BawdyAnarchist/quBSD/pull/14 |
| head branch | `fix/host-eval-and-xephyr-clipboard` (our fork `faycalbaklouti/quBSD`) |
| base | `main`, `54b18b3e43da411257cf0e02630ec0b2e6949cee` (the PR's merge base is `ff1a077`; `git merge-tree --write-tree main 286891d` exits 0) |
| head commit | `286891d54e1e81392872bb0bddd7c9bd98072251` (author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer, signed with C639016166787AC6 by the judge on 12 Dec) |
| tree | `30ed3291b92d969a1ac5044eb8c32c7bcec36df2`, the tree of the clean shape round (`COUNCIL/RESUBMIT-CODE-BawdyAnarchist-quBSD-14/round-1/TREE.txt`) |
| bundle | `quBSD-14-keep.bundle`: this one commit on `refs/heads/fix/host-eval-and-xephyr-clipboard`, prerequisite `ff1a077`, checked in a fresh clone of upstream (`bundle-verify.txt`) |

Don't amend, rebase, re-sign or force-push `286891d`. The shape round reviewed this exact tree, and its `c_code/xephyr-xclip.c` (blob `b9da3c19`) is the file the 12 Dec FreeBSD runs tested as the fix. The bundle carries the commit as it is on the PR, with its 12 Dec signature; it isn't an unsigned copy, because a copy would be a different commit.

If a maintainer later asks for a change that needs a new commit, drop the `xephyr-xclip:` prefix from the subject then (the repository's log has no component prefixes; shape critic Gemini 4 Neon, round 1).

Before the body edit, check that nothing moved:

```
git ls-remote https://github.com/BawdyAnarchist/quBSD refs/pull/14/head   # still 286891d54e1e81392872bb0bddd7c9bd98072251
git ls-remote https://github.com/BawdyAnarchist/quBSD refs/heads/main      # 54b18b3e43da411257cf0e02630ec0b2e6949cee, or #14 still merges cleanly and main's c_code/xephyr-xclip.c still sets 1 on release (lines 771 and 773)
```

Also check that there is no comment, review or label by anyone else on #14: there was none in the snapshot of 15 Dec 13:08 UTC (PR `updatedAt` 2026-12-12T16:28:14Z), so `last_other_activity_seen` is empty.

The judge's step: have the prose step write the body again from FACTS.md (regenerate, don't append), run D6 and `style-check --kind pr-body --repo BawdyAnarchist/quBSD --title "xephyr-xclip: clear Ctrl/Shift state on key release [sec:low]"` on it, keep the title, and edit the body in place once. No reply is owed: nobody asked for a change.
