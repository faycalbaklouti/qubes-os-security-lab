# qubes-core-admin-client#543: a restored qube kept a restore-only tag and its Admin API access, and the PR's first version removed it

After a paranoid-mode restore with the stock client, the restored qube kept a restore-only tag, and it could list all qubes through the Admin API. The tag is `backup-restore-mgmt`. With the first version of the pull request, the restore removed that tag, and the same call was refused. The runs were on Qubes OS 4.3.2 on physical hardware on 12 December 2026, and the log is [`raw/run-c543c.log`](raw/run-c543c.log).

Security grounds: an attacker who controls a backup can make a qube restored from it keep restore-only Admin API permissions in dom0. A `--paranoid-mode` restore, which is opt-in and meant for untrusted backups, applies the tags that the backup lists. That tag grants the calls of `85-admin-backup-restore.policy` from the restored qube to dom0. One of them is `admin.vm.List`.

This page tested the commit `8df821b6cb0ebf9f9be50eca0ad51c50d522e22e` of [QubesOS/qubes-core-admin-client#543](https://github.com/QubesOS/qubes-core-admin-client/pull/543), on `main`. The pull request was later rebased and the fix rewritten. The [record of the reworked branch](../QubesOS__qubes-core-admin-client__543-rework/README.md) tests that version.

## What was run

The source qube was tagged `backup-restore-mgmt` in dom0 before `qvm-backup -d <storage qube>`, as in the PR's earlier test. So the backup's qubes.xml lists the tag. The restore code in the restore DisposableVM then sets that tag on the restored qube through `admin.vm.tag.Set`, the same call that a compromised restore DisposableVM can make. Then, in each arm, these commands ran in dom0:

```text
qubes-prefs management_dispvm e2e-l1-mgmtdvm
qvm-backup-restore --paranoid-mode --auto-close --passphrase-file pass -d e2e-l1-store /home/user/bk/qubes-backup-2026-12-12T094930
qvm-run -p e2e-l1-bk3 'qrexec-client-vm dom0 admin.vm.List'
```

Test qube names in these commands start with `e2e-`. `-bk3` is the source and restored qube, and `-store` is the storage qube.

## Result

### The restore

Both builds exited 0.

### The tags of the restored qube

| Build | Tags |
|---|---|
| stock 4.3.36 | `audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12` |
| with the PR | the same without `backup-restore-mgmt` |

### `admin.vm.List` from the restored qube (85-admin-backup-restore.policy)

| Build | Result |
|---|---|
| stock 4.3.36 | allowed: lists `dom0 class=AdminVM ...` and the other qubes |
| with the PR | `Request refused` |

Both runs leave `backup-restore-storage` on the storage qube, because the PR changes only restored qubes. The script removes that tag between runs.

Afterwards `management_dispvm` was set back to empty, and the signed 4.3.36 packages were installed again, with `rpm -V` clean. The restored qubes were removed.

## Environment

- Tested on 2026-12-12, 14:25-14:26 UTC.
- KSM was off in dom0. This functional test measures no timing or memory.
- The test machine runs Qubes OS 4.3.2 on physical hardware, with Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41 and 32 GiB.
- dom0 has the stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin and qubes-core-admin-client 4.3.36, and qubes-core-qrexec-dom0 4.3.15.
- The test qubes are based on fedora-44-xfce.

The commit cherry-picks cleanly onto release4.3. So the test used the 4.3.36 client plus this commit, built as RPMs, because the `main` client needs a 4.4 dom0.

## Earlier attempts

- [`raw/run-c543.log`](raw/run-c543.log), at 12:10, has a stock run that passed. Then the PR run failed inside the restore DisposableVM with `Corrupted backup header (hmac verification failed)`.
- [`raw/run-c543b.log`](raw/run-c543b.log) ran the PR first, then stock, and failed the same way in both arms.
- A stock run by hand afterwards passed ([`raw/dbg543.log`](raw/dbg543.log)).

The failure followed the load of the host, not the package. The restore DisposableVM decrypts with scrypt at N=2^18 and r=8, which needs 256 MiB. It started with 400 MiB. With the `memory` of the DisposableVM template raised to 1200 MiB, both arms passed. That is `raw/run-c543c.log`, the run above.

## Not covered

- The exact `main` head was not installed.
- A restore with a modified restore disposable. The backup carried the tag, and the restore disposable ran the stock client.

An earlier version of this page also listed "a backup whose qubes.xml carries the tag" as not tried. That was wrong. This run used such a backup.

## Files

- [`raw/run-c543c.log`](raw/run-c543c.log): the run on this page.
- [`raw/run-c543.log`](raw/run-c543.log) and [`raw/run-c543b.log`](raw/run-c543b.log): the earlier attempts.
- [`raw/dbg543.log`](raw/dbg543.log): the stock run by hand.
- [`traces.md`](traces.md): the traces written for the PR description.

Models used: tests by Claude Opus 5.5, text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
