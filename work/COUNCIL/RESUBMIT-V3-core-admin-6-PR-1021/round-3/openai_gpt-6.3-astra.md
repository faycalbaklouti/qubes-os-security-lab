BLOCKING: none

NON-BLOCKING:
- Smallest fix | Force `read-only=yes` in the per-device rendering options when a required device reports mode `r`. The diff does only that.
- State ownership | `BlockDevice.mode` owns the backend mode (`qubes/ext/block.py:133-150`). The required-device loop computes the effective option once at `templates/libvirt/xen.xml:168-170`. The two existing checks at `qubes/ext/block.py:548-549` serve dynamic attachment, which required devices bypass.
- Existing helpers | I searched the block extension, both libvirt templates, device assignments and neighboring XML tests. `block.xml:14-16` already emits `<readonly/>` and also serves detach. The test reuses `TestQubesDB`, `get_vm()` and `DeviceAssignment.new()`. Keep those boundaries.
- Deletions | None. The copy warning at `qubes/tests/vm/qubesvm.py:2599-2604` concerns three devices in one fixture. The mode and parent entries support real device lookups. Assertions at lines 2621-2636 check rendered XML and preservation of assignment options. Neither tests a guard.
- Scope | A required read-only device now starts read-only even with an explicit `read-only=no`. Writable devices retain their existing defaults. No existing operator, stored option, dynamic attachment, detach behavior or existing test changes.

CHOICE: n/a
VERDICT: ship
