# QubesOS/qubes-core-admin#1030: push

One commit replaces the PR's one. Force-push once, with a lease on the head that was read.

| | |
|---|---|
| PR branch | `fix/8867-dom0-home-chown` on `faycalbaklouti/qubes-core-admin` |
| Head on the PR now | `323a8efc729b146ee3261b18ab358bf29a030250` (1 commit on `e4f81ba1`) |
| New commit | `8e49acd89f48dd6d17facc08c8ec612e174b948a` on `main` `a9419362d5b9acfb72f855c8037f8d7323180505` |
| Tree to push | `131973b2732bdc59159f1c3815f2a73f4ae2d516` (the tree of the shape round, council round 4) |
| Author and committer | `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned, no `Co-authored-by` |
| Bundle | `qubes-core-admin-1030-revision.bundle` (needs `a9419362` from upstream) |

    git fetch <bundle> fix/8867-dom0-home-chown
    git rev-parse FETCH_HEAD            # 8e49acd89f48dd6d17facc08c8ec612e174b948a
    git rev-parse FETCH_HEAD^{tree}     # 131973b2732bdc59159f1c3815f2a73f4ae2d516
    git log --format='%an <%ae>%n%B' -1 FETCH_HEAD

Sign the commit with `C639016166787AC6` (`git commit --amend -S --no-edit`); the tree must stay `131973b2`. Then:

    git push --force-with-lease=fix/8867-dom0-home-chown:323a8efc729b146ee3261b18ab358bf29a030250 \
        <fork> HEAD:fix/8867-dom0-home-chown

If `main` has moved, don't rebase: a rebase changes the tree, and the shape review is for this tree. The commit
merges with `main` as long as nobody touches the dom0 part of `Backup.get_files_to_backup()` or the end of
`TC_00_Backup`'s dom0 tests. Check with `git merge-tree`.

Before the push, read the PR and QubesOS/qubes-issues#8867 again. If a person has reviewed or commented since
14 Dec 19:13 UTC, their word comes first.

## With the push

1. Title: unchanged, "backup: don't chown dom0 home before backup [bug:mid]".
2. Body: written again from `FACTS.md` by the prose step; folds from `traces.md` in the proof folder (57,467
   characters, so the visible text and the trailer lines have about 8,000 characters). The body embeds the
   screenshots of the wizard from the published proof folder.
3. Publish the proof folder `proof-for-publish/QubesOS__qubes-core-admin__dom0-home-chown/` (it replaces the
   folder of the same name in the tracker) and use its permalink as `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/README.md`. Its three PNG files go into
   Git LFS like the tracker's other images.
4. Our comment on QubesOS/qubes-issues#8867 of 14 Dec 05:40 UTC (issuecomment-7688858107) needs one sentence
   edited in place. It says of the two tests: "Both check that the original is unchanged and the restored copy
   belongs to the user." The immutable-file test no longer checks the owner of the restored copy; it checks its
   content. Nobody has answered or quoted the comment. Don't write that edit here: the lane TIGHTEN-COMMENTS
   writes it as queue item `TIGHTEN-POSTS-20261214-r19-QubesOS-qubes-issues-8867-c7688858107`, in sentences true
   of both the PR today and this revision, so it can land before or after the push. One edit of the comment, not
   two. (Step changed on 15 Dec by Claude Opus 5.5.)
5. Don't apply the held item `TIGHTEN-POSTS-20261214-r06-QubesOS-qubes-core-admin-1030` (another lane's edit of
   the old body).
6. `tracker-note-test-helper.md` goes into the tracker. Nothing of it is sent.

## Checks the judge repeats

    style-check --kind shape --repo QubesOS/qubes-core-admin --git <checkout> --base origin/main
    style-check --kind commit-msg --repo QubesOS/qubes-core-admin <commit message>

Results of 14 Dec are in `style-check.txt`: no FAIL. Two WARNs, each with its reason. `old-tests`: one line of
the existing `test_613` changed, because it asserted that the chown is called, which is the bug. `prefix`:
`backup:` is not in the checker's short list, but 130 subjects in this repository's log use it, among them
marmarek's `ec10371a`.
