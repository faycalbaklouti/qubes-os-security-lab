# Push instructions for QubesOS/qubes-core-admin-linux#250

Written 15 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-CODE-core-admin-linux; the writer gate fell back from Fable 5.2
and 5.1 on provider errors). For the judge; the lane has no credentials and pushed nothing.

## Decide first

#250 is a non-security PR found by code analysis, with no review or maintainer comment, and the user stopped new
non-security submissions on 14 Dec. This is a revision of an existing PR, not a new one. The judge decides between
pushing it and closing #250 (DECISION.md, last section, with the lane's recommendation to push). If the judge closes
it, nothing below applies, and the bundle stays as a record.

## What goes out

One commit replaces the PR's two commits. The second commit ("print only the progress bar that changed") leaves the
PR: it cited QubesOS/qubes-issues#10473, an out-of-memory crash of the updater GUI that qubes-desktop-linux-manager
fixed in 571655e and c2981c3, and it goes to a tracker note. The remaining commit is the first one, rebased onto main
2532b67 (ben's "Use admin utils wrappers for vm actions"), with no code change and its message written again from a
new live run.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-core-admin-linux/pull/250 |
| Head branch | `vmupdate-progress-values` in `faycalbaklouti/qubes-core-admin-linux` |
| Head on GitHub now | c8d37420d5a801efe305394182af142cb7da33c7 on a2ff2c3 (GitHub snapshot of 15 Dec 13:08 UTC; last update 12 Dec 13:59) |
| Bundle | `qubes-core-admin-linux-250-progress.bundle`, sha256 04e8fe0d236a342079bfc3d0c7033594216d0042a1deb200880fd10e7e00aa14 |
| Ref in the bundle | `refs/heads/rcal/250` = a6a034eaded98e149161d4aa1dae95376df5a37a (unsigned); prerequisite 2532b67d2b53 |
| Parent | 2532b67d2b53c8fd70f602c180edbab4c949d0a2, upstream main |
| Tree that the shape review judges | 997702d4ceba459ada53f493a7c5a3564b340d3c |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>; no Co-authored-by trailer (both old commits had one) |
| New title | `vmupdate: accept only progress values from 0 to 100 [bug:low]` (the commit subject; kind and priority are the priority judge's: a broken or compromised template disturbs only the updater's run, which is not a security issue) |

## Steps

1. Read the PR again (body, comments, reviews, head). If anyone commented since the snapshot, stop and follow their
   word.
2. In a clone of `faycalbaklouti/qubes-core-admin-linux` that has upstream `main`:

   ```
   git bundle verify qubes-core-admin-linux-250-progress.bundle
   git fetch qubes-core-admin-linux-250-progress.bundle refs/heads/rcal/250
   git checkout -B vmupdate-progress-values FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 997702d4ceba459ada53f493a7c5a3564b340d3c
   git log -1 --format='%an <%ae>%n%cn <%ce>%n%B'
   ```

3. Sign without changing it (`git commit --amend --no-edit -S'C639016166787AC6'`), then check the tree again.
4. Push once:

   ```
   git push --force-with-lease=vmupdate-progress-values:c8d37420d5a801efe305394182af142cb7da33c7 \
       origin HEAD:vmupdate-progress-values
   ```

5. Publish `proof-for-publish/QubesOS__qubes-core-admin-linux__250-progress-values/` from the lane dir as
   `proofs/QubesOS__qubes-core-admin-linux__250-progress-values/` and put its README permalink where `FACTS.md`
   says PROOF_URL.
6. Set the title, and replace the body with the text the prose step writes from `FACTS.md`. The old body's
   "Related to QubesOS/qubes-issues#10473" line goes. No reply is owed to anyone.

## Checks already done on this commit

- `style-check --kind commit-msg --repo QubesOS/qubes-core-admin-linux`: 0 failures, 1 warning (S11 on the option
  name `--just-print-progress`).
- `style-check --kind shape --base origin/main`: 0 failures; WARN same-stmt `FormatedLine(self.qube.name, S, line)`,
  3 places on main and 3 on the head (the commit adds none).
- CI jobs in the GitLab CI image: black, pylint 10.00/10, mypy clean; `run-tests.sh` 47 passed (main 45); the new
  test fails on main's code in both cases.
- Live run on bare-metal Qubes OS 4.3.2 (main, this commit, main again): the proof folder's README.
- Council: see `council_record` in the queue item; the last round is a shape round on this tree.
