# qvm-remove crashes when a later qube is in use (QubesOS/qubes-issues#10926)

Removing two qubes in one command crashes with a traceback when the first removal works and the second qube is still in use. `qvm-remove A B` then ends in an `AssertionError`. With the fix on Qubes OS 4.3.2, it reports where B is used, as it does when B is removed on its own. The run was on 12 and 13 December 2026, and the logs are [`logs/10926-before-stock.log`](logs/10926-before-stock.log) and [`logs/10926-after-if1klass.log`](logs/10926-after-if1klass.log).

The cause is `QubesVM.klass` on a dom0 object whose class is not cached yet. Called on dom0, `admin.vm.List` lists all qubes, but `klass` asserted that the reply has exactly one line. In qvm-remove the first removal clears the qube list cache. `vm_dependencies()` then gets a new dom0 object as the value of `default_guivm`, and the next `refresh_cache()` reads its `klass`. The shortest reproducer on 4.3.36 is `python3 -c 'import qubesadmin; print(qubesadmin.Qubes().domains.get_blind("dom0").klass)'`, which also ends in `AssertionError`.

The fix makes `klass` take the qube's own line from the reply. The tested fix is commit `3fbec7c` on branch `vm-klass-dom0`, based on upstream `main` `9bd168a`: [`0001-vm-fix-klass-of-dom0-without-a-cached-class.patch`](0001-vm-fix-klass-of-dom0-without-a-cached-class.patch). It was opened on 13 December 2026 as [QubesOS/qubes-core-admin-client#547](https://github.com/QubesOS/qubes-core-admin-client/pull/547), whose first commit, `c12b4e7f`, has the same tree, `7a5823df38ae151edcee460e01a5cecd286c7a8c`. On 16 December 2026 the pull request was rebased and split into a fix commit with the same code change and a commit with its test. The [record of that version](../QubesOS__qubes-core-admin-client__547-rework/README.md) tests it.

## Result

The test qubes are four throwaway templates, t1 to t4, and one app qube. None was ever started.

| Check | Stock 4.3.36 | With the fix |
|---|---|---|
| remove t1 and t2, where t2 is the default template | t1 removed, then a traceback | t1 removed, then the "in use" message |
| remove t3 and t4 with `-f`, where t4 is the template of the app qube | t3 removed, then a traceback | t3 removed, then the "in use" message |
| class of dom0 in a fresh client | traceback | `AdminVM` |
| the normal-use regression set below | | same output, except the dom0 class |

Each traceback ends in `AssertionError`. The "class of dom0" row is the one-line reproducer above.

Both removal commands exit 1 before and after, as expected when a qube can't be removed. With the fix, the two "in use" messages read as follows ([`logs/10926-after-if1klass.log`](logs/10926-after-if1klass.log), lines 12 and 13, then 39 and 40):

```text
VM e2e-if1-t2 cannot be removed. It is in use as:
 - global property default_template
VM e2e-if1-t4 cannot be removed. It is in use as:
 - template for e2e-if1-app
```

<details><summary>Stock: the end of the traceback, the same for both removals and for the one-line reproducer</summary>

From [`logs/10926-before-stock.log`](logs/10926-before-stock.log), lines 43 to 47. Lines 71 to 75 and 109 to 113 are the same.

```text
  File "/usr/lib/python3.13/site-packages/qubesadmin/vm/__init__.py", line 485, in klass
    assert vm_list_data.count(b"\n") == 1
           ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError
[exit status 1]
```

</details>

In the logs the names of the test qubes carry a lab prefix before t1 to t4 and app.

## How it was run

All commands ran as root in dom0.

- [`scripts/s10926.sh`](scripts/s10926.sh) runs the steps of the issue. It creates t1 and t2, sets `default_template` to t2, and runs `echo y | qvm-remove` on both. Then come the one-line reproducer and `qvm-remove -f` on t3 and t4, with t4 used as the template of the app qube.
- [`scripts/reg10926.sh`](scripts/reg10926.sh) runs the normal-use checks, on stock and on the fix.

The PR targets `main` (4.4.x), whose packages conflict with the `qubes-core-dom0` of R4.3, so the live test used a 4.3 backport. The code change is identical in both.

Stock is `qubes-core-admin-client` and `python3-qubesadmin` 4.3.36-1.fc41 from the Qubes repository, with `rpm -V` clean ([`logs/install-if1klass.log`](logs/install-if1klass.log)). 4.3.36 is the newest version in R4.3 `current` and `current-testing`, checked on 13 Dec 2026 ([`logs/repo-versions.txt`](logs/repo-versions.txt)). `release4.3` is at tag `v4.3.36` ([`logs/source-refs.txt`](logs/source-refs.txt)).

