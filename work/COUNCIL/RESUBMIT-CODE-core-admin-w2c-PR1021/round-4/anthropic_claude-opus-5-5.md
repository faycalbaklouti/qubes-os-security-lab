1. The smallest fix is for the start-time renderer of required devices (`xen.xml`) to make a device read-only when the backend reports `mode=r`, the same decision dynamic attach already makes. The diff does only that. It adds three template lines in the required-device loop (`templates/libvirt/xen.xml:168-170`) and one test. `block.xml`, attach and detach stay as on the base, and `detach_probe.out` shows the current head's `block.xml` change broke detach.

2. Two places own the state. For dynamic attach (manual and auto-attach) the owner is `BlockExtension.pre_attachment_internal()`. For qube start it is the required-device loop in `xen.xml`, which is the only code that turns a required assignment into XML. Every place that decides the same thing:
   - `qubes/ext/block.py:547-548` sets a default `read-only` from `device.mode`.
   - `qubes/ext/block.py:549-551` refuses `read-only=no` on a mode r device.
   - `templates/libvirt/xen.xml:168-170` (new) overrides to `read-only=yes` when the mode is r.
   - `qubes/ext/block.py:469-473` only reads `<readonly/>` back from the libvirt XML, so it isn't the same decision.

   That makes two places for one decision. The duplication is justified, and no removal can merge them. `pre_attachment_internal()` would run its mode check before its `is_running()` early return, but it writes into the stored assignment options (persisted in `qubes.xml`), sets `devices_cache`, and prints "Can not attach device" at start. The plan rejected exactly that as option B.

3. Existing pieces reused:
   - `BlockDevice.mode` (`block.py:133-150`), used as is.
   - `TestQubesDB` (`qubesvm.py:106`), `get_vm`, and the required `DeviceAssignment` setup, which copies `test_600_libvirt_xml_hvm_cdrom_boot` (`qubesvm.py:1986-2076`).

   Nothing in the repository already applies the mode at start. What I searched:
   - `mode`, `read-only`, `pre_attachment_internal`, `domain-pre-start` and `required` in `qubes/ext/block.py`, `qubes/vm/qubesvm.py` and `qubes/ext/utils.py`.
   - Every `test_6xx` libvirt XML test.
   - `block.xml` and `xen.xml` on the new tree and on upstream main a9419362. The patch still applies there (`git apply --check` OK).

4. I would delete nothing. In `test_617`, each of the three cases and the stored-options assertion is the only check that fails one of the arms in `unit-arms.txt`:
   - The base template fails on sda and sdb.
   - Overriding only when `read-only` is unset fails on sdb.
   - Forcing read-only on every device fails on sdc.
   - Using `options.update()` instead of a copy fails the stored-options check.

   No test only exercises a guard. The stored-options assertion checks persisted state, which is behaviour. The six QubesDB keys are needed, because `TestQubesDB.read()` raises `KeyError` on a missing key (`qubesvm.py:115-116`).

5. Changes beyond the bug:
   - Public behaviour changes in one case only. A required assignment that stores `read-only=no` for a mode r device now starts read-only without a message, where it used to start writable. That is the fix, and the commit message says so.
   - No operators, defaults or existing tests change. Mode w rendering, detach and dynamic attach are byte-for-byte as on the base (`real_probe.out`, `detach_probe.out`).
   - `test_600_*_cdrom_boot` still passes because `dict(options, ...)` keeps the sibling options.

Round-3 points are all resolved:
- N1 and C1: the reworded sentence is in the patch.
- N2: `test_600_libvirt_xml_hvm_cdrom_boot` already renders a mode r device with `devtype=cdrom` and compares the whole XML, which covers it.
- C2: it is about the note, not the tree.

BLOCKING: none

NON-BLOCKING:
- `qubes/tests/vm/qubesvm.py:2595`, the test docstring: only 2 of the 27 `test_6xx` methods in this module have one. | Drop the docstring line, or keep it; it costs nothing.
- Commit body is 11 lines; the repository guide's p90 is 9. | Optional: drop "Dynamic attach goes through pre_attachment_internal()." and start the next sentence "Dynamic attach (pre_attachment_internal()) makes such a device read-only by default and refuses read-only=no."
- The tests ran on base d6f47cb4, and main a9419362 has since changed `xen.xml` and `qubesvm.py`. | Before the force-push, run `test_617` and `test_600_libvirt_xml_hvm_cdrom_boot` once on the patch applied to current main. The tree doesn't change.

CHOICE: n/a

VERDICT: ship
