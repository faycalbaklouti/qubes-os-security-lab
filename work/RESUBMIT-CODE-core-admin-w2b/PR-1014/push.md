# QubesOS/qubes-core-admin#1014: push

One commit replaces the PR's commit, with one force-push.

- Bundle: `qubes-core-admin-1014-revision.bundle`, branch `fix/dispvm-sync-audiovm-guivm-tags`. It needs
  `main` 54618967 in the receiving repository.
- Commit `cd7808edd23591d342de2ca208d856d4c64628fe`, tree `6481b6cfc5c12111088e94703c57c7fae01bc475`. This is
  the tree of the shape round (council RCW2B-1014 round 4). Author and committer are
  `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The commit is unsigned and has no
  co-author trailer.
- PR head today: `2e89e6fd39d43f5c2b0946dc061078a65109c60f` on `faycalbaklouti/qubes-core-admin`, branch
  `fix/dispvm-sync-audiovm-guivm-tags`, base `main`.

Commands, in a clone of the fork that has upstream `main`:

    git fetch <bundle> fix/dispvm-sync-audiovm-guivm-tags
    git rev-parse FETCH_HEAD            # cd7808edd23591d342de2ca208d856d4c64628fe
    git rev-parse 'FETCH_HEAD^{tree}'   # 6481b6cfc5c12111088e94703c57c7fae01bc475
    git checkout -B fix/dispvm-sync-audiovm-guivm-tags FETCH_HEAD
    git commit --amend --no-edit -S     # sign with C639016166787AC6
    git rev-parse 'HEAD^{tree}'         # must still be 6481b6cfc5c12111088e94703c57c7fae01bc475
    git push --force-with-lease=fix/dispvm-sync-audiovm-guivm-tags:2e89e6fd39d43f5c2b0946dc061078a65109c60f \
        <fork> HEAD:fix/dispvm-sync-audiovm-guivm-tags

Before the push, read the PR again: the head must still be `2e89e6fd` and there must be no review or comment
by a person. Any edit to the commit other than the signature needs a new shape round.

After the push:

1. Publish `proof-for-publish/QubesOS__qubes-core-admin__1014/`. It replaces the record of 12 Dec, which
   describes the old commit.
2. Have the PR text written again from FACTS.md by the prose step and edit the body in place once. The title
   becomes the commit subject plus the tag: "Sync guivm and audiovm tags after cloning properties [bug:mid]",
   unless the kind judge decides otherwise (FACTS.md, "Kind").
