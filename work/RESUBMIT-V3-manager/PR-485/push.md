# Push for QubesOS/qubes-manager#485 (pr-revision)

- Fork branch: faycalbaklouti/qubes-manager `fix/10996-clear-threads`; base `main` 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b.
- PR head seen: 1ad8f72cc02a13fc0f5e40ba0338208c9dccc01c.
- Bundle: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager/PR-485/qubes-manager-485-v3.bundle, sha256 7cf863ef41ad7aa83e038415213917210873faa003380851fecd934195e7afe0; its one head `refs/heads/fix/10996-clear-threads` = 507d7797323a4ba9ae84ef17436bfcee19fcd2e6.
- Tree after signing (must stay): 8c730e3f8af4bee4dfa0c0834a099cf25fc90270 (2 commits: fix, tests).
- Commits: author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no trailers.

Steps:

1. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager/PR-485/qubes-manager-485-v3.bundle refs/heads/fix/10996-clear-threads:refs/heads/rv3-485`
2. Sign each commit with C639016166787AC6 without changing the tree, then check `git rev-parse rv3-485^{tree}` = 8c730e3f8af4bee4dfa0c0834a099cf25fc90270.
3. `git push --force-with-lease=refs/heads/fix/10996-clear-threads:1ad8f72cc02a13fc0f5e40ba0338208c9dccc01c <fork> rv3-485:refs/heads/fix/10996-clear-threads`
4. Publish proof-for-publish/QubesOS__qubes-manager__485-v3/ and replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-manager__485-v3/README.md in PR-485/body.md with its README permalink; then set the PR body to PR-485/body.md.

