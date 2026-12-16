# Push instructions for the judge: QubesOS/qubes-core-agent-linux#707

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-agent-linux-2/PR-707/qubes-core-agent-linux-707.bundle`, ref `refs/heads/printer-applet-only-with-cups`, sha256 `725757269ff9c6e6cbdb56fb376d7bb8107e6715496d38fd6893ffbdfdf67aec`, prerequisite `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (main) |
| Final commit (unsigned) | `880380d0949c1d57b79823f2cdf97cb4d8530130` |
| Tree, as reviewed in the last shape round | `39816272757dabd302bc1fe5376970992f11b2a4` |
| PR head this replaces | `584cd3007b7d059bd4f973b4b7eed0bd27e5a354` |
| Commits | 2, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against main | 3 files changed, 42 insertions(+) (the PR head: 3 files changed, 67 insertions(+)) |

## Steps

1. Re-read the PR. Expected: open, head still `584cd3007b7d`, no review and no comment by a person (hourly snapshot of
   06:16 UTC on 16 Dec: bots only). If a person has written since, stop and return the item to this lane.
2. `git fetch <bundle> printer-applet-only-with-cups`, check out `FETCH_HEAD`, compare `git rev-parse HEAD^{tree}` with the tree above and
   the identity of every commit.
3. Sign every commit with C639016166787AC6 without changing a tree (for two commits: `git rebase --exec 'git commit
   --amend --no-edit -S' main`). The final tree must equal the one above.
4. `git push --force-with-lease=printer-applet-only-with-cups:584cd3007b7d059bd4f973b4b7eed0bd27e5a354 <fork> HEAD:printer-applet-only-with-cups`.
5. Publish the proof folder named in the queue item and replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-agent-linux__707-v3/README.md in `body.md` with its permalink, then edit
   the PR body to `body.md`. No comment on the PR.
