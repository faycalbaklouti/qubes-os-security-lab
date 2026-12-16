# Push for QubesOS/qubes-manager#484 (pr-revision)

- Fork branch: faycalbaklouti/qubes-manager `fix/dom0-clipboard-limits-and-metadata`; base `main` 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b.
- PR head seen: 4d4202a404c1db917e308669c5e1c5d368eff2c7.
- Bundle: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager/PR-484/qubes-manager-484-v3.bundle, sha256 1434fe7b53ab7cc651e4d9f7f3156847b1bda07920ffaa72811f13ba80e7edea; its one head `refs/heads/fix/dom0-clipboard-limits-and-metadata` = 052a34fd2c94b587df7e5b8dca8e18ceae16bb46.
- Tree after signing (must stay): 88d847664607b471920300ddf44e0315f9fc0f20 (3 commits: size limit, metadata, tests).
- Commits: author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no trailers.

Steps:

1. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager/PR-484/qubes-manager-484-v3.bundle refs/heads/fix/dom0-clipboard-limits-and-metadata:refs/heads/rv3-484`
2. Sign each commit with C639016166787AC6 without changing the tree, then check `git rev-parse rv3-484^{tree}` = 88d847664607b471920300ddf44e0315f9fc0f20.
3. `git push --force-with-lease=refs/heads/fix/dom0-clipboard-limits-and-metadata:4d4202a404c1db917e308669c5e1c5d368eff2c7 <fork> rv3-484:refs/heads/fix/dom0-clipboard-limits-and-metadata`
4. Publish proof-for-publish/QubesOS__qubes-manager__484-v3/ and replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-manager__484-v3/README.md in PR-484/body.md with its README permalink and 0937986807d91d34a0abb2033353fe30b7af645d in the two image links with the tracker commit that publishes it; then set the PR body to PR-484/body.md.
5. Post PR-484/reply.txt as a top-level comment after the push.
