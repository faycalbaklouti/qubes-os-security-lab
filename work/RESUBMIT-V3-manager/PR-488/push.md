# Push for QubesOS/qubes-manager#488 (pr-keep: closed PR, apply only after a reopen)

- Fork branch: faycalbaklouti/qubes-manager `fix/escape-rich-text-qube-strings`; base `main` 55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b.
- PR head seen: 0c8d0eab9117e0d87ecb4b85d0bfd840ff334970.
- Bundle: /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager/PR-488/qubes-manager-488-v3.bundle, sha256 ede7bb4664905c9fa9be3750a16d443dad1d5647ca634402dd273a054e6fc12e; its one head `refs/heads/fix/escape-rich-text-qube-strings` = f91a9e80180bb95b4e3b355f3bbcb04e5c5b2f0c.
- Tree after signing (must stay): 7373e7247d0015fd3c6944c898d9a2a1a139b81d (2 commits: fix, tests).
- Commits: author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no trailers.

Do not push while the PR is closed: GitHub refuses to reopen a PR whose branch was force-pushed after closing. If the maintainer reopens it, apply the steps below.

1. `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-manager/PR-488/qubes-manager-488-v3.bundle refs/heads/fix/escape-rich-text-qube-strings:refs/heads/rv3-488`
2. Sign each commit with C639016166787AC6 without changing the tree, then check `git rev-parse rv3-488^{tree}` = 7373e7247d0015fd3c6944c898d9a2a1a139b81d.
3. `git push --force-with-lease=refs/heads/fix/escape-rich-text-qube-strings:0c8d0eab9117e0d87ecb4b85d0bfd840ff334970 <fork> rv3-488:refs/heads/fix/escape-rich-text-qube-strings`
4. Publish proof-for-publish/QubesOS__qubes-manager__488-v3/ and replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/0937986807d91d34a0abb2033353fe30b7af645d/proofs/QubesOS__qubes-manager__488-v3/README.md in PR-488/body.md with its README permalink; then set the PR body to PR-488/body.md.

