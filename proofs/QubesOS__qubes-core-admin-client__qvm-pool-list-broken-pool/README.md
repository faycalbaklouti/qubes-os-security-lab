# End-to-end proof: `QubesOS/qubes-core-admin-client` fix for `QubesOS/qubes-issues#8188`

Fixes `qvm-pool ls` (and `qvm-pool` / legacy `qvm-pool -l`) aborting without listing working pools when `admin.pool.Info` fails for one configured pool.

## Commit tested

- Target PR branch (`main`): `fix/qvm-pool-list-broken-pool`
  - Commit (unsigned, ready for judge signing): `9b69c4a87e8c6e67a9458ead79a72936c1f6daa2`
  - Base (`origin/main`): `9bd168a0688eb48ff711a45994b393adcb1d9945`
- Live-tested Qubes 4.3.2 RPM backport (`release4.3`):
  - Clean cherry-pick commit: `1100e85acf91a1a64fba2b7b991175bb15989882` on `origin/release4.3` (`57a4b6c6baff05217abf071452da141e5a800f33`)
  - The modified files (`qubesadmin/tools/qvm_pool.py`, `qubesadmin/tools/qvm_pool_legacy.py`, and both test files) are identical between `release4.3` and `main`.

## Environment

- Nested Qubes OS 4.3.2 lab (`KSM on at L0`, `mem-merge=on`). Timing is not claimed; this proof verifies deterministic CLI output and exit status.
- dom0 `boot_id`: `aee693a0-2753-4b96-8692-e8e67314f7e2`
- dom0 kernel: `6.18.64-1.qubes.fc41.x86_64`
- Xen: `4.19.6`
- OpenZFS built for dom0 kernel: `zfs-2.4.5-1`, `zfs-kmod-2.4.5-1`
- Before packages (stock): `qubes-core-admin-client-4.3.36-1.fc41.noarch`, `python3-qubesadmin-4.3.36-1.fc41.noarch`, `qubes-core-dom0-4.3.53-1.fc41.noarch`
- After packages (built RPMs): `qubes-core-admin-client-4.3.36-2.if7.fc41.noarch`, `python3-qubesadmin-4.3.36-2.if7.fc41.noarch`

## Scenario

1. Create a ZFS pool `testpool` on a 20 GiB sparse loopback file and add Qubes pool `test-zfs` (`container=testpool/vms`).
2. Detach it with `zpool export testpool` and restart `qubesd` so the 30-second ZFS pool size cache is empty.
3. Run `qvm-pool ls`, `qvm-pool`, `qvm-pool -l`, `qvm-pool info vm-pool`, and `qvm-pool info test-zfs` before and after installing the patched RPMs.
4. Re-import `testpool` and run normal-use regression checks (`qvm-pool ls`, `-l`, `drivers`, `info`, `add`, `set`, `remove` on a temporary `file` pool).

## Before / After

| Command (with `testpool` exported) | Stock `4.3.36-1.fc41` | Patched `4.3.36-2.if7.fc41` |
|---|---|---|
| `qvm-pool ls` | exit 1, stdout empty, `qvm-pool: error: cannot open 'testpool': no such pool` | exit 0, lists `varlibqubes`, `linux-kernel`, `vm-pool`, `test-zfs (error)`; warning on stderr |
| `qvm-pool` (default action) | exit 1, stdout empty, same error | exit 0, same table + stderr warning |
| `qvm-pool -l` (legacy) | exit 1, unhandled `StoragePoolException` traceback | exit 0, same table + stderr warning, no traceback |
| `qvm-pool info vm-pool` | exit 0 (lists `vm-pool`) | exit 0 (unchanged) |
| `qvm-pool info test-zfs` | exit 1 (`cannot open 'testpool': no such pool`) | exit 1 (unchanged; explicit query still fails) |

## Regression and unit tests

- Live regression after `zpool import`: `qvm-pool ls`, `qvm-pool -l`, `qvm-pool drivers`, `qvm-pool info test-zfs`, and `add`/`info`/`set`/`remove` on a scratch `file` pool all exited `0` with clean output (`regression-8188.log`).
- Unit tests (Fedora 41, Python 3.13.9): the 3 new tests fail on `origin/main` (3 errors) and all 19/19 tests in `qubesadmin.tests.tools.qvm_pool` and `qubesadmin.tests.tools.qvm_pool_legacy` pass with the fix; `pylint 3.3.7` rates all 4 touched files `10.00/10` (`unit-8188.log`).

## Not covered

- Policy-denied `admin.pool.Info` from a non-dom0 management qube (`QubesPropertyAccessError`) was verified by unit test `test_002_list_inaccessible_pool`, not live from a management qube.
- Tested on a nested Qubes 4.3.2 lab (`release4.3` RPM) rather than bare metal or an R4.4 `main` dom0 install.

## Raw files

- `before-8188.log` — stock `4.3.36-1.fc41` live run
- `after-8188.log` — patched `4.3.36-2.if7.fc41` live run
- `regression-8188.log` — re-imported ZFS pool and normal `qvm-pool` operations
- `unit-8188.log` — pre-fix failing tests, post-fix passing tests, and `pylint` output
- `qubes-core-admin-client-8188.patch` — exact `git format-patch` against `origin/main`
