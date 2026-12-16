# Push instructions for the judge: QubesOS/qubes-core-agent-linux#710

| | |
|---|---|
| Bundle | `/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-agent-linux-2/PR-710/qubes-core-agent-linux-710.bundle`, ref `refs/heads/fix/qubes-iptables-ipv6-disabled-check`, sha256 `719504f030e14e6a5755c568eae470ac95d4b4ffdac07701b9c7b1d08f96c29e`, prerequisite `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (main) |
| Final commit (unsigned) | `2e8752280a5088c3a7a85b73584fe22b3040e722` |
| Tree, as reviewed in the last shape round | `a0eb07b6e88ffcc57c2c65f4ddf2a9837129908c` |
| PR head this replaces | `a70960a736e6075a7d68b403f7b5475069bf4708` |
| Commits | 2, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailers |
| Diff against main | 5 files changed, 63 insertions(+), 1 deletion(-) (the PR head: 5 files changed, 129 insertions(+), 1 deletion(-)) |

## Steps

1. Re-read the PR. Expected: open, head still `a70960a736e6`, no review and no comment by a person (hourly snapshot of
   06:16 UTC on 16 Dec: bots only). If a person has written since, stop and return the item to this lane.
2. `git fetch <bundle> fix/qubes-iptables-ipv6-disabled-check`, check out `FETCH_HEAD`, compare `git rev-parse HEAD^{tree}` with the tree above and
   the identity of every commit.
3. Sign every commit with C639016166787AC6 without changing a tree (for two commits: `git rebase --exec 'git commit
   --amend --no-edit -S' main`). The final tree must equal the one above.
4. `git push --force-with-lease=fix/qubes-iptables-ipv6-disabled-check:a70960a736e6075a7d68b403f7b5475069bf4708 <fork> HEAD:fix/qubes-iptables-ipv6-disabled-check`.
5. Publish the proof folder named in the queue item and replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/3bb808c68067cdd811906d46602e54638730b87a/proofs/QubesOS__qubes-core-agent-linux__710-v3/README.md in `body.md` with its permalink, then edit
   the PR body to `body.md`. No comment on the PR.
