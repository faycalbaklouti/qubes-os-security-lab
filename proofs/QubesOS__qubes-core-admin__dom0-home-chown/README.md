# dom0 backup fails with an immutable file in dom0 home (QubesOS/qubes-issues#8867)

A backup that includes dom0 fails when any file in dom0's home directory has the immutable flag (`chattr +i`).
Before anything else, `Backup` in `qubes-core-admin` runs `sudo chown -R <user> <home>`. That chown fails on an
immutable file even when the file already belongs to the user. The `CalledProcessError` isn't a `QubesException`,
so qubesd drops the connection and the client gets an empty reply: `qvm-backup` prints "Got empty response from
qubesd", and the Qubes Backup wizard shows "Failed to get backup summary: insufficient permissions". The same chown
also changes the owner of every root-owned file in dom0's home whenever a backup with dom0 is prepared, even when
the backup then fails, and even when the wizard only asks for the summary.

The fix removes the chown (5 lines). Nothing in today's backup needs it, and restore already gives the restored
files to the user.

| | |
|---|---|
| Commit | `515a5bc9` "backup: don't chown dom0 home before backup" on `main` at `e4f81ba1` ([patch](patches/0001-backup-don-t-chown-dom0-home-before-backup.patch)); cherry-picks cleanly onto `release4.3` (`d092db8b`) |
| Changed | `qubes/backup.py` (5 lines removed), `qubes/tests/api_admin.py` (`test_613` now expects no `check_call`), `qubes/tests/integ/backup.py` (`test_102_backup_dom0_root_owned_file`, `test_103_backup_dom0_immutable_file`) |

## Why the chown was there, and why it can go

