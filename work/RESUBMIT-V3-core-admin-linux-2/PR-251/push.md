# push.md: QubesOS/qubes-core-admin-linux#251 (pr-revision: same tree, new commit message)

1. Re-read QubesOS/qubes-core-admin-linux#251. The head must still be `f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f`, with no comment or review by anyone else (last read: GITHUB-SNAPSHOT of 2026-12-16T03:03:15Z, which had none). Otherwise hold the item.
2. Fetch the bundle into a checkout that has upstream `a2ff2c3b286439df7f7efa8808dfd749f6ce86a0` (its only prerequisite): `git fetch /srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-core-admin-linux-2/PR-251/qubes-core-admin-linux-251-v3.bundle fix/pciback-repeated-hide-pci`. Check `git rev-parse FETCH_HEAD` = `d6baf43a8091940f71b701452f4d2595e97720b6` and `git rev-parse FETCH_HEAD^{tree}` = `5ba87bf29a6b247b952da9ad8ce27f3449c25af9` (the tree of the PR head and of the shape round).
3. Sign the one commit (C639016166787AC6), keeping the message bytes. Check again: tree `5ba87bf2...`, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailer in `git log -1 --format=%B`.
4. Force-push with a lease on the old head, without a rebase: `git push --force-with-lease=fix/pciback-repeated-hide-pci:f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f <fork> HEAD:fix/pciback-repeated-hide-pci`. The PR's diff on GitHub doesn't change; only the commit message does.
5. Publish `proof-for-publish/QubesOS__qubes-core-admin-linux__251-repeated-hide-pci/` and replace https://github.com/faycalbaklouti/qubes-os-security-lab/blob/61aa6da4aa5c57b695e0168d3112fdc62a48f2a3/proofs/QubesOS__qubes-core-admin-linux__251-repeated-hide-pci/README.md in body.md with its README permalink.
6. Replace the PR body with body.md. The title doesn't change.
7. No reply: nobody asked for the change.
