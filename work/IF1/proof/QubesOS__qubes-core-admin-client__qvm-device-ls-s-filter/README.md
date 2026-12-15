# qvm-device ls -s lists other qubes' assignments (QubesOS/qubes-issues#9890)

`qvm-pci ls -s QUBE` should list the device assignments of QUBE only, but it lists the assignments of every qube. `qvm-usb` and `qvm-block` behave the same way, since all three are `qvm-device`.

`list_devices()` loads the assignments of all qubes on purpose, because the selected qube can be the backend of a device assigned to another qube, but it never filtered them afterwards. The fix keeps only the assignments where one of the selected qubes is the frontend or the backend. Listings without `-s`, and `-s` without a qube name, don't change. `qvm-pci ls -s dom0` still lists every PCI assignment, because dom0 is the backend of all PCI devices.

The fix is commit `a266483` on branch `qvm-device-ls-s-filter`, based on upstream `main` `9bd168a`: [0001-qvm-device-list-only-the-selected-qubes-assignments.patch](0001-qvm-device-list-only-the-selected-qubes-assignments.patch).

## Result

Setup ([logs/9890-setup.log](logs/9890-setup.log)): the throwaway qube `e2e-if1-pci` (HVM, never started) has `dom0:00_1f.3` assigned as required (an SMBus controller of the lab VM that nothing uses), and `e2e-if1-blk` (never started) has the dom0 loop device `dom0:loop6` assigned. No other qube has an assignment.

| Command | 4.3.36 (stock) | 4.3.36 + fix |
|---|---|---|
| `qvm-pci ls -s work` | `dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)` | nothing |
| `qvm-pci ls -s sys-net` | the same line | nothing |
| `qvm-block ls -s work` | `dom0:loop6  :6  *e2e-if1-blk (auto-attach)` | nothing |
| `qvm-pci ls -s e2e-if1-pci`, `qvm-block ls -s e2e-if1-blk` (frontend) | assignment listed | the same |
| `qvm-pci ls -s dom0`, `qvm-block ls -s dom0` (backend) | devices and assignment listed | the same |
| `qvm-pci ls -s`, `qvm-pci ls`, `qvm-pci ls work`, `qvm-block ls -s`, `qvm-block ls`, `qvm-usb ls -s work` | | the same |

The diff of the output of all 13 commands, stock against the fix, is exactly the three wrong lines ([logs/9890-before-after.diff](logs/9890-before-after.diff)):

```
2d1
< dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
5d3
< dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)
45d42
< dom0:loop6  :6  *e2e-if1-blk (auto-attach)
```

## Environment

- Qubes OS 4.3.2 in a nested lab (QEMU/KVM on an AWS host, KSM on at L0), dom0 boot_id `9bccaff0-3a90-4cdf-9acb-54751700579b`, dom0 kernel 6.18.64-1.qubes.fc41, Xen 4.19.6, `qubes-core-dom0` 4.3.53-1.fc41.
- Before: `qubes-core-admin-client` and `python3-qubesadmin` 4.3.36-1.fc41 from the Qubes repository, `rpm -V` clean. 4.3.36 is the newest version in R4.3 `current` and `current-testing` (checked 13 Dec 2026, [logs/repo-versions.txt](logs/repo-versions.txt)), and `release4.3` is at tag `v4.3.36` ([logs/source-refs.txt](logs/source-refs.txt)).
- After: 4.3.36-1.if1lss.fc41, built with `rpmbuild` in a Fedora 41 container from `v4.3.36` (`57a4b6c`) plus this commit cherry-picked as `5141614`, installed with `rpm -Uvh`, `rpm -V` clean ([logs/install-if1lss.log](logs/install-if1lss.log), sha256 in [logs/rpm-sha256-and-copy.log](logs/rpm-sha256-and-copy.log)). This build does not contain the separate qubes-issues#10926 fix. The code hunk applies to `v4.3.36` unchanged. The test hunk needed its context adjusted, because `main` has `test_006_fixed_device_class_parser` next to it and `v4.3.36` doesn't ([scripts/resolve.py](scripts/resolve.py), [logs/backport-on-v4.3.36.diff](logs/backport-on-v4.3.36.diff)).
- The PR itself targets `main` (4.4.x), whose packages conflict with R4.3's `qubes-core-dom0`, so the live test used the 4.3 backport. `list_devices()` is identical on `main` and `v4.3.36`.

## How it was run

All commands ran as root in dom0: [scripts/setup9890.sh](scripts/setup9890.sh) once, then [scripts/s9890.sh](scripts/s9890.sh) on stock ([log](logs/9890-before-stock.log)) and on the fix ([log](logs/9890-after-if1lss.log)).

## Unit tests and lint

Run in a Fedora 41 container the way `run-tests` does it (editable install, `USER` set, `xvfb-run`), see [logs/unit-summary.txt](logs/unit-summary.txt):

- The new `test_007_list_assignments_of_other_vms` (`list -s test-vm2` while `test-vm3` has its own assignment) fails on `main` with only the test added, listing `test-vm1:dev2  any device  *test-vm3 (required)` too. It passes on the PR head `a266483` and on the 4.3 backport. The existing `test_001_list_assigned_required`, where the selected qube is the frontend or the backend of each listed assignment, passes unchanged.
- The full suite (893 tests) has the same 12 failures on `main` `9bd168a` and on the PR head; the 4.3 backport has the same failures as `v4.3.36`. They come from the container: `qvm-clone` tests need `qvm-appmenus` and a local user account, and a template import test needs `rpmbuild`.
- pylint 4.2.0 as in CI, mypy 2.4.1 and black 26.12.0 report nothing new compared with `main`: [logs/lint-compare.txt](logs/lint-compare.txt).

## Overlap with open PRs

Six open `qubes-core-admin-client` PRs touch `qubesadmin/tools/qvm_device.py` or its tests (#427, #428, #466, #478, #491, #523). `git merge-tree` gives each of them the same result with this branch as with `main`; #466 and #478 merge cleanly with it: [logs/merge-tree.log](logs/merge-tree.log).

## Not covered

- Not run on bare metal, and no device was passed through: the qube with the PCI assignment never starts, and the listing only reads the stored assignments.
- No USB devices in the lab, so `qvm-usb ls -s` was checked only with no assignments. It runs the same `list_devices()` code as `qvm-pci` and `qvm-block`.
- The `main` branch (4.4.x) was tested by unit tests only, not installed in the lab (see above).
