# qubes-core-admin-client: `Pool.ephemeral_volatile` is `True` for every pool

The Python client says that every storage pool encrypts its volatile volumes with an ephemeral key. On Qubes OS 4.3.2 the property `qubesadmin.storage.Pool.ephemeral_volatile` was `True` for `vm-pool`, although `qvm-pool info` prints `False` for it. With the patch the property matches `qvm-pool info`. The runs were on bare metal on 12 December 2026, and the logs are [`bare-metal/f05-before-stock.log`](bare-metal/f05-before-stock.log) and [`bare-metal/f05-after-patched.log`](bare-metal/f05-after-patched.log).

The property returns `bool(self.config['ephemeral_volatile'])`. The value comes from `admin.pool.Info` as the string `'False'` or `'True'`, and `bool('False')` is `True`. `Volume` in the same file already compares with `== 'True'`, and the patch in [`patch/`](patch/) does the same and adds a test.

No code in the Qubes repositories reads this property today, and `qvm-pool info` prints the raw config. So only third-party scripts that use the Python API see the wrong value. No security impact.

Not sent upstream: the maintainers asked for fewer pull requests of higher value.

## Result

dom0 creates a test pool with `-o ephemeral_volatile=True` and later changes it with `qvm-pool set ... -o ephemeral_volatile=False`. The comparison uses stock `python3-qubesadmin-4.3.36-1` and the patched package.

| Pool | `qvm-pool info` | Stock | Patched |
|---|---|---|---|
| `vm-pool` | False | True | False |
| test pool | True | True | True |
| test pool, after `set` | False | True | False |

The property for the two standing pools, as [`scripts/t05.py`](scripts/t05.py) prints it. Stock (lines 13 and 14 of the stock log):

```text
vm-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=True
varlibqubes: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=True
```

Patched (the same lines of the patched log):

```text
vm-pool: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=False
varlibqubes: config['ephemeral_volatile']='False'  Pool.ephemeral_volatile=False
```

`qvm-pool add`, `info`, `set` and `remove` each exit 0 on stock and with the patch.

The new unit test fails on unpatched `main` (`9bd168a`) with `True is not False`. With the patch, `qubesadmin.tests.storage` passes all 30 tests ([`unit/f05-client-main-before-after.log`](unit/f05-client-main-before-after.log)). Together with the `qvm_pool` tool tests, 38 tests pass ([`unit/f05-after-client-main-patched.log`](unit/f05-after-client-main-patched.log)).

## How it was tested

The runs were on bare-metal Qubes OS 4.3.2 with Xen 4.19.6 and dom0 kernel 6.18.66-2.qubes.fc41, all in one dom0 boot (`boot_id ef0697c8-6fe4-404b-a5cb-a2e10a927de9`). KSM was off in dom0, as every log header records (`/sys/kernel/mm/ksm/run` = 0), though nothing in this check depends on timing or memory.

The stock packages were `qubes-core-dom0-4.3.53-1.fc41`, `qubes-usb-proxy-dom0-4.3.6-1.fc41`, `python3-qubesadmin-4.3.36-1.fc41` and `qubes-core-admin-client-4.3.36-1.fc41`. The Qubes release key `1c3d9b627f3fada4` signed them ([`bare-metal/swap-in.log`](bare-metal/swap-in.log)). The patched packages were built from the same release tags plus the patch in this folder, with the release suffixes `u2vusb`, `u2vcore` and `u2vcli`. The build script and the RPM checksums are in [`scripts/`](scripts/).

All four patched packages were installed together from 16:30:41 to 16:32:55 UTC, and the stock packages were reinstalled afterwards. Then `rpm -V` showed nothing beyond the baseline from before the swap, and qubesd was active ([`bare-metal/swap-out.log`](bare-metal/swap-out.log)).

The same swap served other checks, which used throwaway app qubes. This check uses only the pools. The original record says those qubes were based on a Fedora 44 template and removed afterwards. The swap-out log ends before the removal and still lists three of them.

The logs show the test pool and the test qubes under longer lab names, and the name of the lab host is replaced by "bare-metal host 2".

## Files

| File | What it holds |
|---|---|
| [bare-metal/f05-before-stock.log](bare-metal/f05-before-stock.log) | stock run |
| [bare-metal/f05-after-patched.log](bare-metal/f05-after-patched.log) | patched run |
| [bare-metal/swap-in.log](bare-metal/swap-in.log), [bare-metal/swap-out.log](bare-metal/swap-out.log) | the package swap and the return to stock |
| [unit/](unit/) | the unit test before and after |
| [patch/](patch/) | the patch for `main` and for `v4.3.36` |
| [scripts/](scripts/) | [`t05.py`](scripts/t05.py), which prints the property, and the build script and checksums |
| [traces.md](traces.md) | the runs as folds |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
