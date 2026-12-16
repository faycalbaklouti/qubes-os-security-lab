# qubes-core-admin-client#548: list only the selected qubes' device assignments

Listing the device assignments of one qube shows the assignments of every qube. This page holds the test record for the fix in https://github.com/QubesOS/qubes-core-admin-client/pull/548.

The branch is rebased on `main` e0746d6 and has two commits:

- `887f1f4` qvm-device: list only the selected qubes' assignments
- `d715785` tests: check qvm-device list -s with unrelated assignments

Tree of the final branch: `dfe11166f22d1c088b3d47a8f38ae51d4cce5453`.

## What breaks

`qvm-pci ls -s QUBE` lists the assignments of all qubes, not only those of QUBE. The block and USB listings run the same code (QubesOS/qubes-issues#9890). Commit 922bce8 (Oct 2024) made the listing load assignments with an empty qube list. That finds a selected qube that is the backend of a device assigned elsewhere, but it drops the selection.

The fix passes the selected qubes again. The loader still reads the assignments of all qubes. It keeps an assignment when a selected qube holds it or is the backend of its device.

## Live test (16 Dec, this code)

The test ran on Qubes OS 4.3.2 in a KVM guest. Its dom0 had the stock 4.3.36 client packages, which are signed.

The `main` packages don't install on R4.3. So the fix commit was cherry-picked onto v4.3.36 with the same hunks and built as RPMs `4.3.36-1.rv3cac2bp548` (`rpmb.sh`, `logs/rpm-build.log`). The script `run548.sh` installs stock, then the fix, then stock again. Each time it runs the same 11 listings (`logs/live-arms.log`). At the end `rpm -V` is clean.

Three halted throwaway qubes took part. The raw logs name them with a lane prefix. This page uses role names:

| qube | assignment |
|---|---|
| work | none |
| pci-test | `dom0:00_1f.3` (required) |
| blk-test | `dom0:loop8`, a 16 MiB scratch file (auto-attach) |

| command | 4.3.36 | 4.3.36 + fix |
|---|---|---|
| `qvm-pci ls -s work` | `dom0:00_1f.3  0x8086:0x2930::p0c0500  *pci-test (required)` | no output |
| `qvm-block ls -s work` | `dom0:loop8  :8  *blk-test (auto-attach)` | no output |
| 9 other listings: `-s pci-test`, `-s blk-test`, `-s work pci-test`, `qvm-pci ls -s dom0`, `qvm-block ls -s dom0`, `qvm-pci ls -s` with no qube, plain `qvm-pci ls` and `qvm-block ls` | | same output |

The stock and fix listings differ in exactly those two lines. The second stock run equals the first (end of `logs/live-arms.log`). The qubes, the loop device and the scratch file were removed afterwards (`logs/live-cleanup.log`).

Not covered: the lab has no USB device, and USB listing runs the same code. No device was attached, because the listing reads stored assignments. On `main` (4.4) only the unit tests cover the change.

## Unit tests and CI on this branch (16 Dec)

The container is the Qubes CI image from GitLab with the CI jobs' packages. It runs as `gitlab-runner` with `ENABLE_SLOW_TESTS=1` and the commands of `.gitlab-ci.yml`.

Three arms for the 42 tests of the qvm_device test module (`logs/unit-arms.log`):

| arm | result |
|---|---|
| `qvm_device.py` from main e0746d6 | FAILED (failures=1): only `test_007_list_assignments_of_other_vms`, which gets the extra row `test-vm1:dev2  any device  *test-vm3 (required)` |
| branch `d715785` | OK |
| fix commit reverted | FAILED (failures=1): only `test_007`, same row |

| run | commit | pylint | tests run | errors |
|---|---|---|---|---|
| main (`logs/ci-main.log`) | `e0746d6` | 10.00/10, exit 0 | 893 | test_071_validators, test_300_r4_no_space (2) |
| fix (`logs/ci-fix-commit.log`) | `887f1f4` | 10.00/10, exit 0 | 893 | the same as main |
| test (`logs/ci-test-commit.log`) | `d715785` | 10.00/10, exit 0 | 893 | the same as main, plus test_013_common_args_guid_config |

`test_300_r4_no_space` can't mount a tmpfs in the container. The extra error is in the GUI daemon tests, which neither commit touches. That test module passed in 3 of 3 reruns on `d715785` (`logs/ci-test-commit-qvm_start_daemon-rerun.log`).

Written with AI assistance: AI models wrote the fix, the test and this page, and ran every test listed here, with no step checked by hand.
