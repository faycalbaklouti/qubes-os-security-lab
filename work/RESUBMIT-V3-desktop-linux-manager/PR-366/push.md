# Push instructions for QubesOS/qubes-desktop-linux-manager#366

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-desktop-linux-manager). For the judge; the lane has no credentials and pushed nothing.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/366 |
| Head branch | `fix/qui-devices-escape-markup` in `faycalbaklouti/qubes-desktop-linux-manager` |
| Head seen on GitHub | cc17bfb885d1fb502e3db5777252b96b96764405 (GitHub snapshot of 2026-12-16T06:16:18Z and anonymous ls-remote 06:5x UTC) |
| Bundle | `qubes-desktop-linux-manager-366.bundle`, sha256 9f32aa1b104331e78f271abea44652a26d6f335e80bbbc713bbfd07390a6cb36, ref `refs/heads/rv3/366` = 4caa616fad08c8272d50d80344916ee0a34649ed (unsigned) |
| Prerequisite | upstream `main` 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2 |
| Commits | 1. qui-devices: escape device names before Pango markup (fix) 2. qui-devices: test device names with markup characters (test) |
| Tree of the shape round | f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Title | unchanged: `qui-devices: escape device names before Pango markup [bug:low]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person commented or reviewed after 2026-12-16T06:16Z, stop and follow their word. No reply goes with this revision (nobody asked for the change).
2. In a clone of `faycalbaklouti/qubes-desktop-linux-manager` that has upstream `main`:

   ```
   git bundle verify qubes-desktop-linux-manager-366.bundle
   git fetch qubes-desktop-linux-manager-366.bundle refs/heads/rv3/366
   git checkout -B fix/qui-devices-escape-markup FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4
   git log --format='%an <%ae> %cn <%ce> %s' origin/main..HEAD
   ```

3. Sign both commits without changing them (`git rebase --exec 'git commit --amend --no-edit -S' origin/main`), then check the tree again: it must still be f3968f9ab14bf6b96a60312f0a74f7bc69cdfdb4.
4. Push once: `git push --force-with-lease=fix/qui-devices-escape-markup:cc17bfb885d1fb502e3db5777252b96b96764405 origin HEAD:fix/qui-devices-escape-markup`
5. Publish `proof-for-publish/QubesOS__qubes-desktop-linux-manager__366-r3/` and put its README permalink where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-desktop-linux-manager__366-r3/README.md.
6. Replace the body with body.md.
