# PR 548, round 4 (shape): context for the reviewer

Branch r548 on main e0746d6, two commits:
- 887f1f4 qvm-device: list only the selected qubes' assignments (qubesadmin/tools/qvm_device.py only, 13+/7-)
- d715785 tests: check qvm-device list -s with unrelated assignments (qubesadmin/tests/tools/qvm_device.py only, 29+)
Tree of d715785: dfe11166f22d1c088b3d47a8f38ae51d4cce5453. This is the tree that would ship.

What changed since round 3 (answering its blocking points):
1. The selection moved into _load_devices(), which loads the assignments. list_devices() passes `domains` to _load_lines() for assignments again, as it did before piotrbartman's 922bce8 (Oct 2024). _load_devices() still reads every qube's assignments in that case; piotrbartman's comment moved there with it. It keeps an assignment when nothing is selected, when the qube that holds it is selected, or when its device's backend is selected. The second _load_devices() call and the dict filter in list_devices() are gone. The actual_devices=True branch is unchanged.
2. The test commit's subject now names qvm-device, and its body describes the test. test_007 ends with assertAllCalled(): the test-vm3 assignment must be read and then left out.

A first version of the fix used a nested `if` inside the loop, and pylint reported R1702 too-many-nested-blocks (6/5, exit 8). The filter is now a generator passed to devices.update(); pylint is 10.00/10 with exit 0 on both commits.

Callers checked: only _load_lines() calls _load_devices(), and only list_devices() calls _load_lines(). list_devices() calls it twice: for actual devices with `domains` (unchanged) and for assignments (now with `domains`). No other module imports either function (git grep over the repository).
- Without -s, or -s with no qube: `selected` is empty, so every assignment is kept, as on main.
- With -s: main read all qubes' assignments with ignore_errors=True (domains=[]). The new code reads the same qubes with the same ignore_errors=True, so a qube that vanishes while listing is still skipped. Admin API calls are the same as on main: one Assigned call per qube, and the frontend lookups hit the client cache.

diff --shortstat against main: round 3 tree 2 files, 37 insertions; this tree 2 files, 42 insertions, 7 deletions (fix commit 13+/7-, was 9+/0-).
Places that filter assignments by the selected qubes: 1 on this tree (in _load_devices()); round 3 had 2 (a second _load_devices() call plus the dict filter in list_devices()); main has 0.

Unit arms (podman, CI image, the whole qubesadmin.tests.tools.qvm_device module, 42 tests):
- main's qvm_device.py: FAILED (failures=1), only test_007, which gets the unrelated row `test-vm1:dev2  any device  *test-vm3 (required)`
- branch d715785: OK
- fix reverted: FAILED (failures=1), only test_007, with the same row
test_001 and test_005 pass in all three arms.

CI jobs on each commit (pylint, build, run-tests, 893 tests): pylint 10.00/10 with exit 0 and build exit 0 on both commits. run-tests shows the errors main also has (test_300_r4_no_space twice, which can't mount a tmpfs in the container, and test_071_validators). d715785 also had test_013_common_args_guid_config (qvm_start_daemon). That module passed in 3 of 3 reruns on d715785, and neither commit touches it.

Live run (Qubes OS 4.3.2 nested lab dom0): the fix was cherry-picked onto v4.3.36 (identical hunks) and built as RPMs 4.3.36-1.rv3cac2bp548. Arms: stock, fix, stock-again, under /root/e2e/LOCK. dom0:00_1f.3 is assigned to e2e-rv3cac2-pci, dom0:loop8 to e2e-rv3cac2-blk, nothing to e2e-rv3cac2-sel. On stock, `qvm-pci ls -s e2e-rv3cac2-sel` and `qvm-block ls -s e2e-rv3cac2-sel` print those two rows; with the fix they print nothing. The other 9 listings print the same in every arm: by frontend, two selected qubes, -s dom0 for PCI and block, -s without a qube, and plain ls. Stock-again equals stock, and rpm -V is clean afterwards.

style-check --kind shape: 0 failures. WARN test-copy on test lines 280-299: test_007 follows the expected_device_call plus StdoutBuffer pattern that every listing test in this class uses (test_000 to test_005), and no helper is added for one test.
