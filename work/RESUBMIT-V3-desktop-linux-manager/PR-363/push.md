# Push instructions for QubesOS/qubes-desktop-linux-manager#363

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-desktop-linux-manager). For the judge; the lane has no credentials and pushed nothing.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/363 |
| Head branch | `qui-updater-finite-progress` in `faycalbaklouti/qubes-desktop-linux-manager` |
| Head seen on GitHub | 931a8ba17616646051eb33081428aed325c6f90d (GitHub snapshot of 2026-12-16T06:16:18Z and anonymous ls-remote 06:5x UTC) |
| Bundle | `qubes-desktop-linux-manager-363.bundle`, sha256 becbd2038148d3814adde36225796b1df68a3b54d392f9314909af2f0782f57b, ref `refs/heads/rv3/363` = bbe28c24d35fe3e30f52ea3f1146d1eb13ce44bd (unsigned) |
| Prerequisite | upstream `main` 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2 |
| Commits | 1. updater: ignore infinite progress values (fix) 2. updater: test progress lines after an infinite value (test) |
| Tree of the shape round | f97668588633a3800c426f279ca6a8b58eba5f47 |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Title | new: `updater: ignore infinite progress values [bug:low]` (title.txt); old: `qui-updater: ignore progress values that are not finite [bug:low]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person commented or reviewed after 2026-12-16T06:16Z, stop and follow their word. No reply goes with this revision (nobody asked for the change).
2. In a clone of `faycalbaklouti/qubes-desktop-linux-manager` that has upstream `main`:

   ```
   git bundle verify qubes-desktop-linux-manager-363.bundle
   git fetch qubes-desktop-linux-manager-363.bundle refs/heads/rv3/363
   git checkout -B qui-updater-finite-progress FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print f97668588633a3800c426f279ca6a8b58eba5f47
   git log --format='%an <%ae> %cn <%ce> %s' origin/main..HEAD
   ```

3. Sign both commits without changing them (`git rebase --exec 'git commit --amend --no-edit -S' origin/main`), then check the tree again: it must still be f97668588633a3800c426f279ca6a8b58eba5f47.
4. Push once: `git push --force-with-lease=qui-updater-finite-progress:931a8ba17616646051eb33081428aed325c6f90d origin HEAD:qui-updater-finite-progress`
5. Publish `proof-for-publish/QubesOS__qubes-desktop-linux-manager__363-r3/` and put its README permalink where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6caa564d77bf14f7cb45c81da1304b95843b1937/proofs/QubesOS__qubes-desktop-linux-manager__363-r3/README.md.
6. Replace the body with body.md and set the title from title.txt.
