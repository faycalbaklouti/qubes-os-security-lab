# Push instructions for QubesOS/qubes-desktop-linux-manager#365

Written 16 Dec 2026 by Claude Opus 5.5 (lane RESUBMIT-V3-desktop-linux-manager). For the judge; the lane has no credentials and pushed nothing.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-desktop-linux-manager/pull/365 |
| Head branch | `fix/gtk-utils-clipboard-metadata` in `faycalbaklouti/qubes-desktop-linux-manager` |
| Head seen on GitHub | ce1a405d0f540e26cdafb3f8858e6a20c418fc82 (GitHub snapshot of 2026-12-16T06:16:18Z and anonymous ls-remote 06:5x UTC) |
| Bundle | `qubes-desktop-linux-manager-365.bundle`, sha256 e54185b7eb8e6671b6e0c6da550c24e50e9ca4b83df076bca9531939aa5d90e7, ref `refs/heads/rv3/365` = 4528f2ad519d35455afc5ac24cf7264573e197fa (unsigned) |
| Prerequisite | upstream `main` 364dc8a94d3d22c4073ce9b1b4dc08d3e1d7e9f2 |
| Commits | 1. Record dom0 text copies in the global clipboard metadata (fix) 2. Test the clipboard metadata of a dom0 text copy (test) |
| Tree of the shape round | c99c7c8faf1c623a332c8de0ae0a842b478da6ec |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Title | new: `Record dom0 text copies in the global clipboard metadata [bug:mid]` (title.txt); old: `gtk_utils: enforce size limit and write clipboard metadata on dom0 copy [bug:mid]` |

## Steps

1. Read the PR again (body, comments, reviews, head). If a person commented or reviewed after 2026-12-16T06:16Z, stop and follow their word. No reply goes with this revision (nobody asked for the change).
2. In a clone of `faycalbaklouti/qubes-desktop-linux-manager` that has upstream `main`:

   ```
   git bundle verify qubes-desktop-linux-manager-365.bundle
   git fetch qubes-desktop-linux-manager-365.bundle refs/heads/rv3/365
   git checkout -B fix/gtk-utils-clipboard-metadata FETCH_HEAD
   git rev-parse HEAD^{tree}        # must print c99c7c8faf1c623a332c8de0ae0a842b478da6ec
   git log --format='%an <%ae> %cn <%ce> %s' origin/main..HEAD
   ```

3. Sign both commits without changing them (`git rebase --exec 'git commit --amend --no-edit -S' origin/main`), then check the tree again: it must still be c99c7c8faf1c623a332c8de0ae0a842b478da6ec.
4. Push once: `git push --force-with-lease=fix/gtk-utils-clipboard-metadata:ce1a405d0f540e26cdafb3f8858e6a20c418fc82 origin HEAD:fix/gtk-utils-clipboard-metadata`
5. Publish `proof-for-publish/QubesOS__qubes-desktop-linux-manager__365-r2/` and put its README permalink where body.md says https://github.com/faycalbaklouti/qubes-os-security-lab/blob/6caa564d77bf14f7cb45c81da1304b95843b1937/proofs/QubesOS__qubes-desktop-linux-manager__365-r2/README.md.
6. Replace the body with body.md and set the title from title.txt.
