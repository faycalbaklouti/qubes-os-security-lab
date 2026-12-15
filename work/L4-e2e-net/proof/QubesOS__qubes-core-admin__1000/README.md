# QubesOS/qubes-core-admin#1000: disposables keep their inherited firewall after a qubesd restart (live test)

**Result: the PR fixes the bug in a live Qubes OS 4.3.2 dom0.** A disposable template had the single
firewall rule `drop`. With the stock package, its named and unnamed disposables had no `firewall.xml`, and
after a `qubesd` restart both showed `accept`; the named disposable then started with `accept` in its NetVM
and its traffic got out. With the PR, both disposables had `firewall.xml`, kept `drop` across the restart,
and the named disposable's traffic was dropped.

| Check (disposable template rule: `drop`) | Stock 4.3.53 | With #1000 |
|---|---|---|
| `firewall.xml` of the named disposable / unnamed `dispNNNN` | missing / missing | present / present |
| `qvm-firewall list` of both after `qubesd` restart | `accept` | `drop` |
| NetVM QubesDB rules after starting the named disposable | `0000 = action=accept` | `0000 = action=drop` |
| ping from the named disposable (3 sent) | 3 received, 3 left the NetVM | 0 received, 0 left |
| Regression: disposable of an unfirewalled template | no `firewall.xml`, traffic passes | no `firewall.xml`, traffic passes |
| Regression: `qvm-backup` + `qvm-backup-restore` of the named disposable (bare metal) | restore ok, `drop`, no `firewall.xml` | restore ok, `drop`, `firewall.xml` restored |

## What was tested
- PR head tested: `50ef69c4f4054eda0b85b16f1230fd767728b5b7`, as a release4.3 backport (commit
  `f43d92d3ede0d3ad692490021f7a1384f7486c6b`): the PR commit cherry-picked onto `v4.3.53`; the runtime change
  in `qubes/vm/dispvm.py` is identical to the PR head, the test file kept its 4.3 version because of an
  unrelated context conflict (`backport-equivalence.txt`).
- Built as `qubes-core-dom0-4.3.53-1.l4pr1000.fc41.noarch.rpm`, installed with `rpm -Uvh` and `qubesd`
  restarted; signed stock `qubes-core-dom0-4.3.53-1.fc41` for the "before" run and restored afterwards
  (`logs/package-swaps.txt`).
- Environment: nested Qubes OS 4.3.2 lab on AWS (KVM; KSM on in the host, not relevant to this functional
  test), Xen 4.19.6, dom0 kernel 6.18.64-1, dom0 boot_id `7f0f933a`. Throwaway qubes: `e2e-l4-up` (upstream),
  `e2e-l4-fws` (NetVM running `qubes-firewall`, stock agent 4.3.48), disposable template `e2e-l4-d10`, named
  disposable `e2e-l4-n10`, an unnamed disposable from `qvm-run --dispvm`.
- Script: `logs/sadmin.sh` case `1000`, driver `logs/runadmin.sh`.

## Not covered
- The backup/restore step inside `sadmin.sh` failed on both stock and PR because of the script (wrong
  `qvm-backup-restore` options); it was re-run separately on a bare-metal Qubes OS 4.3.2 host (KSM off, same
  RPMs) with `logs/s1000br.sh`: `logs/regression-backup-restore-baremetal.txt`. Restoring into a running
  `qubesd` gave `drop` on stock too (the restored disposable picked the rules up again); the difference is
  that the PR's `firewall.xml` is part of the backup and restored.
- `main` itself was not run (it needs a 4.4 dom0).
