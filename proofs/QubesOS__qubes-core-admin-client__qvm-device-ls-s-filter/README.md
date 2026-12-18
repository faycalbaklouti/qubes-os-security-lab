# qvm-device ls -s lists other qubes' assignments (QubesOS/qubes-issues#9890)

Listing the device assignments of one qube lists the assignments of every qube. `qvm-pci ls -s QUBE` should list those of QUBE only. `qvm-usb` and `qvm-block` behave the same way, since all three are `qvm-device`. In this run on Qubes OS 4.3.2, the first version of the fix emptied the three listings that showed another qube's assignment, and no other listing changed. The run was on 12 and 13 December 2026, and the logs are [`logs/9890-before-stock.log`](logs/9890-before-stock.log) and [`logs/9890-after-if1lss.log`](logs/9890-after-if1lss.log).

`list_devices()` loads the assignments of all qubes on purpose, because the selected qube can be the backend of a device assigned to another qube. But it never filtered them afterwards. The fix keeps only the assignments where one of the selected qubes is the frontend or the backend. Listings without `-s`, and `-s` without a qube name, don't change. `qvm-pci ls -s dom0` still lists every PCI assignment, because dom0 is the backend of all PCI devices.

The tested fix is commit `a266483` on branch `qvm-device-ls-s-filter`, based on upstream `main` `9bd168a`: [`0001-qvm-device-list-only-the-selected-qubes-assignments.patch`](0001-qvm-device-list-only-the-selected-qubes-assignments.patch). It was opened on 13 December 2026 as [QubesOS/qubes-core-admin-client#548](https://github.com/QubesOS/qubes-core-admin-client/pull/548), whose first commit, `55c13757`, has the same tree, `c0b242f49bf5a6f79ed7b76ed9e46a5c6a87f119`. On 16 December 2026 the pull request was rebuilt with another implementation of the same fix, which filters the assignments where they are loaded, and its tests moved to a commit of their own. The [record of that version](../QubesOS__qubes-core-admin-client__548-rework/README.md) tests it.

## Result

Two throwaway qubes hold the only assignments on the system ([`logs/9890-setup.log`](logs/9890-setup.log)). The PCI test qube is an HVM that never started. It has `dom0:00_1f.3` assigned as required, an SMBus controller of the test system that nothing uses. The block test qube never started either, and it has the dom0 loop device `dom0:loop6` assigned.

| Command | Stock 4.3.36 | 4.3.36 + fix |
|---|---|---|
| `qvm-pci ls -s work` | the assignment of the PCI test qube | nothing |
| `qvm-pci ls -s sys-net` | the same line | nothing |
| `qvm-block ls -s work` | the assignment of the block test qube | nothing |
| `-s` with the test qube itself (frontend) | assignment listed | the same |
| `-s dom0` (backend) | devices and assignment listed | the same |
| the six other listings | | the same |

The frontend and backend rows used `qvm-pci ls -s` and `qvm-block ls -s`, each with the name of the test qube and with `dom0`. These are the six other listings:

```text
qvm-pci ls -s
qvm-pci ls
qvm-pci ls work
qvm-block ls -s
qvm-block ls
qvm-usb ls -s work
```

Across all 13 commands, only the three wrong lines differ between stock and the fix ([`logs/9890-before-after.diff`](logs/9890-before-after.diff)):

```text
2d1
< dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
5d3
< dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
45d42
< dom0:loop6  :6  *e2e-if1-blk (auto-attach)
```

In the logs the names of the two test qubes end in `-pci` and `-blk`, after a lab prefix.

## How it was tested

All commands ran as root in dom0: [`scripts/setup9890.sh`](scripts/setup9890.sh) once, then [`scripts/s9890.sh`](scripts/s9890.sh) on stock and on the fix.

The PR targets `main` (4.4.x), whose packages conflict with the `qubes-core-dom0` of R4.3, so the live test used a 4.3 backport. `list_devices()` is identical on `main` and on `v4.3.36`.

Stock is `qubes-core-admin-client` and `python3-qubesadmin` 4.3.36-1.fc41 from the Qubes repository, with `rpm -V` clean. 4.3.36 is the newest version in R4.3 `current` and `current-testing`, checked on 13 Dec 2026 ([`logs/repo-versions.txt`](logs/repo-versions.txt)). `release4.3` is at tag `v4.3.36` ([`logs/source-refs.txt`](logs/source-refs.txt)).

The fix is 4.3.36-1.if1lss.fc41, built with `rpmbuild` in a Fedora 41 container. Its source is `v4.3.36`, commit `57a4b6c`, plus this commit, cherry-picked as `5141614`. It was installed with `rpm -Uvh`, and `rpm -V` was clean ([`logs/install-if1lss.log`](logs/install-if1lss.log), sha256 in [`logs/rpm-sha256-and-copy.log`](logs/rpm-sha256-and-copy.log)). This build does not contain the separate fix for [QubesOS/qubes-issues#10926](https://github.com/QubesOS/qubes-issues/issues/10926). The code hunk applies to `v4.3.36` unchanged. The test hunk needed its context adjusted, because `main` has `test_006_fixed_device_class_parser` next to it and `v4.3.36` doesn't ([`scripts/resolve.py`](scripts/resolve.py), [`logs/backport-on-v4.3.36.diff`](logs/backport-on-v4.3.36.diff)).

| Item | Version |
|---|---|
| Qubes OS | 4.3.2, as a QEMU/KVM guest on a cloud host |
| dom0 boot_id | `9bccaff0-3a90-4cdf-9acb-54751700579b` |
| dom0 kernel | 6.18.64-1.qubes.fc41 |
| Xen | 4.19.6 |
| `qubes-core-dom0` | 4.3.53-1.fc41 |

KSM was on in the outer host. The listing only reads the stored assignments, so timing and memory sharing don't affect it.

## Unit tests and lint

The tests ran in a Fedora 41 container the way `run-tests` does it: editable install, `USER` set, under `xvfb-run` ([`logs/unit-summary.txt`](logs/unit-summary.txt)).

- The new `test_007_list_assignments_of_other_vms` runs `list -s test-vm2` while `test-vm3` has its own assignment. On `main` with only the test added it fails, because the output also has the line `test-vm1:dev2 any device *test-vm3 (required)`. It passes on the tested commit `a266483` and on the 4.3 backport.
- The existing `test_001_list_assigned_required` passes unchanged. There the selected qube is the frontend or the backend of each listed assignment.
- The full suite has the same 12 failing tests, 11 failures and 1 error, on `main` `9bd168a` and on the tested commit. That is 892 tests on `main`, and 893 with the new test. The 4.3 backport has the same failures as `v4.3.36`. They come from the container: the `qvm-clone` tests need `qvm-appmenus` and a local user account, and a template import test needs `rpmbuild`.
- pylint 4.2.0 as in CI, mypy 2.4.1 and black 26.12.0 report nothing new compared with `main` ([`logs/lint-compare.txt`](logs/lint-compare.txt)).

## Overlap with open PRs

Six open `qubes-core-admin-client` PRs touch `qubesadmin/tools/qvm_device.py` or its tests: [#427](https://github.com/QubesOS/qubes-core-admin-client/pull/427), [#428](https://github.com/QubesOS/qubes-core-admin-client/pull/428), [#466](https://github.com/QubesOS/qubes-core-admin-client/pull/466), [#478](https://github.com/QubesOS/qubes-core-admin-client/pull/478), [#491](https://github.com/QubesOS/qubes-core-admin-client/pull/491) and [#523](https://github.com/QubesOS/qubes-core-admin-client/pull/523). At the time of the run, `git merge-tree` gave each of them the same result with this branch as with `main`, and #466 and #478 merged cleanly with it ([`logs/merge-tree.log`](logs/merge-tree.log)).

## Not covered

- Not run on bare metal, and no device was passed through.
- The test system has no USB devices, so `qvm-usb ls -s` was checked only with no assignments. It runs the same `list_devices()` code as `qvm-pci` and `qvm-block`.
- `main` (4.4.x) was unit-tested only, not installed.

## Files

| File | What it holds |
|---|---|
| [0001-qvm-device-list-only-the-selected-qubes-assignments.patch](0001-qvm-device-list-only-the-selected-qubes-assignments.patch) | the tested commit, `a266483` |
| [logs/](logs/) | setup, both runs and their diff, build, install, unit tests, lint and the merge check |
| [scripts/](scripts/) | every script that ran |
| [traces.md](traces.md), [tested-paragraph.md](tested-paragraph.md) | the main logs as folds, and the test summary written for the PR description |

Models used: text of this page by Claude Opus 5.5, review by GPT 6.3 Astra.

Written with AI assistance.
