# QubesOS/qubes-core-admin#1030: decision

Decision: **keep the fix, rework the tests, smaller.** The five deleted lines and the changed assertion in
`test_613` stay exactly as in the PR. The two integration tests are reworked: the PR's own file helper goes, the
suite's helper takes its place, and the dom0 user is looked up once per test. New commit message, no
`Co-authored-by`. One commit, +47 -6 instead of +60 -6.

The first decision (14:32 UTC) was to keep the tree. Council round 2 on the patch found that the tests' helper
can overwrite and delete an existing file in dom0 home. That is a real defect in code this PR adds, so the tree
changes; details in `RESPONSES.md` of round 2.

Round 3 on the reworked patch had no blocking point. Two of its non-blocking points were removals in
`test_103`, and I took both: the test no longer gives its file to the dom0 user before it sets the immutable
flag, and it no longer repeats `test_102`'s check of the restored owner. Details in `RESPONSES.md` of round 3.

Decision written by Claude Fable 5.2 (`anthropic/claude-fable-5-2`), 14 Dec 2026.

## Who wrote what

| Part | Written by |
|---|---|
| `qubes/backup.py` (5 lines removed), `test_613` (one assertion) | Claude Opus 5.5 in lane REPLY-8867, unchanged. That lane's SUMMARY.md says "all steps ran on Opus 5.5 in this session, with no refusals and no fallback model". I could not open its transcript from this host; the judge can |
| `qubes/tests/integ/backup.py` (two tests and one helper, 46 lines) | Opus 5.5's tests, reworked by Claude Fable 5.2 in this lane: against the PR's head, 15 lines added and 28 removed |
| Commit message | Claude Fable 5.2 |

No Gemini model wrote any part. Both writers are Anthropic models, so the independent shape review has to come
from the OpenAI and Google critics.

## State read on 14 Dec 2026 (13:55 UTC, again 17:08 UTC)

| | |
|---|---|
| PR | open, not draft, opened 14 Dec 05:39 UTC, title "backup: don't chown dom0 home before backup [bug:mid]" |
| Head / base | `323a8efc` on `e4f81ba1`; `main` is `a9419362` now; `git merge-tree` with `main` is clean |
| Size | 1 commit, 3 files, +60 -6 (code -5, one existing unit test line changed, integration tests +59) |
| Tree | `54a5114e0b4b49d8e96b035470019397aa146435` |
| Reviews, comments by people | none on the PR (one codecov bot comment, 05:55 UTC) |
| CI | pipeline success, code-signing success, maintainer-tag pending |
| Linked issue | QubesOS/qubes-issues#8867 (`P: default`, user report from January 2024, label `pr submitted`) |

On the issue, before the PR: ben-grande (13 Dec 12:35 UTC) asked "Can you create a test that would fail if the
file is root owned in dom0 user's home dir, and backup creation or restoration would fail?" and suggested saving
and restoring the immutable flags; rustybird (13:21) asked "Is it even necessary to clobber the ownership of the
actual files at all?"; the reporter emanruse (14:39) answered "Backup is not supposed to modify the data in any
way, even temporarily." Nobody has answered since our reply of 14 Dec 05:40.

A queue item of another lane, `TIGHTEN-POSTS-20261214-r06-QubesOS-qubes-core-admin-1030`, edits this PR's body.
The orchestrator held it on 14 Dec 16:01 UTC as superseded by this rework. The body is the prose step's business;
this lane only notes that the two items must not both be applied.

## What the problem needs

`Backup` runs `sudo chown -R <user> <home>` on dom0 home whenever dom0 is part of a backup, also for the summary
call `admin.backup.Info`. `chown` fails on an immutable file, the `CalledProcessError` reaches the client as an
empty reply, and the backup tools report "insufficient permissions". The same call changes the owner of
root-owned files in that home on every such backup.

Maintainer-view note (C1.2, CG1):

1. Owner: `Backup.get_files_to_backup()` in `qubes/backup.py`. It is the only place that touches dom0 home
   before qubesd reads it. qubesd reads it as root.
2. Existing helpers: restore already owns the ownership of restored files (`_handle_dom0()` in
   `qubesadmin/backup/restore.py` runs `sudo chown -R` on `home-restore-*`). For the tests: `make_backup()` and
   `restore_backup()` of `BackupTestsMixin`, `create_local_file()` of the suite, and the `/var/tmp/test-backup`
   pattern of `test_100_backup_dom0_no_restore`.
3. Siblings: `admin.backup.Info` and `admin.backup.Execute` both build `Backup` through the same profile loader,
   so one deletion covers both.
