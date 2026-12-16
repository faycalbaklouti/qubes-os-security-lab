BLOCKING: none

NON-BLOCKING:
- Smallest change | Read block attachments once per backend listing and PCI node XML once per listed device, without retaining attachment state between listings. The six commits do that and restore main’s handlers where the draft introduced permanent caches.
- Block state ownership | `qubes/ext/block.py:366-389` owns the attachment scan and backend filter. Lines 426-442 request and distribute one map. Lines 87 and 262-268 retain and read it, falling back to a live scan for individually retrieved devices. Lines 347-351 and 359-363 project the listing into the existing event cache. Neither repeats the XML scan.
- PCI state ownership | `qubes/ext/pci.py:178,238-246` owns the XML string. Lines 264, 292 and 338 parse it for different properties. Lines 375-380 create fresh listing objects. Lines 358-359 and 402-440 perform separate live attachment queries. No new invalidation scheduling remains.
- Reuse | Searched `qubes/ext/`, `devices.py`, `device_protocol.py` and the device tests for `get_device_attachments`, `_try_get_block_device_info`, `_cache_get`, `attached_devices`, listing handlers and serialization. The patch reuses the existing block parser, `Storage.AVAILABLE_FRONTENDS`, `TestVM`, `get_qdb`, `domain_xml_template`, `PCI_XML` and `AttachMixin`. The existing `added_assign_setup` registers dom0 twice, so it would distort the XML call count.
- Removable lines | Drop the unused `builtins.open` decorator at `qubes/tests/devices_pci.py:292`. Serialization uses the interface encoding through `repr`, not the PCI class description that reads `pci.ids`. No test needs deleting. The empty-list assertion at `qubes/tests/devices_block.py:433` checks an observable I/O cost, not merely guard coverage.
- Behavior beyond the optimization | `qubes/ext/block.py:262-268,373-388` makes listed objects snapshots. Direct reads now scan all eligible domains instead of stopping at the first match, and select the last match if two domains report the same port. The existing attachment check at line 579 excludes that case through normal qubesd attachment. The PCI and CD-ROM changes restore main’s operators and defaults. The block test fixture now defaults to online mode at `qubes/tests/devices_block.py:147`; existing assertions remain intact.
- Commit wording | Remove “so no state outlives a request” from `commit-messages.txt:40`. A caller retaining a listed `BlockDevice` retains its map. The preceding sentence already states the accurate lifetime.

CHOICE: n/a

VERDICT: ship
