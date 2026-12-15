# QubesOS/qubes-core-admin#1016: push

One commit replaces the PR's two commits, with one force-push. Written by Claude Opus 5.5 on 15 Dec 2026 in a
writer-gate session; it replaces the version written at 03:31 UTC in an availability-fallback turn.

- Bundle: `qubes-core-admin-1016-revision.bundle`, branch `fix/getdate-timeout-and-singleflight`. It needs
  `main` 54618967 in the receiving repository.
- Commit `074da4904e891eb9ab31f242b1dc4789cdcc3574`, tree `8e99ab47c6b7a3ba9fb8089619dd075f93744a87`. This is
  the tree of the shape round (council RCW2B-1016 round 10, clean). Author and committer are
  `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The commit is unsigned and has no
  co-author trailer.
- PR head today: `d70e16bf6c64a1f7998ccf8fe920928e2cabef39` on `faycalbaklouti/qubes-core-admin`, branch
  `fix/getdate-timeout-and-singleflight`, base `main`, two commits (`b70dffeb`, `d70e16bf`).
- Upstream `main` is at fb2b66d8 (checked 15 Dec 12:09 UTC), five commits after 54618967. None of them
  touches the five files of the commit, and `git merge-tree --write-tree fb2b66d8` with the commit has no
  conflict. A rebase isn't needed.

Commands, in a clone of the fork that has upstream `main`:

    git fetch <bundle> fix/getdate-timeout-and-singleflight
    git rev-parse FETCH_HEAD            # 074da4904e891eb9ab31f242b1dc4789cdcc3574
    git rev-parse 'FETCH_HEAD^{tree}'   # 8e99ab47c6b7a3ba9fb8089619dd075f93744a87
    git checkout -B fix/getdate-timeout-and-singleflight FETCH_HEAD
    git commit --amend --no-edit -S     # sign with C639016166787AC6
    git rev-parse 'HEAD^{tree}'         # must still be 8e99ab47c6b7a3ba9fb8089619dd075f93744a87
    git push --force-with-lease=fix/getdate-timeout-and-singleflight:d70e16bf6c64a1f7998ccf8fe920928e2cabef39 \
        <fork> HEAD:fix/getdate-timeout-and-singleflight

Before the push, read the PR again: the head must still be `d70e16bf` and there must be no review or comment
by a person (on 15 Dec 12:09 UTC there was only the Codecov bot's comment, posted on 11 Dec and last edited
on 12 Dec). Any edit to the commit
other than the signature needs a new shape round.

After the push:

1. Publish `proof-for-publish/QubesOS__qubes-core-admin__1016/`. It replaces
   `proofs/QubesOS__qubes-core-admin__1016` of 12 Dec, which describes the lock version.
2. Have the PR text written again from FACTS.md by the prose step and edit the body in place once. The title
   becomes the commit subject plus the tag: "Stop waiting for a clockvm that never answers [bug:mid]", unless
   the priority judge sets another priority (FACTS.md, "State of the branch").
3. QubesOS/qubes-issues#11373 (ours) asks for a lock. Edit it once, in place, as FACTS.md "Corrections" says,
   with the same tag as the PR.
4. Log every public action with `log_action.sh`.
