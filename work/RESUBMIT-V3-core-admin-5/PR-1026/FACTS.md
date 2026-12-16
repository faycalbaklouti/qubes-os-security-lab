# Facts: QubesOS/qubes-core-admin#1026 (revision)

Written by Claude Opus 5.5 on 16 Dec 2026 from the final diff (`final.diff`), the published proof page and the
earlier lane's records. Title: "Allow reading default templates in paranoid mode restore [bug:high]".

## What breaks (visible)

- A paranoid mode restore (`qvm-backup-restore --paranoid-mode`) aborts and restores nothing if a qube's
  template is missing from both the backup and the system.
- `--ignore-missing` and `--skip-broken` don't help: the restore fails with "Failed to access
  'default_template' property" (or `'default_dispvm'` for a named disposable) before it looks at them.
- One missing template costs the whole restore, also the qubes whose templates exist. Example: a backup of app
  qubes restored on a new installation whose templates have other names.
- Reported by a user in QubesOS/qubes-issues#8481 (labels `P: major`, `affects-4.3`).

## Cause and change (visible)

- In paranoid mode the restore runs in a disposable, and `85-admin-backup-restore.policy` lists the Admin API
  calls that disposable may make.
- For a qube with a missing template, the restore reads `default_template`, or `default_dispvm` for a
  disposable, before it applies either option. The policy refuses that read, and the refusal ends the restore.
- The change: allow the restore disposable to read `default_template` and `default_dispvm` from dom0 (two rule
  lines and a comment).
- The restore disposable can already list every qube; the two reads tell it which of them are the defaults.
- Limit, visible in one sentence: the restore still skips a named disposable whose disposable template is
  missing, because the policy denies creating disposables. The rest of the backup is restored.

## Commits (for the reader who asks)

- `Allow reading default templates in paranoid mode restore` (policy, +3), then `tests: paranoid mode restore
  with a missing template` (integration test `test_020_restore_missing_template` in
  `qubes/tests/integ/backupdispvm.py`, +26). Only the policy commit cherry-picks onto `release4.3`: the 4.3 test
  helper doesn't pass options on to the restore. 4.3 is affected.

## Testing and verification (bold spoiler: three to five plain sentences)

- Live on Qubes OS 4.3.2 test systems running as QEMU/KVM guests, not real hardware, with client 4.3.36: the
  signed `qubes-core-dom0` 4.3.53, then 4.3.53 rebuilt with the three policy lines (the package payload differs
  only in the policy file and a man page date), then the signed package again. The branch itself (on main) got
  lint and unit runs, not a live run.
- With the signed package both options exit 1 with the error and restore nothing; with the change
  `--ignore-missing` restores both qubes, the one with the missing template on the default template, and
  `--skip-broken` restores the other qube and skips that one; the signed package again fails the same way. The
  same holds for `default_dispvm` with a named disposable.
- Normal use unchanged: a paranoid restore where every template exists, and a normal restore in dom0, succeed
  with both packages. Reads of `default_netvm` and `clockvm`, another qube's `netvm` and another qube's notes
  stay refused for the restore disposable.
- The integration test fails on the signed package, passes on the rebuilt one, and fails again. On main, black,
  pylint and mypy and four unit test modules (api_admin, ext_admin, ext_gui, backup: 328 passed, 5 skipped)
  pass on the policy commit alone and on both commits. The existing `test_000_basic_backup` didn't finish
  within 45 minutes on the test system and gives no result.
- Proof page with full logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/f8afe7f90c7385a446299ef06538b181b363c753/proofs/QubesOS__qubes-core-admin__paranoid-restore-policy/README.md

## Decisive lines (one plain fold per run; only these lines)

Signed 4.3.53, `--ignore-missing`:

```
$ qvm-backup-restore --verbose --paranoid-mode --auto-close --ignore-missing -d backup-store --passphrase-file /root/proof/pass /home/user/bk-m1/qubes-backup-2026-12-14T155426
qvm-backup-restore: error: Failed to access 'default_template' property
exit code: 1
```

4.3.53 rebuilt with the two rules, the same command:

```
qubesadmin.backup: vm=mail orig_template=oldtpl -> default_template=fedora-44-xfce
qubesadmin.backup: -> Restoring keep...
qubesadmin.backup: -> Restoring mail...
exit code: 0
```

Signed 4.3.53 again: the same error and exit code 1 (`live/04-stock-again.log`).

Integration test (`test_020_restore_missing_template`): signed fails with "qvm-backup-restore: error: Failed to
access 'default_template' property"; rebuilt passes; signed again fails the same way.

## Trailer (last lines)

```
Fixes QubesOS/qubes-issues#8481

Written with AI assistance: a user reported the bug; AI models wrote the patch and this text and ran the tests on Qubes OS 4.3.2 test systems, with no check by hand.
```

## Not in the text

The dropped rules of the first version (disposable creation, notes, tag reads), the council, the lane history,
test system names, KSM.
