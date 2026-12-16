# Push instructions for the judge: QubesOS/qubes-core-agent-linux#711

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-agent-linux-2/PR-711/qubes-core-agent-linux-711.bundle`, ref `refs/heads/fix/setup-dnat-to-ns-flush-conntrack`, sha256 `df7e2dda1400be7c3043b95798d250b8ae2c8111996e62f29d4746a2ce73807d`, prerequisite `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (main) |
| Final commit (unsigned) | `d11c2deca33cfbec0465e884804821bc02215f69` |
| Tree, as reviewed in the last shape round | `326210b1f00e0d154cb0dccb7fa69bab8de226b1` |
| PR head this replaces | `672cdac443d76a347c41843c3ffa6008fd7ebdba` |
| Commits | 1, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against main | 1 file changed, 11 insertions(+), 1 deletion(-) (the PR head: 3 files changed, 263 insertions(+), 2 deletions(-)) |

## Steps

1. Re-read the PR. Expected: open, head still `672cdac443d7`, no review and no comment by a person (hourly snapshot of
   06:16 UTC on 16 Dec: bots only). If a person has written since, stop and return the item to this lane.
2. `git fetch <bundle> fix/setup-dnat-to-ns-flush-conntrack`, check out `FETCH_HEAD`, compare `git rev-parse HEAD^{tree}` with the tree above and
   the identity of every commit.
3. Sign every commit with C639016166787AC6 without changing a tree (for two commits: `git rebase --exec 'git commit
   --amend --no-edit -S' main`). The final tree must equal the one above.
4. `git push --force-with-lease=fix/setup-dnat-to-ns-flush-conntrack:672cdac443d76a347c41843c3ffa6008fd7ebdba <fork> HEAD:fix/setup-dnat-to-ns-flush-conntrack`.
5. Publish the proof folder named in the queue item and replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-agent-linux__711-dns-conntrack/README.md in `body.md` with its permalink, then edit
   the PR body to `body.md` and the title to `title.txt`. No comment on the PR.
