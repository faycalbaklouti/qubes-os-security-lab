# Facts: QubesOS/qubes-core-admin-client#548 (qvm-device: list only the selected qubes' assignments [bug:low])

## Symptom
`qvm-pci ls -s QUBE` (and qvm-usb, qvm-block, which are all qvm-device) lists the device assignments of every qube, not only those of QUBE (QubesOS/qubes-issues#9890, reported by a user).

## Who and when
Anyone listing assignments with -s and a qube name while other qubes have assignments.

## Cause
list_devices() reads the assignments of all qubes on purpose, because a selected qube can be the backend of a device assigned to another qube, but then it printed all of them without filtering.

## The change
With -s and qube names, keep only the rows of devices assigned to a selected qube or provided by one (backend). A kept row still shows every qube the device is assigned to, as before. Without -s, or -s without a qube, output is unchanged; `qvm-pci ls -s dom0` still lists every PCI assignment because dom0 is their backend. Two commits: the fix (9 lines in list_devices()), then a test (test_007).

## Why this design
The filter reuses _load_devices() for the selected qubes; qvm-device enables the client cache, so it re-reads cached assignments and makes no new Admin API call. Filtering on the rows' frontend text would mean parsing display strings.

## Verification
- Live (12-13 Dec, earlier run, behaviour identical; this revision only drops a comment): Qubes OS 4.3.2 in a nested lab, stock 4.3.36 vs 4.3.36 plus the fix built and installed as RPMs (4.3.36 backport; list_devices() is identical on main and v4.3.36). Throwaway qube e2e-if1-pci has dom0:00_1f.3 assigned, e2e-if1-blk has dom0:loop6. `qvm-pci ls -s work`: stock printed `dom0:00_1f.3  0x8086:0x2930::p0c0500  *e2e-if1-pci (required)`, the fix printed nothing; same for `qvm-pci ls -s sys-net` and `qvm-block ls -s work` (`dom0:loop6  :6  *e2e-if1-blk (auto-attach)`). Listings by frontend or backend, -s without a qube and plain ls were the same. Across 13 commands the diff stock vs fix is exactly those three lines.
- Unit tests (this revision): test_007_list_assignments_of_other_vms fails on main e0746d6, passes on the branch, fails with the fix reverted; test_001_list_assigned_required (selected qube is frontend or backend, shared device keeps all frontends) and test_005_list_assignments_pci_with_sbdf pass in all three.
- CI jobs (pylint, full run-tests) on main and each commit: pylint 10.00/10; same environment errors as main (test_300_r4_no_space twice; Xlib connection resets under xvfb).
- Not covered: no USB devices in the lab (qvm-usb runs the same list_devices()); no device passed through (listing reads stored assignments only); main (4.4) tested by unit tests only.
- Proof: PROOF_URL

## References
Fixes QubesOS/qubes-issues#9890
