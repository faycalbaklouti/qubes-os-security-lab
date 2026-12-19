BLOCKING: none

NON-BLOCKING:
- Scope | One attachment scan per block listing and reuse of complete PCI lists remove the repeated libvirt work. The read-only dom0 `virt_mode` property is a separate requested change, isolated in 0001–0002.
- Block state | `qubes/ext/block.py:366–389` owns the backend-to-frontend lookup. Lines 430 and 442 pass one snapshot through `device_get` at 392–413. Lines 262–268 distinguish listed devices from individual lookups. Lines 347–351 and 359–363 consume the same result for separate events. The former `_is_attached_to` scan is gone.
- PCI state | `qubes/ext/pci.py:238–248` owns node XML, consumed at 266, 294 and 340. The extension owns the available list at 379–402 and attached lists at 427–471. Lines 410–417 invalidate individual lists; 609–613 clear both on close. Neither listing duplicates the existing `_cache_get` lookup at 618, which takes a known port.
- Existing helpers and fixtures | Searched for `guest_type`, `virt_mode`, `_cache_get`, `attached_devices`, `get_device_attachments` and the XML fixtures. `AdminVM.virt_mode` at `qubes/vm/adminvm.py:194–204` follows `start_time` at 160–173. The block tests reuse `TestVM`, `get_qdb` and `domain_xml_template`. The PCI tests need domain XML with variable hostdev addresses; `PCI_XML` describes a node instead.
- Tests | Delete none. `qubes/tests/devices_block.py:428` checks that an empty listing performs no XML reads. `qubes/tests/devices_pci.py:512` checks that a failed enumeration cannot leave a partial result. Both exercise observable behavior. The restart test at `qubes/tests/integ/devices_pci.py:123` also covers actual event delivery, which the unit tests invoke directly.
- Behavior beyond the speedup | Listed block devices retain a snapshot. Individual lookups now scan all eligible running domains instead of stopping at the first match. PCI changes outside qubesd do not invalidate its caches. The new dom0 property returns an empty string on read failure and retries. `qubes/tests/devices_block.py:147` changes the fixture’s offline default, not the production default.
- Commit layout and messages | Keep the PCI squash and separate test commits. Both revised messages wrap at 72 columns. The PCI message covers cache lifetime, invalidation and the PVH exception. The block message ends with both correctly formatted `Fixes QubesOS/qubes-issues#N` lines. The recorded module run passed at every commit, ending with 107 passed and 2 skipped. Reviewed tree: `2cd6633452328da91302d525adca556e6f17c4a5`.

CHOICE: n/a

VERDICT: ship
