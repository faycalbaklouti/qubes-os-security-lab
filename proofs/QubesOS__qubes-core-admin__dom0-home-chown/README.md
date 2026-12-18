# dom0 backup fails with an immutable file in dom0 home (QubesOS/qubes-issues#8867)

A backup that includes dom0 fails when a file in dom0 home is immutable. The reporter set the flag with
`chattr +i` to lock the desktop icon positions. `qvm-backup` prints "Got empty response from qubesd", and the
Qubes Backup wizard shows "Failed to get backup summary: insufficient permissions". Before it reads dom0 home,
qubesd runs `sudo chown -R <user> <home>`, and that chown fails on an immutable file. The same chown changes the
owner of every root-owned file in dom0 home each time a backup with dom0 is prepared, also when the wizard only
asks for the summary.

This page is the test record for the revision of QubesOS/qubes-core-admin#1030, which removes the chown. The PR is
still open on 18 Dec 2026. On 16 Dec it was split into three commits: a change to the existing unit test that
expected the chown, the fix, and the new integration tests.

| | |
|---|---|
| Commit | `8e49acd8` "backup: don't chown dom0 home before backup" on `main` `a9419362` ([patch](patches/0001-backup-don-t-chown-dom0-home-before-backup.patch)) |
| Changed | `qubes/backup.py` (5 lines removed), one assertion in `qubes/tests/api_admin.py`, two integration tests in `qubes/tests/integ/backup.py` (+46) |
| Tested on | Qubes OS 4.3.2 with `qubes-core-dom0` 4.3.53, stock and rebuilt with the change |

## Why the chown can go