| When | Commit | What |
|---|---|---|
| 2012-05-01 | `b771cb9f` "dom0/qvm-backup: chown user dir before backup (#492)" | `qvm-backup` ran as the dom0 user, so its tar could not read root-owned files in the home (QubesOS/qubes-issues#492: ".bash_history is owned by root ... because of frequent use of sudo bash"). The fix made every file in the home user-owned before the backup. |
| 2013-02-27 | `52dbedaa` "dom0/backup-restore: chown dom0 home after restore" | Restore sets the owner of the restored home to the local user, because the UID can differ between the backup and the restore system. This lives on in `qubesadmin/backup/restore.py` `_handle_dom0()` (`sudo chown -R <user> ~/home-restore-<date>`). |
| 2016-03 | `e0686e1e`, `3fb07543` | Backup moved into qubesd (core3). The chown came along unchanged, and `sudo` now runs from root. |
| today | `e4f81ba1` (`main`) | qubesd runs as root (`systemctl show qubesd -p User` is empty, `ps` shows `root`), and it starts the dom0-home `tar -Pc ... user` itself, so tar reads root-owned files without help. |

So the backup-side chown no longer protects anything. Reading works because tar runs as root. The restored files
belong to the user because restore runs as the user (tar can't create root-owned files then) and also runs its own
chown. The mutant run below shows the archive now keeps the real owner and that restore's chown is what fixes it.

## Live test

Environment: private nested Qubes OS 4.3.2 lab (QEMU/KVM, KSM on at L0; KSM off in the lab's dom0), one dom0 boot
for the whole run (`boot_id 09b6c594-1984-48ef-bcc9-2797a695d129`, printed at the top of every log).

| Package | Version |
|---|---|
| Qubes release | 4.3.2 (R4.3), dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6-7 |
| `qubes-core-dom0` (stock) | 4.3.53-1.fc41, signed package from yum.qubes-os.org (`rpm -K`: digests signatures OK), the newest in `current`; `security-testing` has no newer one |
| `qubes-core-dom0` (patched) | 4.3.53-1.fix8867.fc41: the `v4.3.53` tag plus this change, built with the repo's own spec in a Fedora 41 container ([build-rpm.sh](scripts/build-rpm.sh)) |
| `qubes-core-admin-client`, `python3-qubesadmin` | 4.3.36-1.fc41 (newest) |
| `qubes-manager` | 4.3.25-1.fc41 |
| `coreutils`, `tar` | 9.5-12.fc41, 1.35-4.fc41 |

The two `qubes-core-dom0` builds differ only in `qubes/backup.py` (the removed chown), `qubes/tests/integ/backup.py`
(the new tests) and the build date inside one gzipped man page ([rpm-content-diff.log](live/rpm-content-diff.log)).
Each package swap took the lab's `/root/e2e/LOCK`, restarted qubesd and checked the installed `backup.py` hash
([B-0-swap.log](live/B-0-swap.log), [C-0-swap.log](live/C-0-swap.log)).

The scenario ran as the dom0 user `user` ([lab.sh](scripts/lab.sh)), with these files in `/home/user`:

| File | Owner | Why |
|---|---|---|
| `.config/xfce4/desktop/icons.screen0-1024x768.rc` | `user:user`, `chattr +i` | the reporter's case (only in the "immutable" runs) |
| `r8867-root-owned.txt` (mode 600), `r8867-root-dir/`, `r8867-root-dir/inner.txt` | `root:root` | leftovers like those `sudo bash` leaves |
| `r8867-ordinary.txt`, `r8867-link -> r8867-ordinary.txt` | `user:user` | ordinary file and symlink |

## Results (three arms)

| Step (dom0 home has the immutable file unless noted) | 4.3.53 (stock) | 4.3.53 + this change | stock 4.3.53 reinstalled |
|---|---|---|---|
| Wizard summary call (`admin.backup.Info` with the wizard's temporary profile, [info_as_manager.py](scripts/info_as_manager.py)) | empty reply, `QubesDaemonAccessError`; the root-owned files became `user:root` | summary returned (`dom0 \| User home`); files unchanged | empty reply; the root-owned files became `user:root` again |
| Qubes Backup wizard on the lab display | "Failed to get backup summary: insufficient permissions" | summary table | "Failed to get backup summary: insufficient permissions" |
| `qvm-backup --yes --passphrase-file ... /var/tmp/r8867-bk dom0` | exit 1, "Got empty response from qubesd"; qubesd log: `CalledProcessError` from `chown -R`; the root-owned files became `user:root` | exit 0; files unchanged, immutable flag kept | exit 1, same error and the same owner change |
| `qvm-backup-restore` of that backup, as `user` | (no backup) | exit 0; every restored copy `user:user` with the same content; the copy has no `i` flag | (no backup) |
| No immutable file: `qvm-backup`, then `qvm-backup-restore` | both exit 0; the backup changed the originals to `user:root`; copies `user:user` | both exit 0; originals still `root:root`; copies `user:user` | both exit 0; originals changed to `user:root` again; copies `user:user` |
| Integration tests `test_100` to `test_103` | `test_102` FAIL (`1000 != 0`: the backup chowned the original), `test_103` ERROR (`CalledProcessError`), the other two ok | all 4 ok | same as stock |
| `test_102` with restore's own chown disabled | | FAIL (`0 != 1000`: the restored copy is root-owned) | |

Logs: [A-1-info](live/A-1-info.log), [A-2-backup-immutable](live/A-2-backup-immutable.log),
[A-3-backup-root-owned](live/A-3-backup-root-owned.log), [A-4-nodom0](live/A-4-nodom0.log),
[A-5-integ](live/A-5-integ.log), [A-6-gui](live/A-6-gui.log); the same names with `B-` for the patched arm, plus
[B-7-mutant](live/B-7-mutant.log); `C-1` to `C-3`, `C-5` and `C-6` for the reverted arm; [Z-cleanup](live/Z-cleanup.log).
The same steps in one place, as they would sit under a PR: [traces.md](traces.md).

At the end, `qubes-core-dom0` was the signed 4.3.53-1.fc41 again and `rpm -V qubes-core-dom0` showed only the
`/var/run/qubes` mode drift that was there before the test. The mutant run's `qubesadmin/backup/restore.py` was
put back byte for byte (same sha256), but its recompiled `.pyc` differs from the packaged one. The lab was deleted
afterwards ([lab-teardown.log](live/lab-teardown.log)).

Screenshots (whole lab display, 1280x800, QMP `screendump`; the wizard was opened with a saved profile and moved
to its summary page with two `Alt+N` key presses, [gui.sh](scripts/gui.sh)):

| Stock 4.3.53 | With the fix | Stock 4.3.53 reinstalled |
|---|---|---|
| ![before](screenshots/before-4.3.53-wizard-summary.png) | ![after](screenshots/after-fix-wizard-summary.png) | ![reverted](screenshots/reverted-4.3.53-wizard-summary.png) |

## Must keep working

These checks were in the lab script before the patched run started, and each one ran with the patched package.

| Behaviour the changed code also serves | Check | Result with the fix |
|---|---|---|
| Backup and restore of dom0 home with ordinary files and symlinks | `qvm-backup ... dom0`, then `qvm-backup-restore` as `user`; `stat` and `cmp` of the restored copies | both exit 0; `r8867-ordinary.txt` identical, `r8867-link -> r8867-ordinary.txt` restored as a symlink |
| Backup and restore of dom0 home with root-owned files | same, with `r8867-root-owned.txt` (600) and `r8867-root-dir/` owned by root | both exit 0; originals still `root:root`; copies `user:user` and identical |
| Restored files belong to the user in `home-restore-*` | `find home-restore-* ! -user user`; `test_102`/`test_103` restored-owner checks | nothing owned by anyone else; both tests pass |
| Backups without dom0 | `qvm-backup` of a throwaway AppVM, `qvm-remove`, `qvm-backup-restore`, `qvm-ls` | both exit 0, `e2e-reply8867-vm\|AppVM\|fedora-44-xfce\|red` restored (same as on stock) |
| Backup summary in the Qubes Backup wizard | the wizard's `admin.backup.Info` call, and the real wizard on the lab display | summary returned and shown (screenshot) |
| Refusing to back up dom0 home into itself | `test_101_backup_dom0_to_dom0_home`, unit `test_613` | pass in every arm |

## Integration tests (the test asked for on the issue)

`test_102_backup_dom0_root_owned_file` and `test_103_backup_dom0_immutable_file` put a root-owned file (mode 600) or
a user-owned immutable file into dom0's home, back up dom0 to `/var/tmp/test-backup`, restore dom0's home with
`qubesadmin.backup.restore` into `~/home-restore-<date>` (which the test removes), and check that the original file
is unchanged and the restored copy belongs to the dom0 user with the same content. They ran in the lab dom0 the
way openQA runs integration tests (qubesd stopped, tests as root), from the same test file in all three arms
([test file](scripts/test_integ_backup_8867.py), [runner](scripts/run_integ.py)), next to the existing `test_100`
and `test_101`.

## Unit tests and lint

Fedora container with the packages of the repo's `checks:tests` and lint jobs; commit `1261a8b8`, which has the
same tree as `515a5bc9` (only the commit message changed).

| Run | `qubes/backup.py` from | Result |
|---|---|---|
| `pytest -k backup qubes/tests/api_admin.py qubes/tests/backup.py` | `main` (`e4f81ba1`), new tests | 1 failed, 27 passed: `test_613` "Expected 'check_call' to not have been called. Called 1 times. Calls: [call(['sudo', 'chown', '-R', 'user', '/tmp/...'])]" |
| same | this change | 27 passed |
| same | this change with the `backup.py` hunk reverted | 1 failed, 27 passed (same `test_613` failure) |
| `black -l80 --check` on the 3 changed files | this change | 3 files would be left unchanged |
| `pylint` (repo `.pylintrc`) on the 3 changed files | this change | 10.00/10 |

Logs: [unit/unit-three-arms.log](unit/unit-three-arms.log), [unit/lint-and-unit-branch.log](unit/lint-and-unit-branch.log).

## Not covered

- Real hardware: the run used a nested lab (QEMU/KVM, KSM on at L0). Nothing here depends on timing or memory.
- Backups to a qube (`qvm-backup -d <qube>`) with dom0 included: the changed code runs before the destination is
  used, and the dom0-home tar is the same for both destinations; only a dom0 directory was used here.
- Restore through the Qubes Manager restore wizard: restore ran with `qvm-backup-restore` as `user` and, in the
  integration tests, with `qubesadmin.backup.restore` as root. Both use the same `_handle_dom0()`.
- Qubes OS 4.2 and older (4.2 is end of life).
- openQA itself: the new integration tests ran in the lab dom0 the way openQA runs them.
- The wizard's first page selects every qube that has `include_in_backups`. Before the patched screenshot, six
  leftover internal test qubes were removed from the throwaway lab so that their names don't appear in the summary.
  The not-selected-qube lists in the logs are trimmed for the same reason.

## Runs that went wrong (harness slips, kept for completeness)

Four first attempts in [live/attempts](live/attempts) failed because of the test harness, not the product. Each
step was rerun after the fix, and those reruns are the logs above.

| Log | What went wrong | Fix |
|---|---|---|
| `A-1-info.first-attempt-unreadable-script.log` | the helper that calls `admin.backup.Info` lived under `/root`, so `user` couldn't run it | copied it to `/var/tmp` |
| `A-5-integ.first-attempt-loader-error.log` | `python3 -m unittest <name>` can't load single `qubes.tests` methods (`missing 1 required positional argument: 'self'`) | a small runner that builds `TC_00_Backup(<name>)` |
| `A-5-integ.second-attempt-fixture-left-immutable-file.log` | the scenario's immutable file was still in dom0 home, so on 4.3.53 even the existing `test_100` errored with the same chown failure | the integration step now removes the scenario files first |
| `A-6-gui.first-attempt-wrong-xauthority.log` | `xdotool` used `~/.Xauthority`, but lightdm keeps it in `/run/lightdm/user/xauthority` | used the session's `XAUTHORITY` |

The lab dom0's first boot also stopped in emergency mode because `/boot` appeared after systemd's device timeout
under host load; Ctrl-D continued the boot. The lab was deleted after the run.
