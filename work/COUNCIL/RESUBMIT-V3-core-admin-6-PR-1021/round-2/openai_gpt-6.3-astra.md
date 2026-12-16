BLOCKING:
- `qubes/tests/vm/qubesvm.py:2618-2628` | `DeviceAssignment.new()` already constructs the same `VirtualDevice` and `Port` with identical defaults (`qubes/device_protocol.py:1305-1323`). The nested constructor repeats that helper. | Use `DeviceAssignment.new(dom0, port_id, "block", options=options, mode="required")` in the existing loop. Keep all three cases and both assertions.

NON-BLOCKING:
- The smallest fix is to override the render-time options for required block devices whose backend reports `r`. | The production diff does only that. Keep `templates/libvirt/xen.xml:168-170`.
- `BlockDevice.mode` owns backend mode (`qubes/ext/block.py:133-150`). The required-device loop owns the effective startup options (`templates/libvirt/xen.xml:165-171`). | Searching for `device.mode == "r"` found two existing checks in `pre_attachment_internal()` at `qubes/ext/block.py:548-549` and one new check at `xen.xml:168`. Dynamic attachment rejects explicit writable requests; startup overrides them. Neither path duplicates the other's work.
- `templates/libvirt/devices/block.xml:14-16` already emits `<readonly/>`. Detach also renders that template (`qubes/ext/block.py:692-695`). | Keep the shared template unchanged.
- The fixed UUID and explicit `netvm = None` at `qubes/tests/vm/qubesvm.py:2608-2609` are unnecessary. | `get_vm()` registers the generated UUID, and `TestApp` already defaults to no net qube. Neither assertion depends on the UUID.
- `test_617` uses the existing `TestQubesDB` and `get_vm()` fixtures. The assertions at `qubes/tests/vm/qubesvm.py:2630-2645` check rendered permissions and assignment preservation. | Delete no test or case. None merely exercises a guard. The supplied results report failure on base and revert, and success with the fix.
- No unrelated operator, default, public behavior or existing test changes. | Writable backends retain their assignment options. The override affects only required devices reporting read-only mode.

CHOICE: n/a
VERDICT: shrink
