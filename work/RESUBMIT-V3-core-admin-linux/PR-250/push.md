# Push plan for QubesOS/qubes-core-admin-linux#250

- PR head seen: c8d37420d5a801efe305394182af142cb7da33c7 (branch `vmupdate-progress-values`, base `main`), no reviews,
  only the codecov bot comment. If the head moved, stop and return the item.
- Bundle: `qubes-core-admin-linux-250-progress.bundle` (prerequisite: main 3cddca7df6b8, head 756308e69f0d on
  refs/heads/vmupdate-progress-values).
- Shape-reviewed tree: 336b6cd93c05e00f6420508ae95fae01eddbda60 (council RESUBMIT-V3-core-admin-linux-PR-250 round 3,
  verdict ship). Fix commit tree: 53f6a748f5c77d2f12e91883bc62b691dd5da693.
- Steps: fetch the bundle; sign both commits (author and committer stay
  `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailers); check that
  `git rev-parse HEAD^{tree}` is still 336b6cd9 and `HEAD~1^{tree}` is 53f6a748; force-push with lease to
  `vmupdate-progress-values` against c8d37420; then replace the body with body.md and the title with title.txt.
- No reply: nobody asked for the change.
- The branch goes from 2 commits (177+/54-, 4 files) to 2 commits (49+/9-, 2 files): commit 2 of the old head
  ("print only the progress bar that changed") leaves the PR.