4. Places this patch changes: one call removed. No second place does the same job.

## Why the fix stays as it is

The fix is five deleted lines. Nothing smaller exists, and it is the design the thread arrived at: the reporter
asks that a backup leaves the data alone, rustybird doubts the chown is needed, and ben-grande asked for a test
to show whether the old reason still holds. It doesn't: the chown dates from 2012 (`b771cb9f`, for
QubesOS/qubes-issues#492), when `qvm-backup` ran as the dom0 user.

The one changed line in `test_613` (`assert_called_once()` to `assert_not_called()`) edits an existing test whose
expectation was the bug's mechanism. It is the unit test that fails on `main` and passes with the fix
(`unit-three-arms.log`).

## What changes in the tests, and why

- The PR's `make_dom0_home_file()` opened its file with `"w"` and registered `os.unlink`: an existing file of that
  name in dom0 home would be truncated and then deleted. The suite already has `create_local_file()`
  (`qubes/tests/__init__.py`), which maintainers' integration tests use for fixed-name files in dom0
  (`/etc/qubes-rpc/test.Abort`, `/tmp/service-input`, and three more). Both tests call it with `mode="x"`, so an
  existing file stops the test before anything is registered for removal. One helper less.
- Each test looked the dom0 user up, and so did both helpers. Now each test does it once and passes the `pwd`
  entry to `backup_restore_dom0_home()`.
- `test_102`'s docstring says what the test proves; `test_103`'s is one line.
- After round 3: `test_103` no longer calls `os.chown()` on its file. The chown that the fix removes fails on an
  immutable file whoever owns it (the stock run shows it failing on a file that already belongs to the user), so
  the line changed no result. The file is now root-owned and immutable.
- After round 3: `test_103` no longer checks the owner of the restored copy. `test_102` checks it, and the run
  with the restore client's own chown disabled shows that `test_102` fails when restore stops setting the owner.
  `test_103` keeps its two checks: the original still has the immutable flag, and the restored copy has the same
  content.

`test_102` is the test ben-grande asked for; `test_103` is the regression test for the report. Both sit in the
existing class `TC_00_Backup` and use its fixtures. 46 test lines, below the size where the 3:1 rule starts.

Not changed, recorded in `tracker-note-test-helper.md`: the restored `home-restore-*` directory is not removed
if restore itself fails after creating it.

## Must keep working

Backup and restore of dom0 home with ordinary files; with root-owned files (restored files belong to the user);
backups without dom0; the backup summary; refusing to back up dom0 home into itself (`test_101`, `test_613`).
Checked in the new end-to-end run, see FACTS.md.

## Size

`git diff --shortstat`, PR today (`e4f81ba1..323a8efc`): 3 files, +60 -6.
Revision after round 2 (`a9419362..3f507235`, tree `585ed1c4`): 3 files, +49 -6.
Revision after round 3 (`a9419362..8e49acd8`, tree `131973b2732bdc59159f1c3815f2a73f4ae2d516`): 3 files, +47 -6
(code -5, unit test +1 -1, integration tests +46). Each round made it smaller.

4.3: `release4.3` has the same chown (`qubes/backup.py:472`) and the same `create_local_file()`.

## not_before

No person has reviewed or commented on the PR (read again 14 Dec 19:13 UTC). The last comment by another person
on the linked issue is emanruse's of 2026-12-13T14:39:17Z. `not_before` is empty: the item can go out when the
judge has checked it.

## Reviews of the revision

| Round | Kind | Critics with a valid answer | Result |
|---|---|---|---|
| 1 | plan | Gemini 4 Neon, Claude Opus 5.5, Gemini 4 Carbon (GPT 6.3 Astra returned nothing) | 6 blocking points, all answered; keep the fix |
| 2 | patch | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | 1 blocking point (the tests' own file helper), fixed |
| 3 | patch | Claude Opus 5.5, Gemini 4 Neon. GPT 6.3 Astra never got a critic slot in more than two hours (the tool's slot limit changed while the round waited); I stopped the round and wrote its summary by hand, which the summary says | no blocking point; two lines removed from `test_103`, one sentence of the message reworded |
| 4 | shape, on tree `131973b2` | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 | clean; three times `ship`, nothing removed |

Record: `COUNCIL/RESUBMIT-w2d-1030/` on the lab host. The tree did not change after round 4.

## Duplicate check

Anonymous GitHub search of 14 Dec 20:17 UTC (`duplicate-check.txt`): in qubes-core-admin and
qubes-core-admin-client, #1030 is the only pull request that mentions #8867. This item revises that PR; it opens
nothing new.
