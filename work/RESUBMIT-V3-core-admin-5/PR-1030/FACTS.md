# Facts: QubesOS/qubes-core-admin#1030 (revision)

Written by Claude Opus 5.5 on 16 Dec 2026 from the final diff (`final.diff`), the published proof page and the
earlier lane's records. Title unchanged: "backup: don't chown dom0 home before backup [bug:mid]".

## What breaks (visible)

- A backup that includes dom0 fails when a file in dom0 home is immutable (`chattr +i`). The reporter does
  this to lock the desktop icon positions. `qvm-backup` prints "Got empty response from qubesd", and the Qubes
  Backup wizard shows "Failed to get backup summary: insufficient permissions".
- Even asking for a backup summary with dom0 included changes the owner of root-owned files in dom0 home to
  the dom0 user.
- Reported by a user in QubesOS/qubes-issues#8867 (4.1 and 4.2, confirmed on 4.3 there).

## Cause and change (visible)

- Before qubesd reads dom0 home, it runs `sudo chown -R <user> <home>`, and chown fails on an immutable file.
- The change removes that chown (5 lines in `qubes/backup.py`).
- Why it can go, two short sentences: qubesd reads dom0 home as root. Restore already gives the restored copies
  to the dom0 user. (The 2012 history and QubesOS/qubes-issues#492 are in the fix commit's message.)
- Behaviour change a maintainer should know, visible in one sentence: the archive now stores root-owned files
  of dom0 home with their real owner; `qvm-backup-restore` still gives the restored directory to the dom0 user,
  but someone who unpacks the archive by hand sees the real owners.
- 4.3 is affected; the fix commit cherry-picks onto `release4.3` without a conflict.

## Commits (for the reader who asks; keep test names out of the visible text)

- `tests: don't expect a chown in test_613` (one assertion line removed; passes on main), then
  `backup: don't chown dom0 home before backup` (the fix, `qubes/backup.py` only, `Fixes` line), then
  `tests: back up dom0 home with root-owned and immutable files` (`test_613` now asserts that no chown runs,
  plus two integration tests). Tests are kept out of the fix commit, and each commit passes on its own.

## Testing and verification (bold spoiler: three to five plain sentences)

- Live on Qubes OS 4.3.2 running as a QEMU/KVM guest, not real hardware, with client 4.3.36 and qubes-manager
  4.3.25: the signed `qubes-core-dom0` 4.3.53, then 4.3.53 rebuilt with the change to `qubes/backup.py` and the
  two integration tests (test_613 doesn't exist in 4.3.53), then the signed package again. The branch itself (on
  main) got lint and unit runs, not a live run.
- With the signed package the backup with an immutable file exits 1 and the root-owned files change owner;
  with the change it exits 0, no owner changes, the flag stays set, and the restored copies belong to the dom0
  user with the same content; the signed package again fails the same way. Full-screen screenshots of the
  wizard's summary page (error before, summary table after) are on the proof page.
- Normal use unchanged: backup and restore of dom0 home with ordinary files and a symlink, and of a qube
  without dom0, work with both packages. Not tested: a backup to a qube as destination with dom0 included, and
  restore through the wizard.
- The new integration tests fail on the signed package (the root-owned test with `1000 != 0`, the immutable
  test with `CalledProcessError`) and pass on the rebuilt one. The `test_613` assertion fails with main's code,
  passes with the fix, and fails with the chown put back. On main and on each of the three commits, black,
  pylint and mypy exit 0, and `qubes/tests/api_admin.py` and `qubes/tests/backup.py` give 310 passed, 5 skipped.
- Proof page with full logs and screenshots: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/2244aefa063a68695c7c3dc2adcdadbc8656cbff/proofs/QubesOS__qubes-core-admin__dom0-home-chown/README.md
  (the page names the earlier single commit `8e49acd8`; the final branch has the same tree, `131973b2`).

## Decisive lines (one plain fold per run; only these lines)

Signed 4.3.53, immutable file in dom0 home:

```
$ qvm-backup --yes --passphrase-file /var/tmp/bk8867-pass.txt /var/tmp/bk8867 dom0
Backup preparation error: Got empty response from qubesd. See journalctl in dom0 for details.
### exit=1
journal: subprocess.CalledProcessError: Command '['sudo', 'chown', '-R', 'user', '/home/user']' returned non-zero exit status 1.
```

4.3.53 rebuilt with the change, the same command:

```
### exit=0
root:root 600 regular file '/home/user/bk8867-root-owned.txt'
----i---------e------- /home/user/.config/xfce4/desktop/icons.screen0-1024x768.rc
```

Signed 4.3.53 again: the same "Got empty response from qubesd" and exit 1.

Unit test with main's code:

```
E           AssertionError: Expected 'check_call' to not have been called. Called 1 times.
FAILED qubes/tests/api_admin.py::TC_00_VMs::test_613_backup_info_dom0_to_dom0_home
```

## Trailer (last lines)

```
Fixes QubesOS/qubes-issues#8867

Written with AI assistance: a user reported the bug; AI models wrote the patch and this text and ran the tests on a Qubes OS 4.3.2 test system, with no check by hand.
```

## Not in the text

The test-helper note (leftover `home-restore-*` after a failed restore), the council, lane history, test system
names, KSM. Our earlier comment on QubesOS/qubes-issues#8867 is corrected by another queue item.
