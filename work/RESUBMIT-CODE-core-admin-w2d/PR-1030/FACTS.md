# QubesOS/qubes-core-admin#1030: facts for the text

Written by Claude Fable 5.2 on 14 Dec 2026 from the final commit, the logs in this folder and the proof folder
`proof-for-publish/QubesOS__qubes-core-admin__dom0-home-chown/`. One fact per line; the prose step decides what
is visible, folded or left to the proof.

## The D1 list

1. Symptom: a backup that includes dom0 fails when a file in dom0 home has the immutable flag (`chattr +i`).
   `qvm-backup` prints "Got empty response from qubesd"; the Qubes Backup wizard shows "Failed to get backup
   summary: insufficient permissions". Separately, every backup that includes dom0 changes the owner of
   root-owned files in dom0 home to the dom0 user, also when the wizard only asks for the summary.
2. Who and when: anyone who backs up dom0 with an immutable file in dom0 home. The reporter locks the XFCE
   desktop icon positions that way (QubesOS/qubes-issues#8867, reported for 4.1 and 4.2, confirmed for 4.3 by
   rustybird). The owner change hits every backup with dom0.
3. Cause: before qubesd reads dom0 home, `Backup.get_files_to_backup()` runs `sudo chown -R <user> <home>`.
   `chown` exits with an error on an immutable file, even when the file already belongs to the user. qubesd
   treats the error as an unhandled exception and closes the connection without an answer.
4. The change: the chown is removed (5 lines, `qubes/backup.py`). One existing unit test, `test_613`, asserted
   that the chown runs; it now asserts that it doesn't. Two integration tests are added. One commit, 3 files,
   +47 -6.
