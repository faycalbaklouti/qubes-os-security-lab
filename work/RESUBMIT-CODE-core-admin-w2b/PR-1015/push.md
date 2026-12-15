# QubesOS/qubes-core-admin#1015: push

One commit replaces the PR's commit, with one force-push.

- Bundle: `qubes-core-admin-1015-revision.bundle`, branch `fix/preload-dispvm-refresh-firewall-tags`. It needs
  `main` 54618967 in the receiving repository.
- Commit `cc29073ee897201cc840939cf8faa991adb35798`, tree `e5f5982c9f76e4bcc771abc1b3c15f988cb38728`. This is
  the tree of the shape rounds (council RCW2B-1015 rounds 5 and 6; round 6 ran on this exact commit). Author
  and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The commit is
  unsigned and has no co-author trailer.
- PR head today: `cf724bf8ea182be208de3eee8b24445757da0271` on `faycalbaklouti/qubes-core-admin`, branch
  `fix/preload-dispvm-refresh-firewall-tags`, base `main`.
- Upstream `main` is at fb2b66d8 (checked 15 Dec 10:27 UTC), five commits after 54618967. None of them
  touches the three files of the commit, and `git merge-tree --write-tree fb2b66d8 cc29073e` has no conflict.
  A rebase isn't needed.

Commands, in a clone of the fork that has upstream `main`:

    git fetch <bundle> fix/preload-dispvm-refresh-firewall-tags
    git rev-parse FETCH_HEAD            # cc29073ee897201cc840939cf8faa991adb35798
    git rev-parse 'FETCH_HEAD^{tree}'   # e5f5982c9f76e4bcc771abc1b3c15f988cb38728
    git checkout -B fix/preload-dispvm-refresh-firewall-tags FETCH_HEAD
    git commit --amend --no-edit -S     # sign with C639016166787AC6
    git rev-parse 'HEAD^{tree}'         # must still be e5f5982c9f76e4bcc771abc1b3c15f988cb38728
    git push --force-with-lease=fix/preload-dispvm-refresh-firewall-tags:cf724bf8ea182be208de3eee8b24445757da0271 \
        <fork> HEAD:fix/preload-dispvm-refresh-firewall-tags

Before the push, read the PR again: the head must still be `cf724bf8` and there must be no review or comment
by a person. On 14 Dec at 21:05 UTC the judge of SEC-KIND-XFAM-QubesOS-qubes-core-admin-1015 changed the
title to `dispvm: refresh preloads on template firewall or tag change [sec:mid]` and put a "Security grounds"
paragraph first in the old body; that edit is ours and doesn't count as a review. Any edit to the commit other
than the signature needs a new shape round.

After the push:

1. Publish `proof-for-publish/QubesOS__qubes-core-admin__1015/`. It replaces
   `proofs/QubesOS__qubes-core-admin__1015` of 12 Dec (tracker commit 746360e), which describes the old commit.
2. Have the PR text written again from FACTS.md by the prose step and edit the body in place once. The new
   body starts with the security grounds (FACTS.md, first section), as the kind judge's paragraph does now. The
   title becomes the commit subject plus the tag: "Discard preloaded disposables with outdated firewall rules
   [sec:mid]". The tag half of the old title is gone from this PR.
3. QubesOS/qubes-issues#11372 (ours) asks for tags and a refresh on change. Edit it once, in place, so that it
   says the PR fixes the firewall half at hand-out time and the tag half stays open (FACTS.md, "Corrections").
   Its title keeps `[sec:mid]`, the same tag as the PR.
4. Log every public action with `log_action.sh`.