The fix is 4.3.36-1.if1klass.fc41, built with `rpmbuild` in a Fedora 41 container. Its source is `v4.3.36`, commit `57a4b6c`, plus this commit, cherry-picked as `5c674d3`. The commit applies unchanged ([`logs/backport-on-v4.3.36.diff`](logs/backport-on-v4.3.36.diff)). It was installed with `rpm -Uvh`, and `rpm -V` was clean afterwards. The package sha256 is in [`logs/rpm-sha256-and-copy.log`](logs/rpm-sha256-and-copy.log).

| Item | Version |
|---|---|
| Qubes OS | 4.3.2, as a QEMU/KVM guest on a cloud host |
| dom0 boot_id | `9bccaff0-3a90-4cdf-9acb-54751700579b` |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| Xen | 4.19.6 |
| `qubes-core-dom0` | 4.3.53-1.fc41 |

KSM was on in the outer host. Nothing in this path depends on hardware, timing or memory sharing.

## Regression checks

These give the same output on stock and on the fix ([`logs/10926-regression-before-stock.log`](logs/10926-regression-before-stock.log), [`logs/10926-regression-after-if1klass.log`](logs/10926-regression-after-if1klass.log)):

- creating and removing an unused qube;
- removing a single qube that is in use (`- global property default_template`);
- `klass` of other qubes through the same `admin.vm.List` path: `AppVM` for `work` and `DispVM` for `sys-firewall`;
- a missing qube, which still raises `QubesVMNotFoundError`;
- `qvm-ls` and `qvm-prefs dom0 klass`.

The full diff between the two runs:

```text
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

The tests ran in a Fedora 41 container the way `run-tests` does it: editable install, `USER` set, under `xvfb-run` ([`logs/unit-summary.txt`](logs/unit-summary.txt)).

- The new `test_021_klass_dom0` fails on `main` with only the test added, with the same `AssertionError` in `klass`. It passes on the tested commit `3fbec7c` and on the 4.3 backport.
- The full suite has the same 12 failing tests, 11 failures and 1 error, on `main` `9bd168a` and on the tested commit. That is 892 tests on `main`, and 893 with the new test. The 4.3 backport has the same failures as `v4.3.36`. They come from the container: the `qvm-clone` tests need `qvm-appmenus` and a local user account, and a template import test needs `rpmbuild`.
- pylint 4.2.0 as in CI, mypy 2.4.1 and black 26.12.0 report nothing new compared with `main` ([`logs/lint-compare.txt`](logs/lint-compare.txt)).

## Overlap with open PRs

Eight open `qubes-core-admin-client` PRs touch `qubesadmin/vm/__init__.py` or `qubesadmin/tests/vm/properties.py`: [#36](https://github.com/QubesOS/qubes-core-admin-client/pull/36), [#333](https://github.com/QubesOS/qubes-core-admin-client/pull/333), [#427](https://github.com/QubesOS/qubes-core-admin-client/pull/427), [#428](https://github.com/QubesOS/qubes-core-admin-client/pull/428), [#445](https://github.com/QubesOS/qubes-core-admin-client/pull/445), [#511](https://github.com/QubesOS/qubes-core-admin-client/pull/511), [#523](https://github.com/QubesOS/qubes-core-admin-client/pull/523) and [#538](https://github.com/QubesOS/qubes-core-admin-client/pull/538). At the time of the run, `git merge-tree` gave each of them the same result with this branch as with `main`, so the branch adds no conflict ([`logs/merge-tree.log`](logs/merge-tree.log)). The audit's open [#541](https://github.com/QubesOS/qubes-core-admin-client/pull/541) changes another part of `app.py` and doesn't touch these files.

## Not covered

- Not run on bare metal. Nothing in this path depends on hardware or timing, and KSM doesn't affect it.
- `main` (4.4.x) was unit-tested only, not installed.
- A management qube or GUI domain using qubesadmin with `admin.vm.List` restricted by policy was not tested. If dom0 is hidden from such a client, `klass` on dom0 now raises `KeyError` where it raised `AssertionError` before.

## Files

| File | What it holds |
|---|---|
| [0001-vm-fix-klass-of-dom0-without-a-cached-class.patch](0001-vm-fix-klass-of-dom0-without-a-cached-class.patch) | the tested commit, `3fbec7c` |
| [logs/](logs/) | both runs, both regression runs, build, install, unit tests, lint and the merge check |
| [scripts/](scripts/) | every script that ran |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | the main logs as folds, and the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
