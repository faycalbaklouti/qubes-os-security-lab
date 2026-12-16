# Facts: QubesOS/qubes-core-admin-client#548 (qvm-device: list only the selected qubes' assignments [bug:low])

## Symptom
`qvm-pci ls -s QUBE` (and qvm-usb and qvm-block, which are all qvm-device) lists the device assignments of every qube, not only those of QUBE (QubesOS/qubes-issues#9890, reported by a user).

## Who and when
Anyone listing assignments with -s and a qube name while other qubes have assignments.

## Cause
Commit 922bce8 ("q-dev: fix qvm-device", Oct 2024) made list_devices() load the assignments of all qubes, because a selected qube can be the backend of a device assigned to another qube. It passes an empty qube list to the loader for that, so the selection is lost and every assignment is printed.

## The change
list_devices() passes the selected qubes to the loader again. _load_devices(), which loads the assignments, still reads the assignments of all qubes (the comment from 922bce8 moves there). It keeps an assignment when the qube that holds it is selected or when that qube is the backend of the device. A listed device still shows every qube it is assigned to, as before. Without -s, or with -s and no qube, every assignment is kept and the output is unchanged. `qvm-pci ls -s dom0` still lists every PCI assignment, because dom0 is their backend. Listing of present devices (the actual_devices=True path) is unchanged. Two commits: the fix (qvm_device.py, 13+/7-), then the test (test_007).

## Why this design
_load_devices() owns loading for given qubes, and its docstring already says it loads devices "exposed or connected to given domains"; the assignment path was the only one that did not select. Fixing it there needs no second loader call and no filter in list_devices(). Admin API calls are the same as before: one Assigned call per qube.

Callers checked: only _load_lines() calls _load_devices(), and only list_devices() calls _load_lines() (twice: present devices with the selected qubes, unchanged; assignments, now with the selected qubes). Nothing else in the repository imports either.

## Verification
- Live, 16 Dec: Qubes OS 4.3.2 nested lab dom0. The fix commit cherry-picks onto v4.3.36 with identical hunks, built as RPMs 4.3.36-1.rv3cac2bp548 and installed in turn: stock 4.3.36, then the fix, then stock again (signed RPMs, rpm -V clean at the end). Halted throwaway qubes: dom0:00_1f.3 assigned (required) to e2e-rv3cac2-pci, dom0:loop8 assigned to e2e-rv3cac2-blk, nothing to e2e-rv3cac2-sel.
  Decisive lines:
  ```
  $ qvm-pci ls -s e2e-rv3cac2-sel
  dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-rv3cac2-pci (required)     (stock)
  (no output)                                                          (fix)
  $ qvm-block ls -s e2e-rv3cac2-sel
  dom0:loop8  :8  *e2e-rv3cac2-blk (auto-attach)                        (stock)
  (no output)                                                          (fix)
  ```
  The other 9 listings printed the same in all three arms: by each frontend, two selected qubes, -s dom0 for PCI and for block, -s without a qube, and plain ls. The diff stock vs fix is exactly those two lines; stock-again equals stock.
- Unit tests: test_007_list_assignments_of_other_vms fails on main e0746d6 (prints `test-vm1:dev2  any device  *test-vm3 (required)`), passes on the branch, fails with the fix reverted. The whole qvm_device module (42 tests) otherwise passes in all three; test_001 and test_005 cover the selected qube as frontend and as backend.
- CI jobs on each commit (pylint, build, run-tests): pylint 10.00/10, build OK, and run-tests errors only where main has them (test_300_r4_no_space twice, which can't mount a tmpfs in the container; test_071_validators). One run of the test commit also had test_013_common_args_guid_config in qvm_start_daemon, which the change doesn't touch; that module passed 3 of 3 reruns.
- Not covered: no USB devices in the lab (qvm-usb runs the same code); no device was attached (the listing reads stored assignments only); main (4.4) is covered by the unit tests only.
- Proof: PROOF_URL

## References
Fixes QubesOS/qubes-issues#9890
