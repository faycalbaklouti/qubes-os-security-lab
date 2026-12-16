# Push for QubesOS/qubes-manager#486 (pr-revision)

- Fork branch: faycalbaklouti/qubes-manager `fix/10433-name-dot`; base `main` 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b.
- PR head seen: 5dde992eb9dec686c8a3a5a3f0c3492fa3dd0ac2.
- Bundle: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager/PR-486/qubes-manager-486-v3.bundle, sha256 92b8377f7ae051f3641eacebe5a135699cc79efde73568b79a771f0c78449fcd; its one head `refs/heads/fix/10433-name-dot` = 2df80035a0f3ac6a61a3ff83612d0f7e793c21ed.
- Tree after signing (must stay): 41c8d2aa8478ff8dd69b3d06f559c151795dce31 (2 commits: fix, tests).
- Commits: author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no trailers.

Steps:

1. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager/PR-486/qubes-manager-486-v3.bundle refs/heads/fix/10433-name-dot:refs/heads/rv3-486`
2. Sign each commit with C639016166787AC6 without changing the tree, then check `git rev-parse rv3-486^{tree}` = 41c8d2aa8478ff8dd69b3d06f559c151795dce31.
3. `git push --force-with-lease=refs/heads/fix/10433-name-dot:5dde992eb9dec686c8a3a5a3f0c3492fa3dd0ac2 <fork> rv3-486:refs/heads/fix/10433-name-dot`
4. Publish proof-for-publish/QubesOS__qubes-manager__486-v3/ and replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-manager__486-v3/README.md in PR-486/body.md with its README permalink; then set the PR body to PR-486/body.md.

