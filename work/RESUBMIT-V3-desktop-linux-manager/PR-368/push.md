# Push instructions for QubesOS/qubes-desktop-linux-manager#368

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-desktop-linux-manager). For the judge; the lane has no credentials and pushed nothing.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/368 |
| Head branch | `fix/updater-selection-details` in `faycalbaklouti/qubes-desktop-linux-manager` |
| Head seen on GitHub | 2818fba1928b2828a81af8d51883146758c58422 (GitHub snapshot of 2026-12-16T06:16:18Z and anonymous ls-remote 06:5x UTC) |
| Bundle | `qubes-desktop-linux-manager-368.bundle`, sha256 952dac6f7984007aa5f04cdb0fb00bcc640b706f9fabcb0ac5fb9d9bc78fdf89, ref `refs/heads/rv3/368` = c9e13724101098d9cfc3316918bee0b013f1e816 (unsigned) |
| Prerequisite | upstream `main` 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2 |
| Commits | 1. updater: refresh details pane on selection changes (fix) 2. updater: test which qube the details pane shows (test) |
| Tree of the shape round | 7774fe9a31859ad8cb4fdb075fe4d75d7ea302b1 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Title | new: `updater: refresh details pane on selection changes [bug:low]` (title.txt); old: `qui-updater: refresh details pane on selection changes [bug:low]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person commented or reviewed after 2026-12-16T06:16Z, stop and follow their word. No reply goes with this revision (nobody asked for the change).
2. In a clone of `faycalbaklouti/qubes-desktop-linux-manager` that has upstream `main`:

   ```
   git bundle verify qubes-desktop-linux-manager-368.bundle
   git fetch qubes-desktop-linux-manager-368.bundle refs/heads/rv3/368
   git checkout -B fix/updater-selection-details FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print 7774fe9a31859ad8cb4fdb075fe4d75d7ea302b1
   git log --format='%an <%ae> %cn <%ce> %s' origin/main..HEAD
   ```

3. Sign both commits without changing them (`git rebase --exec 'git commit --amend --no-edit -S' origin/main`), then check the tree again: it must still be 7774fe9a31859ad8cb4fdb075fe4d75d7ea302b1.
4. Push once: `git push --force-with-lease=fix/updater-selection-details:2818fba1928b2828a81af8d51883146758c58422 origin HEAD:fix/updater-selection-details`
5. Publish `proof-for-publish/QubesOS__qubes-desktop-linux-manager__368-r2/` and put its README permalink where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-desktop-linux-manager__368-r2/README.md.
6. Replace the body with body.md and set the title from title.txt.
