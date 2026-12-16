# Push instructions for the judge: QubesOS/qubes-core-agent-linux#705

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-agent-linux-2/PR-705/qubes-core-agent-linux-705.bundle`, ref `refs/heads/fix/default-deny-forward`, sha256 `40bffa9c8cc7d56cf17dd9525bf780ae013ec37394aab05259ffe1454e0ebadc`, prerequisite `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (main) |
| Final commit (unsigned) | `f752f1b4fd96d7270adf502c896b048b48f8a812` |
| Tree, as reviewed in the last shape round | `9ffd21e4246d72d95de82e6e9f77e62d01372dad` |
| PR head this replaces | `64d6fd7d3c134fc6e35eb874ddad5a7198aa3a17` |
| Commits | 1, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against main | 3 files changed, 36 insertions(+), 2 deletions(-) (the PR head: 3 files changed, 76 insertions(+), 3 deletions(-)) |

## Steps

1. Re-read the PR. Expected: open, head still `64d6fd7d3c13`, no review and no comment by a person (hourly snapshot of
   06:16 UTC on 16 Dec: bots only). If a person has written since, stop and return the item to this lane.
2. `git fetch <bundle> fix/default-deny-forward`, check out `FETCH_HEAD`, compare `git rev-parse HEAD^{tree}` with the tree above and
   the identity of every commit.
3. Sign every commit with C639016166787AC6 without changing a tree (for two commits: `git rebase --exec 'git commit
   --amend --no-edit -S' main`). The final tree must equal the one above.
4. `git push --force-with-lease=fix/default-deny-forward:64d6fd7d3c134fc6e35eb874ddad5a7198aa3a17 <fork> HEAD:fix/default-deny-forward`.
5. Publish the proof folder named in the queue item and replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-agent-linux__705-v3/README.md in `body.md` with its permalink, then edit
   the PR body to `body.md`. No comment on the PR.
