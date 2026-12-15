# REPLY-8867-pr: done

Judge: JQ-REPLY-8867 (I didn't write the planned texts), 14 Dec 2026 05:30-05:41Z, on Opus 5.5 with no refusals. Claimed with mkdir at 05:30Z.

## Public actions (all logged in ACTIONS.md)

| What | Where |
|---|---|
| PR, open and ready for review, base `main` e4f81ba1 | https://github.com/QubesOS/qubes-core-admin/pull/1030 |
| Reply to ben-grande | https://github.com/QubesOS/qubes-issues/issues/8867#issuecomment-7688858107 |
| Fork branch | faycalbaklouti/qubes-core-admin `fix/8867-dom0-home-chown` |

Title: `backup: don't chown dom0 home before backup [bug:mid]`

Signed commit: `323a8efc729b146ee3261b18ab358bf29a030250`. It has tree `54a5114e0b4b49d8e96b035470019397aa146435`, the same tree the lane tested. Author and committer are `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, and the commit was signed with C639016166787AC6 (amend -S, message and author unchanged, checked with cmp). GitHub verification says "valid", `policy/qubesos/code-signing` is success, and maintainer-tag, CI and Read the Docs were pending at 05:41Z.

## Priority call: [bug:mid]

It's a user report from Jan 2024, still open on 4.1-4.3, and the maintainers triaged it as `P: default`. With dom0 selected, the whole backup fails and the wizard blames "insufficient permissions". Every dom0 backup, even a failed one or just opening the summary, also rewrites the owner of root-owned files in dom0's home. It isn't `high`, because an immutable file in dom0's home is uncommon and `chattr -i` or leaving dom0 out works around it. It isn't `sec` either: the dom0 user has sudo, so no boundary is crossed.

## Gates

1. Open, user-reported (emanruse) and unassigned. Searches repeated at 05:3xZ and again just before the push found no PR in any state that touches the dom0-home chown or references #8867. The timeline only shows our #11402 and our tracker proof commit. The thread was still the same six comments (last emanruse, 2026-12-13T14:39Z).
2. Maintainer-view review. Deleting the chown (5 lines) is the smallest fix that keeps restore correct. qubesadmin's `_handle_dom0` (`restore.py` 1920-1942) extracts with plain `tar -x` as the user and then runs `sudo chown -R` on `home-restore-*`, so restored files belong to the user either way. A user-run restore produces the same files as before, and the archive's owner field is the only difference. The history checks out: b771cb9f (2012, "chown user dir before backup (#492)") and 52dbedaa (2013, the restore chown). No other test or code expects the chown, and `subprocess` is still used in `backup.py`. The tests reuse `make_backup`/`restore_backup` and test_100's `/var/tmp/test-backup` pattern, and the cleanup order is right (`chattr -i` runs before the unlink). The removed lines are identical in v4.3.53, `release4.3` (4.3.55, line 472) and `main` (line 465), so the 4.3.53 lab result carries over. It answers rustybird (the PR offers `tar --owner` in one sentence) and emanruse (a backup no longer changes the data). 20 of our PRs are open in this repo, but this one answers ben's direct request, so it isn't held.
3. Proven end to end: stock 4.3.53, then 4.3.53 rebuilt with the commit, then stock again. That covers `qvm-backup`, the wizard's `admin.backup.Info`, real wizard screenshots and `qvm-backup-restore`, and the new integration tests fail, pass, then fail again. With the restore chown disabled, test_102 fails. Unit test_613 runs in three arms, black and pylint are clean, and a backup without dom0 still works. I checked both screenshots by eye. They show the full 1280x800 lab display, and GUI-log timestamps confirm the after-fix capture (05:13:11) ran with fix8867 installed, before the 05:13:39 revert. The proof permalink and both raw image URLs answer 200.
4. The reply answers ben's question in its first sentence, links the PR, and ends with the AI line.
5. The Matrix inbox has no invisiblethingslab.com message after 2026-12-13T00:25Z. The user's notes after that worry about volume but don't stop this item. The forum inbox has no TEAM post after the cutoff.

## Body changes (judge edits; everything else as the lane wrote it)

- Tests paragraph: added "asked for in the issue", plus one sentence saying test_102 also fails if restore stops giving the files to the user (the restore mutant), so the visible text answers the "or restoration" half of ben's question.
- Tested paragraph: added "(the removed lines are the same in 4.3.53, `release4.3` and `main`)", because the lab ran 4.3.53 while the PR targets `main`.
- Lead: wrote the sentence-initial `chown` as code.

The lane's own body already had 5 folded traces (before, after, reverted, integration tests in all arms with the mutant, unit and lint), the proof permalink, `Fixes QubesOS/qubes-issues#8867` and the AI line last. It is 45,253 characters, with about 3.9 KB visible.

## Reply changes

I split the long sentences and rewrote "That follows emanruse's point, since..." into a plain statement: a backup then leaves dom0's home untouched, and today even a failed backup or just opening the summary changes owners. "came in for #492 (2012)" became "was added for #492 in 2012". The meaning is unchanged, and there are no `@` pings.

## Verified after posting

I re-fetched PR #1030: title live with the suffix, body byte-identical to the judged text, last line "Written with AI assistance.", rendering 5 folds, 2 images and 2 tables, 1 commit, +60/-6 in 3 files, maintainer_can_modify true. I re-fetched the comment too: author faycalbaklouti, body identical, it links #1030 and #492, and its last line is the AI line. The temporary clone in /tmp/opencode/JQ-REPLY-8867 was deleted after the push. Nothing was posted on Matrix.
