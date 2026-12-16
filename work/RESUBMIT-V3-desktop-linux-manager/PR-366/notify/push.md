# Push instructions for QubesOS/qubes-desktop-linux-manager#366 (notification escape added)

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-desktop-linux-manager). For the judge; the lane has no credentials and pushed nothing.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366 |
| Head branch | `fix/qui-devices-escape-markup` in `faycalbaklouti/qubes-desktop-linux-manager` |
| Head seen on GitHub | 810f446bb5e5b2e6ea9f5069b5a402fcb93d9bbf (GitHub snapshot of 2026-12-16T19:15:57Z and anonymous ls-remote at 20:0x UTC; the judge's signed push of this lane's earlier revision) |
| Bundle | `qubes-desktop-linux-manager-366n.bundle`, ref `refs/heads/rv3/366n` = HEAD_COMMIT (unsigned), on top of the signed 810f446 |
| Prerequisite | the PR head 810f446 (upstream `main` 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2 plus the two signed commits) |
| New commits | 3. qui-devices: escape device descriptions in notifications (fix) 4. qui-devices: test notification bodies with markup characters (test) |
| Tree of the shape round | TREE_HASH |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Title | unchanged: `qui-devices: escape device names before Pango markup [bug:low]` |

## Steps

1. Read the PR again (body, comments, reviews, head). The head must still be 810f446; if a person commented after marmarek's 19:59 UTC "It's okay to add it here", stop and follow their word.
2. In a clone of `faycalbaklouti/qubes-desktop-linux-manager` that has the PR head:

   ```
   git bundle verify qubes-desktop-linux-manager-366n.bundle
   git fetch qubes-desktop-linux-manager-366n.bundle refs/heads/rv3/366n
   git checkout -B fix/qui-devices-escape-markup FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print TREE_HASH
   git log --format='%H %G? %an <%ae> %cn <%ce> %s' 364dc8a94d3d..HEAD   # four commits; the first two are the signed 3e6e054 and 810f446
   ```

3. Sign the two new commits without changing them (`git rebase --exec 'git commit --amend --no-edit -S' 810f446bb5e5b2e6ea9f5069b5a402fcb93d9bbf`), then check the tree again: it must still be TREE_HASH. The two signed commits below stay as they are.
4. Push once, a fast-forward: `git push --force-with-lease=fix/qui-devices-escape-markup:810f446bb5e5b2e6ea9f5069b5a402fcb93d9bbf origin HEAD:fix/qui-devices-escape-markup`
5. Publish `proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r4/` and put its README permalink where body.md says PROOF_URL.
6. Replace the body with body.md. The title stays.
7. Post the comment of item RESUBMIT-V3-desktop-linux-manager-366-notify-comment (depends on this push).
