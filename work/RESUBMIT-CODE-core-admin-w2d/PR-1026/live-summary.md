# QubesOS/qubes-core-admin#1026, revision: what the live runs showed

Written by Claude Fable 5.2 from the raw logs named below. Every cell is read from the log of that run; nothing
is carried over from an earlier run.

## Where it ran

| | |
|---|---|
| Run 1: paranoid mode restores and probe calls | A nested Qubes OS 4.3.2 test system that other test runs share. `qubes-core-dom0` 4.3.53 and `qubes-core-admin-client` 4.3.36 in dom0, Xen 4.19.6, KSM off in dom0. The restore code in the disposable logs the line numbers of client 4.3.36. This system has `default_template` `fedora-44-xfce` and no `default_dispvm` |
| Run 2: integration test, and the named-disposable restores | A private nested Qubes OS 4.3.2 test system with the same dom0 packages and client 4.3.36 in the template of the management disposable. For the named-disposable restores `default_dispvm` was set to `default-dvm`, and reset afterwards. qubesd is stopped while the integration test runs |
| Stock package | `qubes-core-dom0-4.3.53-1.fc41.noarch.rpm` from the Qubes repository, signature checked with `rpm -K`, sha256 `a76c08f5...` |
| Rebuilt package | The same version built from tag `v4.3.53` plus the policy commit's three lines (`9d48ebd8`, tree `d594b049`), sha256 `214191c3...`. Against the stock package two files differ: the policy file and one generated man page, `qubesd-query.1.gz` (`rpm-payload-diff.txt`). The three lines are character for character those of the policy commit `e0c455bb` |
| Order | Stock, rebuilt, stock again, in both runs. Each swap was done under the system's package lock; `rpm -V` gives the same one line before and after (`/var/run/qubes` mode) |

Backups, all made with the stock package into a backup storage qube: `bk-m1` (an app qube `mail` whose template
is then removed, and an ordinary app qube `keep`), `bk-m2` (a named disposable `scan` whose disposable template
is then removed, and `keep`), `bk-k` (`keep` only). Each app qube had a marker file written before the backup.
`bk-m2` was made once in each run.

## Run 1: calls made from a qube tagged like the restore disposable

A qube `probe` got the tag `backup-restore-mgmt` and made each call with `qrexec-client-vm`.

| Call | Stock | Rebuilt | Stock again |
|---|---|---|---|
| `admin.property.Get+default_template` on dom0 | Request refused | `fedora-44-xfce` | Request refused |
| `admin.property.Get+default_dispvm` on dom0 | Request refused | answered, empty value (none is set there) | Request refused |
| `admin.property.Get+default_netvm` on dom0 | Request refused | Request refused | Request refused |
| `admin.property.Get+clockvm` on dom0 | Request refused | Request refused | Request refused |
| `admin.vm.property.Get+provides_network` on another qube | `False` | `False` | `False` |
| `admin.vm.property.Get+netvm` on another qube | Request refused | Request refused | Request refused |
| `admin.vm.notes.Get` on another qube | Request refused | Request refused | Request refused |

Refusals in the policy daemon's journal: 6, 4, 6.

## Run 1: restores

`qvm-backup-restore --paranoid-mode --auto-close -d <storage qube>` unless said otherwise.

| Case | Stock | Rebuilt | Stock again |
|---|---|---|---|
| 1. `bk-m1` with `--ignore-missing` | exit 1, `Failed to access 'default_template' property`, nothing restored, one refusal logged | exit 0. `mail` and `keep` restored, `mail` now on `fedora-44-xfce`, its marker file read back. No refusal | exit 1, same error, nothing restored, one refusal |
| 2. `bk-m1` with `--skip-broken` | exit 1, same error, nothing restored | exit 0. `keep` restored, `mail` skipped as the option says | not run |
| 3. `bk-m2` with `--skip-broken` | exit 1, `Failed to access 'default_dispvm' property`, nothing restored, one refusal | exit 0. `keep` restored and its marker file read back, `scan` skipped | not run |
| 4. `bk-m2` with `--ignore-missing` | no result: the restore in the disposable ended before it printed anything, with no refusal in the journal | exit 0. `keep` restored. `scan` not restored: that system has no default disposable template to assign | not run |
| Keep 1. `bk-k`, every template exists | exit 0, `keep` restored | exit 0, `keep` restored | not run |
| Keep 2. `bk-m1`, normal restore in dom0 with `--ignore-missing` | exit 0, both restored, `mail` on `fedora-44-xfce` | exit 0, same | not run |

