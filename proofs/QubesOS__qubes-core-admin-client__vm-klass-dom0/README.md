# qvm-remove crashes when a later qube is in use (QubesOS/qubes-issues#10926)

`qvm-remove A B` crashes with an `AssertionError` traceback when removing A works and B is still in use. It should print where B is used, as it does when B is removed on its own.

The cause is `QubesVM.klass` on a dom0 object whose class is not cached yet. Called on dom0, `admin.vm.List` lists all qubes, but `klass` asserted that the reply has exactly one line. In qvm-remove the first removal clears the qube list cache, `vm_dependencies()` then gets a new dom0 object as the value of `default_guivm`, and the next `refresh_cache()` reads its `klass`. The shortest reproducer on 4.3.36 is `python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("dom0").klass)'`, which also ends in `AssertionError`.

The fix makes `klass` take the qube's own line from the reply. It is commit `3fbec7c` on branch `vm-klass-dom0`, based on upstream `main` `9bd168a`: [0001-vm-fix-klass-of-dom0-without-a-cached-class.patch](0001-vm-fix-klass-of-dom0-without-a-cached-class.patch).

## Result

| Check | 4.3.36 (stock) | 4.3.36 + fix |
|---|---|---|
| `qvm-remove e2e-if1-t1 e2e-if1-t2`, t2 is `default_template` | t1 removed, then `AssertionError` traceback | t1 removed, then `VM e2e-if1-t2 cannot be removed. It is in use as: - global property default_template` |
| `qvm-remove -f e2e-if1-t3 e2e-if1-t4`, t4 is the template of `e2e-if1-app` | t3 removed, then `AssertionError` traceback | t3 removed, then `- template for e2e-if1-app` |
| `get_blind("dom0").klass` in a fresh `qubesadmin.Qubes()` | `AssertionError` | `AdminVM` |
| Normal-use regression set (below) | | same output, except the dom0 `klass` line above |

Both removal commands exit with status 1 before and after, as expected when a qube can't be removed.

## Environment

- Qubes OS 4.3.2 in a nested lab (QEMU/KVM on an AWS host, KSM on at L0), dom0 boot_id `9bccaff0-3a90-4cdf-9acb-54751700579b`, dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6, `qubes-core-dom0` 4.3.53-1.fc41.
- Before: `qubes-core-admin-client` and `python3-qubesadmin` 4.3.36-1.fc41 from the Qubes repository, `rpm -V` clean. 4.3.36 is the newest version in R4.3 `current` and `current-testing` (checked 13 Dec 2026, [logs/repo-versions.txt](logs/repo-versions.txt)), and `release4.3` is at tag `v4.3.36` ([logs/source-refs.txt](logs/source-refs.txt)).
- After: 4.3.36-1.if1klass.fc41, built with `rpmbuild` in a Fedora 41 container from `v4.3.36` (`57a4b6c`) plus this commit cherry-picked as `5c674d3` (it applies unchanged, see [logs/backport-on-v4.3.36.diff](logs/backport-on-v4.3.36.diff)). Installed with `rpm -Uvh`; `rpm -V` clean afterwards. Package sha256: [logs/rpm-sha256-and-copy.log](logs/rpm-sha256-and-copy.log), install: [logs/install-if1klass.log](logs/install-if1klass.log).
- The PR itself targets `main` (4.4.x), whose packages conflict with R4.3's `qubes-core-dom0`, so the live test used the 4.3 backport. The code change is identical in both.

## How it was run

All commands ran as root in dom0. The test qubes are throwaway templates and one AppVM, never started:

- [scripts/s10926.sh](scripts/s10926.sh): the issue's steps. Creates `e2e-if1-t1` and `e2e-if1-t2`, sets `default_template` to t2, runs `echo y | qvm-remove e2e-if1-t1 e2e-if1-t2`, then the one-line reproducer, then the same removal with t4 used as the template of `e2e-if1-app`.
- [scripts/reg10926.sh](scripts/reg10926.sh): normal-use checks, run on stock and on the fix.

Logs: [before](logs/10926-before-stock.log), [after](logs/10926-after-if1klass.log), [regression before](logs/10926-regression-before-stock.log), [regression after](logs/10926-regression-after-if1klass.log).

## Regression checks

Creating and removing an unused qube, removing a single in-use qube (`- global property default_template`), `klass` of `work` (AppVM), `sys-firewall` (DispVM) and a missing qube (`QubesVMNotFoundError`) through the same `admin.vm.List` path, `qvm-ls` and `qvm-prefs dom0 klass` give the same output on stock and on the fix. The full diff between the two runs:

```
1,3c1,3
< ### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-12T23:59:38Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
< qubes-core-admin-client-4.3.36-1.fc41.noarch
< python3-qubesadmin-4.3.36-1.fc41.noarch
---
> ### host=dom0 boot_id=9bccaff0-3a90-4cdf-9acb-54751700579b date=2026-12-13T00:01:25Z (nested Qubes OS 4.3.2 lab, KSM on at L0)
> qubes-core-admin-client-4.3.36-1.if1klass.fc41.noarch
> python3-qubesadmin-4.3.36-1.if1klass.fc41.noarch
23,24c23,24
< AssertionError
< [exit status 1]
---
> AdminVM
> [exit status 0]
```

## Unit tests and lint

Run in a Fedora 41 container the way `run-tests` does it (editable install, `USER` set, `xvfb-run`), see [logs/unit-summary.txt](logs/unit-summary.txt):

- The new `test_021_klass_dom0` fails on `main` with only the test added (the same `AssertionError` in `klass`) and passes on the PR head `3fbec7c` and on the 4.3 backport.
- The full suite (893 tests) has the same 12 failures on `main` `9bd168a` and on the PR head; the 4.3 backport has the same failures as `v4.3.36`. They come from the container: `qvm-clone` tests need `qvm-appmenus` and a local user account, and a template import test needs `rpmbuild`.
- pylint 4.2.0 as in CI, mypy 2.4.1 and black 26.12.0 report nothing new compared with `main`: [logs/lint-compare.txt](logs/lint-compare.txt).

## Overlap with open PRs

Eight open `qubes-core-admin-client` PRs touch `qubesadmin/vm/__init__.py` or `qubesadmin/tests/vm/properties.py` (#36, #333, #427, #428, #445, #511, #523, #538). `git merge-tree` gives each of them the same result with this branch as with `main`, so the branch adds no conflict: [logs/merge-tree.log](logs/merge-tree.log). Our open #541 changes another part of `app.py` and doesn't touch these files.

## Not covered

- Not run on bare metal. Nothing in this path depends on hardware or timing, and KSM doesn't affect it.
- The `main` branch (4.4.x) was tested by unit tests only, not installed in the lab (see above).
- A management qube or GUI domain using qubesadmin with `admin.vm.List` restricted by policy was not tested. If dom0 is hidden from such a client, `klass` on dom0 now raises `KeyError` where it raised `AssertionError` before.
