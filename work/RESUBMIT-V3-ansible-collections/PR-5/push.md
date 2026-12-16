# push.md: QubesOS/qubes-ansible-collections#5 (commit split, same tree)

The revision replaces the one commit of the PR with two commits whose final tree is the tree of the current head. The diff that GitHub shows doesn't change; the commits and the body do. Nobody has reviewed or commented on the PR, so no reply goes with it.

1. Re-read https://github.com/QubesOS/qubes-ansible-collections/pull/5. Its head must still be `9bd6c82d31e23dd2d8e04601aaca0b8489d70cc2` on `faycalbaklouti/qubes-ansible-collections` branch `fix/split-gpg-import-ask`, with no review or comment by a person, and `QubesOS/qubes-ansible-collections` `main` must still be `71aa2456e23875fcb8353af684811cb7d800d214` (last checked with `git ls-remote` at 2026-12-16T04:18Z). If anything changed, hold the item.
2. In a checkout that has upstream `71aa2456` (the bundle's prerequisite): `git fetch <lane dir>/PR-5/qubes-ansible-collections-5.bundle fix/split-gpg-import-ask:review/pr-5`. Check:
   - `git rev-parse review/pr-5` = `79c25d9e1f53704428e658499d5f85278e2fc46d`
   - `git rev-parse 'review/pr-5^{tree}'` = `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187` (the tree of the shape round, and the tree of the current head `9bd6c82`)
   - `git rev-parse 'review/pr-5~1^{tree}'` = `76ed08b2161208c6e0294978aa641dadf869e198` (the fix commit)
   - `git rev-parse review/pr-5~2` = `71aa2456e23875fcb8353af684811cb7d800d214`
   - `git diff 9bd6c82d31e23dd2d8e04601aaca0b8489d70cc2 review/pr-5` prints nothing.
3. Sign both commits with C639016166787AC6, the key that signed the current head `9bd6c82`, changing nothing else: `git checkout review/pr-5 && git rebase --exec 'git commit --amend --no-edit -n -S' 71aa2456e23875fcb8353af684811cb7d800d214`. Check again: `HEAD^{tree}` = `0713fb8ded7dcd3d1aaf5f534dbd89fe3546a187`, `HEAD~1^{tree}` = `76ed08b2161208c6e0294978aa641dadf869e198`, author and committer of both commits `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, and no trailer in `git log --format=%B -n 2`.
4. Force-push with a lease on the old head: `git push --force-with-lease=fix/split-gpg-import-ask:9bd6c82d31e23dd2d8e04601aaca0b8489d70cc2 <fork remote> HEAD:fix/split-gpg-import-ask`. Don't rebase onto a newer `main`.
5. Publish `proof-for-publish/QubesOS__qubes-ansible-collections__5-rev/` as `proofs/QubesOS__qubes-ansible-collections__5-rev/` in the tracker. Leave `proofs/QubesOS__qubes-ansible-collections__split-gpg-import-prompt/` as it is: the new README and the body link its logs and its screenshot at tracker commit `85ba428b`. Put the new README permalink where `body.md` says `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/7575c11810a49c94776e5bad48d32c509cc9f20f/proofs/QubesOS__qubes-ansible-collections__5-rev/README.md`.
6. Keep the title `split_gpg: ask before a client imports keys into the vault [sec:low]` (unchanged; no title file). Replace the body in place with `body.md` (one edit). Run `style-check --kind pr-body --repo QubesOS/qubes-ansible-collections --title "<title>" body.md` on the text with the permalink in it.
7. Post no reply: nobody asked for the change.
