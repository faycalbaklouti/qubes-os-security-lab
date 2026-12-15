# QubesOS/qubes-core-admin#1017: push

One commit replaces the PR's commit, with one force-push.

- Bundle: `qubes-core-admin-1017-revision.bundle`, branch `fix/feature-check-unknown-options`. It needs
  `main` 54618967 in the receiving repository.
- Commit `fa0f748860ffa49f32a50c248c793d26fbaaf20a`, tree `f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415`. This is
  the tree of the shape round (council RCW2B-1017 round 3). Author and committer are
  `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The commit is unsigned and has no
  co-author trailer.
- PR head today: `fc22566c79dda2d4b018a840ba1472f38733bf3f` on `faycalbaklouti/qubes-core-admin`, branch
  `fix/feature-check-unknown-options`, base `main`.

Commands, in a clone of the fork that has upstream `main`:

    git fetch <bundle> fix/feature-check-unknown-options
    git rev-parse FETCH_HEAD            # fa0f748860ffa49f32a50c248c793d26fbaaf20a
    git rev-parse 'FETCH_HEAD^{tree}'   # f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415
    git checkout -B fix/feature-check-unknown-options FETCH_HEAD
    git commit --amend --no-edit -S     # sign with C639016166787AC6
    git rev-parse 'HEAD^{tree}'         # must still be f2dd29ee47c9d58b83cb3c1a2d1b3641d6c2f415
    git push --force-with-lease=fix/feature-check-unknown-options:fc22566c79dda2d4b018a840ba1472f38733bf3f \
        <fork> HEAD:fix/feature-check-unknown-options

Before the push, read the PR again: the head must still be `fc22566c` and there must be no review or comment
by a person. Any edit to the commit other than the signature needs a new shape round.

After the push:

1. Publish `proof-for-publish/QubesOS__qubes-core-admin__1017/`. It replaces the record of 12 Dec, which
   describes the old commit.
2. Have the PR text written again from FACTS.md by the prose step and edit the body in place once. The title
   becomes the commit subject plus the tag: "Reject unknown CheckWithTemplate options [bug:low]", unless the
   kind judge decides otherwise (FACTS.md, "Kind").
3. QubesOS/qubes-issues#11374 says 4.3 is affected. It isn't (FACTS.md, "Corrections").