5. Why this design (only if asked):
   - The chown dates from 2012 (`b771cb9f`, for QubesOS/qubes-issues#492), when `qvm-backup` ran as the dom0 user
     and its tar couldn't read root-owned files. qubesd now reads dom0 home as root.
   - Restore already gives the restored files to the dom0 user: the restore client runs its own `chown -R` on
     `home-restore-*`.
   - It is what the thread asked for. emanruse: "Backup is not supposed to modify the data in any way, even
     temporarily." rustybird: "Is it even necessary to clobber the ownership of the actual files at all?"
     ben-grande: "The change is old, preceding core3, it might not hold true anymore", and he asked for a test
     "that would fail if the file is root owned in dom0 user's home dir, and backup creation or restoration would
     fail".
   - `test_102_backup_dom0_root_owned_file` is that test: the original keeps its owner, and the restored copy
     belongs to the user. Its file is root-owned with mode 600, the case the chown was added for in #492: a file
     the dom0 user can't read. The test fails if the backup stops reading dom0 home as root.
   - `test_103_backup_dom0_immutable_file` is the regression test for the report: the backup works, the original
     keeps its immutable flag, and the restored copy has the same content. The flag check is there because the
     reporter asked that a backup doesn't modify the data, "even temporarily".
6. Verification:
   - Unit (`unit/three-arms.log`): `test_613_backup_info_dom0_to_dom0_home` fails with main's `qubes/backup.py`
     ("Expected 'check_call' to not have been called. Called 1 times."), passes on the commit, and fails again
     with the chown put back.
   - CI's commands on `main` `a9419362` and on the commit: `black`, `pylint` (10.00/10) and `mypy` exit 0 on
     both; the four touched test modules pass, 328 tests on both.
   - Live on Qubes OS 4.3.2 (`qubes-core-dom0` 4.3.53, client 4.3.36, `qubes-manager` 4.3.25), as the dom0 user,
     with an immutable file, root-owned files and ordinary files in dom0 home: the signed stock package, then
     4.3.53 rebuilt with the change, then the stock package again.

     | Step | Stock 4.3.53 | Rebuilt with the change | Stock again |
     |---|---|---|---|
     | `qvm-backup ... dom0` with the immutable file | exit 1, "Got empty response from qubesd"; root-owned files now belong to the user | exit 0; no owner changed, flag still set | exit 1, same error |
     | `qvm-backup-restore` of that backup | no backup | exit 0; copies belong to the user, same content | no backup |
     | Backup summary, called as the wizard calls it | empty reply; root-owned files now belong to the user | summary returned; no owner changed | as stock |
     | Qubes Backup wizard, summary page (screenshots) | "Failed to get backup summary: insufficient permissions" | summary table | the same error |
     | Without the immutable file: backup, then restore | both exit 0; the backup changed the root-owned originals to the user | both exit 0; originals still root-owned; copies belong to the user | as stock |
     | Integration tests `test_100` to `test_103` | `test_102` fails (`1000 != 0`), `test_103` errors (`CalledProcessError`), two pass | all four pass | as stock |
     | `test_102` with the restore client's own chown disabled | | fails (`0 != 1000`: the restored copy is root-owned) | |
     | Backup and restore of a qube without dom0 | both exit 0 | both exit 0 | not run |

   - Proof folder (to be published by the judge): `proofs/QubesOS__qubes-core-admin__dom0-home-chown/`,
     `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/README.md` in the text. It has the three full-screen screenshots of the wizard and `traces.md` with the
     folds for the PR body (57,467 characters, so the body has about 8,000 characters left for everything else).
7. Limits and behaviour changes:
   - The archive now stores root-owned files of dom0 home with their real owner. `qvm-backup-restore` gives the
     restored directory to the dom0 user as before. Someone who unpacks the archive by hand sees the real owners.
   - 4.3 is affected (`release4.3` has the same chown). The commit cherry-picks onto `release4.3` (`d092db8b`)
     without a conflict.
   - The rebuilt package comes from a backport onto `v4.3.53`: the commit's changes to `qubes/backup.py` and
     `qubes/tests/integ/backup.py`. The unit test `test_613` doesn't exist in 4.3.53.
   - Only a dom0 directory was the backup destination, not a qube. The removed code runs before the destination
     is used.
   - The live run used Qubes OS as a QEMU/KVM guest (KSM on at the host, off in dom0). Nothing in it depends on
     timing or memory.
   - If restore itself fails, the new test helper leaves its `home-restore-*` directory behind
     (`tracker-note-test-helper.md`). No run produced that.
8. References: QubesOS/qubes-issues#8867; QubesOS/qubes-issues#492 and `b771cb9f` for the origin of the chown.

## State of the branch

- Final commit `8e49acd89f48dd6d17facc08c8ec612e174b948a`, tree `131973b2732bdc59159f1c3815f2a73f4ae2d516`, on
  `main` `a9419362d5b9acfb72f855c8037f8d7323180505`. It replaces the PR's commit `323a8efc` (on `e4f81ba1`).
- Subject unchanged: "backup: don't chown dom0 home before backup". The title stays.
- `git diff --shortstat`: PR today 3 files, +60 -6; revision 3 files, +47 -6. The five removed lines and the
  changed assertion are the PR's; the integration tests changed.
- No review and no comment by a person on the PR (one Codecov comment, 14 Dec 05:55 UTC). On the issue the last
  comment by another person is emanruse's of 13 Dec 14:39 UTC; ours of 14 Dec 05:40 UTC is unanswered.

## What changed in the tests against the PR today

- The PR's own file helper opened its file with `"w"` and registered its removal, so an existing file of that
  name in dom0 home would have been truncated and then deleted. Both tests now use the test suite's
  `create_local_file()` with exclusive creation: an existing file stops the test before anything is registered
  for removal.
- Each test looks the dom0 user up once.
- `test_103` no longer gives its file to the dom0 user before it sets the immutable flag. The chown that the fix
  removes fails on an immutable file whoever owns it, so that line changed no result.
- `test_103` no longer checks the owner of the restored copy. `test_102` checks it.
- 46 test lines instead of 59.

## Text that the revision makes stale

- The PR body names the tests correctly and stays true in substance; it is written again from this file because
  the numbers and the proof link change.
- Our comment on QubesOS/qubes-issues#8867 of 14 Dec 05:40 UTC (issuecomment-7688858107) says of the two tests:
  "Both check that the original is unchanged and the restored copy belongs to the user." The second half is now
  true for the root-owned test only; the immutable test checks the content of the restored copy. The sentence
  needs an edit in place. Nobody has answered or quoted that comment. The lane TIGHTEN-COMMENTS writes that edit,
  in sentences true of both the PR today and this revision, as queue item
  `TIGHTEN-POSTS-20261214-r19-QubesOS-qubes-issues-8867-c7688858107` (noted 15 Dec by Claude Opus 5.5).
- A queue item of another lane, `TIGHTEN-POSTS-20261214-r06-QubesOS-qubes-core-admin-1030`, edits this PR's
  body. The orchestrator held it on 14 Dec 16:01 UTC ("Superseded by the RESUBMIT rework"). Don't apply both.

## Models (for the model line)

| Step | Model |
|---|---|
| finding | the user's report; the diagnosis in our issue comment of 12 Dec has no recorded model |
| patch | Claude Opus 5.5 wrote the five removed lines, the changed assertion and the first version of the two tests (lane REPLY-8867, by its SUMMARY.md); Claude Fable 5.2 reworked the two tests and wrote the commit message |
| verification | Claude Fable 5.2 (unit runs, CI commands, the live run and the screenshots of this revision) |
| review | GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon (council rounds 1 to 4; the shape round is round 4, by GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5) |
| text | to be written; the body now on the PR is by Claude Opus 5.5 |

Gemini 4 Neon answered in this lane from 16:28 to 16:43 UTC on 14 Dec after a provider error. It ran checks on
the working tree and built a test package. None of that is used: the checks were run again and the package was
built again by Claude Fable 5.2.
