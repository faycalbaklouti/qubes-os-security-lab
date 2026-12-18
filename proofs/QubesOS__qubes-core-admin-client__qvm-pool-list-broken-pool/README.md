# qvm-pool ls lists no pool when one pool is broken (QubesOS/qubes-issues#8188)

Listing the storage pools printed an error and no pool at all on Qubes OS 4.3.2 when one configured pool could not report its info. `qvm-pool ls` failed that way, and the legacy `qvm-pool -l` ended in a traceback. With the patch the working pools are listed, the broken one shows `(error)` in the driver column, and a warning goes to stderr. The logs are [`before-8188.log`](before-8188.log), [`after-8188.log`](after-8188.log) and [`regression-8188.log`](regression-8188.log).

The report is [QubesOS/qubes-issues#8188](https://github.com/QubesOS/qubes-issues/issues/8188), filed in May 2023. No pull request was opened: on 14 December 2026 the audit stopped sending non-security changes upstream, so the patch stays in this record.

## Result

1. Create a ZFS pool `testpool` on a 20 GiB sparse loopback file, and add the Qubes pool `test-zfs` on it with `container=testpool/vms`.
2. Detach it with `zpool export testpool` and restart qubesd, so that the 30-second cache of ZFS pool sizes is empty.
3. Run the five commands of the table with the stock packages, then with the patched ones.
4. Import `testpool` again and run the normal-use checks.

| Command, with `testpool` exported | Stock 4.3.36-1 | Patched 4.3.36-2.if7 |
|---|---|---|
| `qvm-pool ls` | exit 1, no list | exit 0, list |
| `qvm-pool` (default action) | exit 1, no list | exit 0, list |
| `qvm-pool -l` (legacy) | exit 1, traceback | exit 0, list |
| `qvm-pool info vm-pool` | exit 0 | exit 0 |
| `qvm-pool info test-zfs` | exit 1 | exit 1 |

On stock, `qvm-pool ls` and `qvm-pool` print `qvm-pool: error: cannot open 'testpool': no such pool` and nothing on stdout. The legacy form ends in an unhandled `StoragePoolException` traceback. With the patch all three print the same table of four pools, with a warning on stderr and no traceback:

```text
$ qvm-pool ls
--- stdout ---
NAME          DRIVER
varlibqubes   file
linux-kernel  linux-kernel
vm-pool       lvm_thin
test-zfs      (error)
--- stderr ---
Warning: cannot get info about pool 'test-zfs': cannot open 'testpool': no such pool
[exit=0]
```

That is lines 21 to 30 of [`after-8188.log`](after-8188.log). The stock run of the same three commands is lines 27 to 65 of [`before-8188.log`](before-8188.log).

## Regression and unit tests

- Live, with the ZFS pool imported again: `qvm-pool ls`, `qvm-pool -l`, `qvm-pool drivers` and `qvm-pool info test-zfs` exit 0 with clean output. So do `add`, `info`, `set` and `remove` on a scratch `file` pool ([`regression-8188.log`](regression-8188.log)).
- Unit tests (Fedora 41, Python 3.13.9): the 3 new tests fail on `origin/main` with 3 errors. With the fix, all 19 tests in `qubesadmin.tests.tools.qvm_pool` and `qubesadmin.tests.tools.qvm_pool_legacy` pass ([`unit-8188.log`](unit-8188.log)).
- `pylint 3.3.7` rates all 4 touched files 10.00/10.

## The patch and how it was tested

The patch for QubesOS/qubes-core-admin-client is [`qubes-core-admin-client-8188.patch`](qubes-core-admin-client-8188.patch), the `git format-patch` of commit `9b69c4a87e8c6e67a9458ead79a72936c1f6daa2` (unsigned) on branch `fix/qvm-pool-list-broken-pool`. Its base is `origin/main` at `9bd168a0688eb48ff711a45994b393adcb1d9945`.

The test system runs Qubes OS 4.3.2, so the live run used a backport. The commit cherry-picks cleanly onto `origin/release4.3` at `57a4b6c6baff05217abf071452da141e5a800f33`, as `1100e85acf91a1a64fba2b7b991175bb15989882`, which was built as RPMs. The four files it touches are identical on `release4.3` and `main`: `qubesadmin/tools/qvm_pool.py`, `qubesadmin/tools/qvm_pool_legacy.py` and their two test files.

Qubes OS 4.3.2 ran as a KVM guest, with KSM on in the outer host (`mem-merge=on`). No timing is claimed: the test compares command output and exit status. OpenZFS was built for the dom0 kernel.

<details><summary>Versions and boot ID, from the headers of the stock and the patched run</summary>

The header of the stock run:

```text
$ hostname
dom0
[exit=0]
$ cat /proc/sys/kernel/random/boot_id
aee693a0-2753-4b96-8692-e8e67314f7e2
[exit=0]
$ uname -r
6.18.64-1.qubes.fc41.x86_64
[exit=0]
$ xl info | grep xen_version
xen_version            : 4.19.6
$ rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-1.fc41.noarch
python3-qubesadmin-4.3.36-1.fc41.noarch
[exit=0]
$ zfs --version
zfs-2.4.5-1
zfs-kmod-2.4.5-1
[exit=0]
```

The patched packages, from the header of the patched run:

```text
$ rpm -q qubes-core-dom0 qubes-core-admin-client python3-qubesadmin
qubes-core-dom0-4.3.53-1.fc41.noarch
qubes-core-admin-client-4.3.36-2.if7.fc41.noarch
python3-qubesadmin-4.3.36-2.if7.fc41.noarch
[exit=0]
```

</details>

## Not covered

- A policy-denied `admin.pool.Info` from a non-dom0 management qube, which raises `QubesPropertyAccessError`. The unit test `test_002_list_inaccessible_pool` covers it, but it was not tried live from a management qube.
- Bare metal, and an R4.4 dom0 with `main` installed.

## Files

The regression log shows the scratch file pool under a longer lab name.

| File | What it holds |
|---|---|
| [before-8188.log](before-8188.log) | live run with stock `4.3.36-1.fc41` |
| [after-8188.log](after-8188.log) | live run with patched `4.3.36-2.if7.fc41` |
| [regression-8188.log](regression-8188.log) | the ZFS pool imported again, and normal `qvm-pool` operations |
| [unit-8188.log](unit-8188.log) | the tests failing before the fix and passing after it, and the `pylint` output |
| [qubes-core-admin-client-8188.patch](qubes-core-admin-client-8188.patch) | `git format-patch` against `origin/main` |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
