BLOCKING: none

NON-BLOCKING:
- Smallest change | Read PCI node data once per device, invalidate cached PCI attachments on qube events, and scan running domains once per block listing. The diff does this, plus the read-only dom0 property [Ben requested](https://github.com/ben-grande/qubes-core-admin/pull/1#issuecomment-7802448975).
- PCI state | `qubes/ext/pci.py:178,238-248` owns node XML. Lines 266, 294 and 340 parse it for different properties. `PCIDeviceExtension` owns inventory at 369, 379-402 and attachments at 370, 424-471. Lines 410-417 invalidate attachments; 608-613 clear both caches. No duplicate invalidation or scheduling remains.
- Block state | `qubes/ext/block.py:366-389` owns the attachment scan and reuses `_try_get_block_device_info` at 314. Lines 426-442 build and pass the listing snapshot; 262-268 distinguish snapshot and direct reads. Lines 347-351 and 359-363 retain two existing event-cache projections, neither of which rescans XML.
- Existing helpers and fixtures | I searched for `_cache_get`, `attached_devices`, `get_device_attachments`, `device_get`, attachment event producers and serialization callers. `_cache_get` serves individual PCI lookups; `attached_devices` reads XenStore. The tests reuse `TC_10_PCI`, `TestVM`, `get_qdb`, `domain_xml_template`, `AttachMixin` and `TC_00_Devices_PCI`. Keep these distinctions.
- Tests | Delete none. `qubes/tests/devices_pci.py:470-522` checks cache reuse, invalidation and failed listings. Direct handler calls don't verify event registration, but `qubes/tests/integ/devices_pci.py:123-143` exercises the actual restart sequence [Marek identified](https://github.com/QubesOS/qubes-core-admin/pull/819#discussion_r3537672500). `qubes/tests/devices_block.py:428-433` checks observable XML traffic, not merely the empty-list guard.
- Public behavior | `qubes/vm/adminvm.py:111-118` adds fixed `virt_mode="pv"`. Listed block devices retain their snapshot, while individual lookups now scan all eligible domains rather than stopping at the first match. PCI inventory assumes no hotplug. No assignment defaults or existing attachment restrictions change. The five removed test lines generalize the QubesDB fixture without changing its default port.
- Verification | I confirmed the clean checkout matches tree `d6eadb989b99e0d3e7f2784daaeaf1605f21d5c7`. The supplied shape check reports zero failures and four warnings. The supplied test record reports four failures at intermediate commit 0003, resolved by 0004. I did not rerun the tests or benchmarks.

CHOICE: n/a

VERDICT: ship
