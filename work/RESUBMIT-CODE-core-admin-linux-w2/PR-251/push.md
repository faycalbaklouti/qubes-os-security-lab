# push.md: QubesOS/qubes-core-admin-linux#251 (message-only revision)

1. Re-read QubesOS/qubes-core-admin-linux#251. The head must still be `f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f`, with no review or comment by a person (last read: GITHUB-SNAPSHOT of 15 Dec 13:08 UTC). If anything changed, hold the item.
2. Fetch the bundle into a checkout that has upstream `a2ff2c3b286439df7f7efa8808dfd749f6ce86a0` (the bundle's prerequisite): `git fetch <lane dir>/PR-251/qubes-core-admin-linux-251-v2.bundle fix/pciback-repeated-hide-pci`. Check `git rev-parse FETCH_HEAD` = `32b4331d3cd335009c380bfabf2c35f0bd880c4b` and `git rev-parse FETCH_HEAD^{tree}` = `5ba87bf29a6b247b952da9ad8ce27f3449c25af9` (the tree of the PR head and of the shape round).
3. Sign the commit with C639016166787AC6 (`git commit --amend --no-edit -S...` on that commit). Check again: tree `5ba87bf2...`, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no `Co-authored-by` line in `git log -1 --format=%B`.
4. Force-push with a lease on the old head: `git push --force-with-lease=fix/pciback-repeated-hide-pci:f2ca1b27a3ac0fc81cef2266375e9ea35d37e54f <fork remote> HEAD:fix/pciback-repeated-hide-pci`. Don't rebase, even if main moved.
5. Publish `proof-for-publish/QubesOS__qubes-core-admin-linux__251-nohostonly/` and use its permalink where FACTS.md says PROOF_URL.
6. Have the prose step write the PR body again from FACTS.md, run `style-check --kind pr-body --repo QubesOS/qubes-core-admin-linux --title "dracut: honour repeated rd.qubes.hide_pci options [bug:mid]"`, and edit the body once in place. The title doesn't change.
7. Post no reply: nobody asked for the change.
