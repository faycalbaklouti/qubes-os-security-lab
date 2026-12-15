from common import *
RAW = "/srv/qubes-lab/runs/completion-20261212/L1-e2e-dom0/raw/"
build = """# python3-qubesadmin / qubes-core-admin-client built the way they ship (rpmbuild of the repo spec, Fedora 41
# container); rebuilding v4.3.36 this way gives the same file digests as the signed 4.3.36 (except .pyc/docs).
before: signed python3-qubesadmin-4.3.36-1.fc41 + qubes-core-admin-client-4.3.36-1.fc41 (as installed)
after:  bp543 = v4.3.36 + cherry-pick of PR head 8df821b6cb0ebf9f9be50eca0ad51c50d522e22e (clean) -> 0f210489641ee4cb5893b1a13ef0c18a745e8fb7
  python3-qubesadmin-4.3.36-1.l1bp543.fc41.noarch.rpm       sha256 9f74fef172e88e0d21058a00f110d9e3e5d75451dae20dad38ba97d67f535dae
  qubes-core-admin-client-4.3.36-1.l1bp543.fc41.noarch.rpm  sha256 894ca4e49732548f94d40f24b7429e7bf4b8a87af5ca62c0b8b018078bfa9c34
# restore DisposableVM: management_dispvm set to e2e-l1-mgmtdvm for the run only (template e2e-l1-tpl = clone of
# fedora-44-xfce + signed qubes-core-admin-client-4.3.36-1.fc44, scrypt-1.3.3-1.fc44, qubes-rpm-oxide-0.2.9-1.fc44)
"""
readme = f"""# QubesOS/qubes-core-admin-client#543: end-to-end test

PR: https://github.com/QubesOS/qubes-core-admin-client/pull/543 ("backup: drop restore-only tags from restored qubes"),
head `8df821b6cb0ebf9f9be50eca0ad51c50d522e22e`, base `main`. The commit cherry-picks cleanly onto release4.3, so the
4.3.36 client + this commit was built as RPMs (the `main` client needs a 4.4 dom0). Tested 2026-12-12 14:25-14:26 UTC.

Evidence tier: live, bare metal. KSM: off in dom0.

Environment: {ENV}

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
"""
tested = """Tested on a bare-metal Qubes OS 4.3.2 machine with this commit cherry-picked onto the 4.3.36 client (clean) and built as RPMs, against the signed 4.3.36. After a `--paranoid-mode` restore of a backup whose qube is tagged `backup-restore-mgmt` during restore, the stock client left that tag on the restored qube, and the qube could call `admin.vm.List` (it listed dom0 and the other qubes). With this commit the tag is gone and the same call returns `Request refused`. Both restores exit 0 with the other tags unchanged. Raw logs and traces: <PROOF_URL>"""
write("sc543", dict(dir="QubesOS__qubes-core-admin-client__543", logs=[RAW + "logs/run-c543c.log"], readme=readme, tested=tested, build=build,
      files=[[RAW + "logs/" + f, "raw/" + f] for f in ("run-c543.log", "run-c543b.log", "dbg543.log")]))