The chown dates from 2012 (`b771cb9f`, for QubesOS/qubes-issues#492). Back then `qvm-backup` ran as the dom0 user,
and its tar couldn't read root-owned files in the home. Today qubesd runs as root and starts that tar itself, so
it reads them without help. Restore gives the restored files to the dom0 user with its own chown on
`home-restore-*`. The last row of the results table shows that this restore step, not the backup, decides the
owner of the restored copy.

## Live test

The steps ran as the dom0 user, with these files in dom0 home:

| File | Owner | Why |
|---|---|---|
| `.config/xfce4/desktop/icons.screen0-1024x768.rc` | the user, `chattr +i` | the reporter's case |
| `bk8867-root-owned.txt` (mode 600), `bk8867-root-dir/inner.txt` | root | leftovers like those of `sudo bash` |
| `bk8867-ordinary.txt`, `bk8867-link` | the user | an ordinary file and a symlink |

Each step ran three times. A is the signed stock package, B the rebuilt one, and C the stock one again.

| Step | A: stock 4.3.53 | B: rebuilt with the change | C: stock again |
|---|---|---|---|
| `qvm-backup --yes --passphrase-file ... /var/tmp/bk8867 dom0`, immutable file present | exit 1, "Got empty response from qubesd"; journal: `CalledProcessError` from `chown -R`; the root-owned files now belong to the user | exit 0; no owner changed, the flag is still set | exit 1, same error |
| `qvm-backup-restore` of that backup | no backup to restore | exit 0; every restored copy belongs to the user and has the same content | no backup to restore |
| Backup summary, called the way the wizard calls it | empty reply; the root-owned files now belong to the user | summary returned; no owner changed | as in A |
| Qubes Backup wizard, summary page | "Failed to get backup summary: insufficient permissions" | summary table | the same error message |
| Without the immutable file: `qvm-backup`, then `qvm-backup-restore` | both exit 0; the backup changed the root-owned originals to the user | both exit 0; originals still root-owned; copies belong to the user | as in A |
| Integration tests `test_100` to `test_103` | `test_102` fails (`1000 != 0`: the backup changed the owner of the original), `test_103` errors (`CalledProcessError`), the other two pass | all four pass | as in A |
| `test_102` with the restore client's own chown disabled | | fails (`0 != 1000`: the restored copy is root-owned) | |

The captures show the whole display with the wizard on its summary page (1280x800, QEMU `screendump`). The
wizard was opened with a saved profile and moved to that page with `Alt+N` twice
([30-gui.sh](scripts/30-gui.sh)):

| A: stock 4.3.53 | B: rebuilt with the change | C: stock again |
|---|---|---|
| ![stock](screenshots/A-stock-wizard-summary.png) | ![rebuilt](screenshots/B-rebuilt-wizard-summary.png) | ![stock again](screenshots/C-stock-again-wizard-summary.png) |

The folder `live/` has one log per step, named after its column, and [Z-cleanup.log](live/Z-cleanup.log). The
same output arranged for a PR description: [traces.md](traces.md).

### Must keep working

These checks were in the script before the first run, and each one ran with the rebuilt package.

| Behaviour the changed code also serves | Check | Result with the change |
|---|---|---|
| Backup and restore of dom0 home with ordinary files and symlinks | `qvm-backup ... dom0`, `qvm-backup-restore`, then `stat` and `cmp` on the copies | both exit 0; the file is identical and the symlink is restored as a symlink |
| The same with root-owned files | `bk8867-root-owned.txt` and `bk8867-root-dir/` | both exit 0; originals still root-owned; copies belong to the user and are identical |
| Restored files belong to the user | `find home-restore-* ! -user user` | prints nothing |
| Backups without dom0 | `qvm-backup` of a new app qube, `qvm-remove`, `qvm-backup-restore`, `qvm-ls` | both exit 0, the qube is back (same on stock) |
| Refusing to back up dom0 home into itself | `test_101_backup_dom0_to_dom0_home` | passes with every package |

### Environment

| | |
|---|---|
| System | Qubes OS 4.3.2 (R4.3) running as a QEMU/KVM guest, one boot for the whole run, dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6 ([00-env.log](live/00-env.log)) |
| KSM | off in dom0, on at the KVM host. Nothing in this test depends on timing or memory |
| `qubes-core-dom0`, stock | 4.3.53-1.fc41, the signed package (`rpm -K`: digests signatures OK). It is the newest in `current`; `security-testing` has none; 4.3.55 in `current-testing` has the same chown ([00-repositories.txt](live/00-repositories.txt)) |
| `qubes-core-dom0`, rebuilt | 4.3.53-1.pr1030.fc41: tag `v4.3.53` with the change, built with the repository's own spec in a Fedora 41 container ([build-rpm.sh](scripts/build-rpm.sh), [hashes](rpm-build/SHA256SUMS)) |
| Other packages | `qubes-core-admin-client` 4.3.36, `qubes-manager` 4.3.25, `coreutils` 9.5, `tar` 1.35 |

The rebuilt package comes from a backport onto `v4.3.53`: the commit's changes to the backup code and to the
integration test file ([diff](patches/code-and-tests-on-v4.3.53.diff)). The two packages differ only in those
two files, their compiled copies and the build date in one man page
([payload-diff.txt](rpm-build/payload-diff.txt)). The changed unit test doesn't exist in 4.3.53. The integration
tests ran from that backported test file, the way openQA runs them (qubesd stopped, as root). The commit itself
cherry-picks onto `release4.3` without a conflict ([cherry-pick-release4.3.log](unit/cherry-pick-release4.3.log)).

Each package swap restarted qubesd and printed the hash of the installed `backup.py`. At the end the signed stock
package was installed again, and `rpm -V qubes-core-dom0` printed the same single line as before the test
(`/var/run/qubes`, a mode difference).

## Unit test and CI commands

Fedora 41 container with the packages of the repository's test and lint jobs
([Containerfile](scripts/Containerfile)).

| Run | Result |
|---|---|
| `test_613_backup_info_dom0_to_dom0_home` with main's `qubes/backup.py` | fails: "Expected 'check_call' to not have been called. Called 1 times." |
| The same test on the commit | passes |
| The commit with the chown put back | fails with the same message |
| `black -l80 --check`, `pylint`, `mypy` on `qubes`, on `main` and on the commit | exit 0, pylint 10.00/10, on both |
| `qubes/tests/api_admin.py`, `ext_admin.py`, `ext_gui.py`, `backup.py` | 328 passed, 5 skipped, on both |

`test_613` is an existing test. It asserted that the chown is called, so the commit changes that one assertion.

Logs: [three-arms.log](unit/three-arms.log), [checks-main-a9419362.log](unit/checks-main-a9419362.log),
[checks-commit-8e49acd8.log](unit/checks-commit-8e49acd8.log).

## Not covered

- Real hardware. Qubes OS ran as a QEMU/KVM guest, and the test is functional only.
- Backups to a qube (`qvm-backup -d <qube>`) with dom0 included. Only a dom0 directory was the destination. The
  removed code runs before the destination is used.
- Restore through the restore wizard. Restore ran with `qvm-backup-restore` as the dom0 user and, in the
  integration tests, as root.
- Qubes OS 4.2 and older.

## About the logs and the screenshots

The script first removes six leftover test qubes that came with the image of the test system, so that their
names don't appear in the wizard's summary. In this run they were already gone, removed by an earlier run of
the same script. The published copy of the script has placeholders for their names. The published copies also have neutral names for
the directory of the test scripts and for the local container image
([publish_filter.py](scripts/publish_filter.py)). Command output is otherwise unchanged, and a marker stands
where bookkeeping lines of the test system were cut.

The dom0 of the test system normally shows the login screen. For the wizard the setup step logged the dom0 user
in automatically ([30-gui.sh](scripts/30-gui.sh), `setup`), and the cleanup step removed that setting.

The disabled-chown run edits the installed restore client for one test and puts the file back. Its hash is the
same before and after ([B-7](live/B-7-restore-chown-disabled.log)).

This record replaces the one for the first version of the PR. The fix is the same. The two integration tests
changed.

<!-- models: QubesOS/qubes-core-admin#1030 -->
## Models used for each step of QubesOS/qubes-core-admin#1030

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | a user (emanruse, QubesOS/qubes-issues#8867) |
| code | Claude Opus 5.5 (lane REPLY-8867: the five deleted lines and the test_613 line); Claude Fable 5.2 (lane w2d: integration tests and the fix commit message); Claude Opus 5.5 (this lane: the three-commit split, the removal of the assertion in commit 1, both tests commit messages) |
| verification | Claude Fable 5.2 (lane w2d: unit arms, CI commands, live run, screenshots); Claude Opus 5.5 (this lane: CI lint and unit modules on each of the three commits) |
| review | 14 Dec council (lane w2d): GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon, Gemini 4 Carbon (rounds 1-4, shape round 4), 16 Dec council (this lane): GPT 6.3 Astra (plan round 1, shape round 2, cut-only body round 1) |
| text | Claude Opus 5.5 (prose_writer.py in a clean context, model claude-opus-5-5); trailer and disclosure by Claude Opus 5.5 (this lane); cut-only round GPT 6.3 Astra |
| kind judgement | Claude Opus 5.5 (this lane): bug:mid kept (failed backup and changed file owners, no boundary crossed) |
| decision facts item | Claude Opus 5.5 (this lane, 16 Dec) |
<!-- /models: QubesOS/qubes-core-admin#1030 -->

Models used: patch by Claude Opus 5.5 and Claude Fable 5.2, verification by Claude Fable 5.2, review by GPT 6.3 Astra, Claude Opus 5.5, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Fable 5.2, status note of 18 Dec by Claude Opus 5.5 with a cut-only review by GPT 6.3 Astra.

Written with AI assistance.
