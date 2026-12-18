BLOCKING: none

NON-BLOCKING:
- Smallest fix | Read dom0’s virtualization mode from the kernel through a read-only property and remove the fixed mode from its documentation. The revision does only that, plus its regression test, as [Ben requested](https://github.com/QubesOS/qubes-core-admin/pull/1047#discussion_r4976157355).
- State ownership | `AdminVM.virt_mode` at `qubes/vm/adminvm.py:192-200` is the only reader. Searching for `guest_type`, `/sys/hypervisor/`, `stateless_property` and `virt_mode` found no existing dom0 mode reader. `_default_virt_mode` at `qubes/vm/qubesvm.py:261-268` computes guest configuration, not dom0’s running mode.
- Existing helpers and fixtures | Keep `qubes.stateless_property` (`qubes/__init__.py:476-487`), which already supplies the forbidden setter, type and nonpersistent default. The test reuses `TC_00_AdminVM` and its existing dom0 instance (`qubes/tests/vm/adminvm.py:35-42`).
- Device caches | The unchanged PCI code computes node XML once at `qubes/ext/pci.py:238-248`, with consumers at lines 266, 294 and 340. The extension owns enumeration at lines 373-402, attachments at 420-471, and invalidation at 410-417 and 608-613. Block attachment discovery stays in `qubes/ext/block.py:366-389`, called at lines 266 and 430. Lines 348 and 360 consume the listing rather than repeating discovery. No new scheduling or duplicate mode check survives.
- Deletions and tests | None. `qubes/tests/vm/adminvm.py:82-97` checks normalized PV and PVH values, the actual kernel path, missing and unreadable files, and rejected writes. These exercise observable behavior. The path assertion catches a wrong filename that the unrestricted `open` mock would otherwise conceal.
- Scope | Compared with the previous tree, the fixed `"pv"` default becomes the kernel-reported string or `""` on `OSError`. Writes remain forbidden. No other defaults, operators, device filters or existing tests change in this revision. The supplied live results cover PV dom0; PVH is covered by the unit test.

CHOICE: n/a

VERDICT: ship
