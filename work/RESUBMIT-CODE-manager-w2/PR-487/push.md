# push.md: QubesOS/qubes-manager#487 (pr-revision)

One commit replaces the PR head. It keeps the fix of the head (the stored choice is shown and can be cleared) and keeps that choice with the device of each assignment instead of its port, with three tests and a new commit message.

| | |
|---|---|
| PR | https://github.com/QubesOS/qubes-manager/pull/487 |
| head branch | `fix/settings-no-strict-reset-5554` (our fork) |
| base | `main`, `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b` |
| replaces | `54f38f00efae626371c39906ca128df7223b0935` (tree `262ec9fa57727fe558322bf978fa01717708c048`), signed, on the PR since 14 Dec |
| new commit | `ee251b691b84c19c59c7898e1ba512226c352c61`, unsigned, author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, no trailer |
| tree | `fa54bf8d4e0fed507bda2c6a73bc41e9baa63f27`, the tree of the clean shape round (`SHAPE_ROUND_TREE_FILE`) |
| bundle | `qubes-manager-487-revision.bundle`: this one commit on `refs/heads/fix/settings-no-strict-reset-5554`, prerequisite `55a87fe`, sha256 `49f5a2173be67ecaa7ea304c3c4c01da2b9b04d8d6f741080d2e1b0531d2a80a` (`logs/bundle-verify.txt`) |

Steps for the judge:

1. Check that nothing moved: `git ls-remote https://github.com/QubesOS/qubes-manager refs/pull/487/head` still gives `54f38f00efae626371c39906ca128df7223b0935`, `refs/heads/main` still gives `55a87fe7ae5d91a0c8fa263dd2f06791cd19e06b`, and nobody has commented on or reviewed the PR since 14 Dec (the snapshot of 15 Dec 13:08 UTC has only Codecov).
2. `git fetch <bundle> refs/heads/fix/settings-no-strict-reset-5554`, sign the commit with C639016166787AC6 without changing its tree (`git commit --amend --no-edit -S` on a checkout of it, author and date kept), and check `git rev-parse HEAD^{tree}` = `fa54bf8d4e0fed507bda2c6a73bc41e9baa63f27` and the author line.
3. Push it to the fork with `git push --force-with-lease=fix/settings-no-strict-reset-5554:54f38f00efae626371c39906ca128df7223b0935 <fork> HEAD:fix/settings-no-strict-reset-5554`.
4. Publish `proof-for-publish/QubesOS__qubes-manager__487-revision/` (PNG captures through Git LFS) and put its README permalink where FACTS.md says PROOF_URL.
5. Have the prose step write the body again from FACTS.md (regenerate, don't append), run D6 and `style-check --kind pr-body --repo QubesOS/qubes-manager --title "settings: show and clear the PCI no-strict-reset option [bug:low]"` on it, keep the title, and edit the body in place once.

No reply is owed: nobody asked for a change, so the queue item has no reply_file.
