BLOCKING: none

NON-BLOCKING:
- The smallest fix is to build one attachment map per block listing and reuse each PCI object's node XML across its properties. | The diff does that and removes the draft's stale caches and broken frontend probe. Those removals restore the original behaviour and are justified by the reported detach and reattach failures.
- `qubes/ext/block.py:344-368` owns the attachment map. Lines 407 and 239-241 request it for listings and individual lookups respectively. Lines 325-329 and 337-341 consume the listing for the event cache. | Keep both consumers. Neither repeats the XML scan. The separate scan at 442-485 returns attachment options and filters system disks; 494-505 selects an unused frontend.
- `qubes/ext/pci.py:169,229-237` owns the node XML memo. Lines 255, 283 and 329 consume it. Lines 349-350, 366-376 and 393-419 obtain frontend, inventory and attached-device information separately. | Keep these distinct. The inventory still reads XML at line 370 to obtain the node name. The memo saves repeated metadata lookups, not that initial read.
- I searched for `get_device_attachments`, `_try_get_block_device_info`, `attached_devices`, `_cache_get`, `hostdev_details_xmldesc` and their callers. I checked `TestVM`, `TestQubesDB`, `get_qdb`, `domain_xml_template`, `PCI_XML` and `AttachMixin`. | The patch reuses the existing owners and fixtures. No additional helper is needed.
- `qubes/tests/devices_block.py:147` makes four existing `offline_mode=False` settings at lines 789, 997, 1050 and 1122 redundant. | Leave those pre-existing lines out of this revision. No new test warrants deletion. The empty-list assertion at line 404 checks the absence of libvirt calls, an observable performance requirement rather than guard coverage alone.
- `qubes/ext/block.py:235-241,351-367` changes listed objects from live reads to snapshots. Individual lookups remain live, but the shared map selects the last matching frontend rather than the first if several domains expose the same backend and port. | Keep the documented snapshot semantics. The supplied evidence does not establish a supported multiple-frontend case that requires another branch.
- `qubes/ext/block.py:500-505` restores the unused-target checks, and `qubes/ext/pci.py:393` removes the draft's PVH exclusion. | Both match Ben's original base. No production default or existing assertion is weakened. The existing integration test gains checks for the serialized frontend after each transition.
- `our-six-commits.patch:20-21` says the next commit handles repeated block XML reads, but commit 2 concerns PCI and commit 4 handles block listings. | Delete “handled in the next commit.”

CHOICE: n/a

VERDICT: ship
