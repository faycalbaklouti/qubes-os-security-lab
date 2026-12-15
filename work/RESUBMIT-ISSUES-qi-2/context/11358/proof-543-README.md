# QubesOS/qubes-core-admin-client#543: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/543 ("backup: drop restore-only tags from restored qubes"),
head `8df821b6cb0ebf9f9be50eca0ad51c50d522e22e`, base `main`. The commit cherry-picks cleanly onto release4.3, so the
4.3.36 client + this commit was built as RPMs (the `main` client needs a 4.4 dom0). Tested 2026-12-12 14:25-14:26 UTC.

Evidence tier: live, bare metal. KSM: off in dom0.

Environment: Bare-metal Qubes OS 4.3.2 test machine (Xen 4.19.6, dom0 kernel 6.18.64-1.qubes.fc41, 32 GiB), dom0 stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin/qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15; test qubes based on fedora-44-xfce.

## What was run

Lab step (as in the PR's earlier test): the source qube `e2e-l1-bk3` was tagged `backup-restore-mgmt` in dom0
before `qvm-backup -d e2e-l1-store`, so the restore code in the restore DisposableVM sets that tag on the restored
qube through `admin.vm.tag.Set`, the same call a compromised restore DisposableVM can make. Then, per arm:

```
qubes-prefs management_dispvm e2e-l1-mgmtdvm
qvm-backup-restore --paranoid-mode --auto-close --passphrase-file pass -d e2e-l1-store /home/user/bk/qubes-backup-2026-12-12T094930
qvm-run -p e2e-l1-bk3 'qrexec-client-vm dom0 admin.vm.List'
```

| | stock 4.3.36 | with the PR |
|---|---|---|
| restore | exit 0 | exit 0 |
| tags of the restored qube | `audiovm-dom0 backup-restore-mgmt created-by-disp-backup-restore guivm-dom0 restored-from-backup-at-2026-12-12` | same without `backup-restore-mgmt` |
| `admin.vm.List` from the restored qube (85-admin-backup-restore.policy) | allowed: lists `dom0 class=AdminVM ...` and the other qubes | `Request refused` |

Both runs leave `backup-restore-storage` on the storage qube `e2e-l1-store` (the PR changes only restored qubes);
the script removes it between runs.

Restore of the host state: `management_dispvm` back to empty, signed 4.3.36 packages reinstalled
(`rpm -V` clean), restored qubes removed.

## Earlier attempts

`raw/run-c543.log` (12:10) has a passing stock run, then the PR run failed inside the restore DisposableVM with
`Corrupted backup header (hmac verification failed)`; `raw/run-c543b.log` (PR first, then stock) failed the same way
in both arms, and a manual stock run afterwards (`raw/dbg543.log`) passed. The failure followed host load, not the
package: the restore DisposableVM decrypts with scrypt (N=2^18, r=8: 256 MiB) and started with 400 MiB. With the
DisposableVM template's `memory` raised to 1200 MiB both arms passed (`raw/run-c543c.log`, the run above).

## Not covered

The exact `main` head was not installed. A backup whose qubes.xml carries the tag (instead of a tag set during the
restore) was not tried.

Files: `raw/run-c543c.log` (this run), `raw/run-c543.log`, `raw/run-c543b.log`, `raw/dbg543.log`, `traces.md`.