## Run 2: the named disposable on a system that has a default disposable template

Asked for in council round 2: run 1 had no `default_dispvm`, and a standard installation has one. Same commands
as cases 3 and 4, in the private system with `default_dispvm` set to `default-dvm`.

| Case | Stock | Rebuilt | Stock again |
|---|---|---|---|
| D1. `bk-m2` with `--ignore-missing` | exit 1, `Failed to access 'default_dispvm' property`, nothing restored, one refusal logged (`admin.property.Get+default_dispvm`) | exit 0. `keep` restored, marker file read back. `scan` not restored: the client now gets `default-dvm`, and its next call, `admin.vm.Create.DispVM+default-dvm`, is refused ("Error restoring VM ..., skipping: Service call error: Request refused"). One refusal logged, that one | exit 1, same error as stock, one refusal |
| D2. `bk-m2` with `--skip-broken` | exit 1, same error, nothing restored, one refusal | exit 0. `keep` restored, marker file read back. `scan` skipped as broken. No refusal | not run |

So both rules are needed to end the abort, and neither restores a named disposable: that needs
`admin.vm.Create.DispVM`, which is not in this revision (`tracker-note-paranoid-restore-gaps.md`).

The policy daemon's journal for run 2 (`26-r2-policy-journal.log`): with the rebuilt package it logged
`admin.property.Get+default_dispvm: disp-backup-restore -> dom0: allowed to dom0` three times and
`admin.property.Get+default_template ... allowed to dom0` once (the integration test).

## The policy file loads

`qubes-policy-lint` exits 0 on the rebuilt package's policy file, and exits 1 with "invalid parameters" on a
file with a deliberate mistake, so the check can fail (`26-r2-policy-journal.log`). The file differs from the
stock one by the three added lines.

The policy daemon logged no policy file error in either run. It did log a traceback ending in "error calling
qrexec-policy-agent in dom0 ... Connection refused" after every refused call, with every package: the test
systems have no logged-in desktop session, so no policy agent runs to show the notification. An earlier version of
this summary said the daemon "logged no error"; that was wrong, and GPT 6.3 Astra caught it in round 2.

What the client does (`restore_info_verify()` in `qubesadmin/backup/restore.py`, client 4.3.36 and `main`
`9bd168a0`): for a qube whose template is neither on the system nor in the backup it reads
`self.app.default_dispvm` (disposables) or `self.app.default_template` (all others), and only then looks at the
options. A refused read raises `QubesPropertyAccessError`, which ends the whole restore.

## Run 2: integration test `test_020_restore_missing_template`

The file of commit `40d5aff1` (`qubes/tests/integ/backupdispvm.py`, sha256 `74571784...`), run in the private
system the way openQA runs it (qubesd stopped, as root), with `fedora-44-xfce`.

| Package | Result | Log |
|---|---|---|
| Stock | FAIL after 283 s: `qvm-backup-restore: error: Failed to access 'default_template' property`; the daemon logged the refused `admin.property.Get+default_template` from `disp-backup-restore` | `lab-private-r2/26-integ-r2-stock.log` |
| Rebuilt | ok after 311 s, no refusal logged | `lab-private-r2/26-integ-r2-rebuilt.log` |
| Stock again | FAIL after 203 s, same error, same refusal | `lab-private-r2/26-integ-r2-stock-again.log` |

Earlier runs, kept as they happened (`lab-private/26-integ-*.log`): the first form of the test (commit
`9e4bbd4a`, with the backup in a directory) gave the same fail, pass, fail. Its first stock-again attempt ended in
a test system error before the restore started (the backup storage qube took longer than 120 s to start while the
host was heavily loaded). With the rebuilt package I also started the existing `test_000_basic_backup` as a
regression check; it didn't finish within the 45 minutes I gave it and gives no result. The normal-use checks
are the two "Keep" rows of run 1 and the restored `keep` qube in every case.

## Logs

Run 1, raw: `lab-raw/26-01-setup.log`, `26-stock.log`, `26-patched.log`, `26-stock-again.log`, `26-swap.log`.
Run 2, raw: `lab-private-r2/26-integ-r2-*.log`, `26d-*.log`, `26-r2-swap-*.log`, `26-r2-policy-journal.log`,
`26-r2-Z-cleanup.log`. The raw logs name the qubes with this run's prefix (`e2e-w2d-keep` is `keep` above). `e2e-w2d-work` is `mail`
above and in the published logs, because the shared system has a qube named `work` of its own.
