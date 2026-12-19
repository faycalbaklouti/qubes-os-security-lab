BLOCKING: none

NON-BLOCKING:
- Scope | The smallest fix for slow block listings is to build one attachment map per backend listing and reuse it for every device. Commit 0006 does that. The PCI caches and read-only dom0 property are separate changes in the existing series.
- Block state | `qubes/ext/block.py:366-389` owns attachment discovery and filtering. Lines 426-430 build one snapshot, 392-413 and 63-87 pass it through, and 262-268 distinguish listed devices from direct lookups. Lines 347-351 and 359-363 consume the snapshot for their respective events. Neither repeats the XML scan.
- PCI state | `qubes/ext/pci.py:238-248` owns node XML, reused at 266, 294 and 340. Lines 369-370 initialize the caches, 373-402 populate the inventory, 420-471 populate each qube's attachments, 410-417 invalidate them, and 608-613 clear both caches. The existing `_cache_get` at 618-624 handles individual ports.
- Reuse | I searched for `get_device_attachments`, `_is_attached_to`, `_cache_get`, `guest_type` and existing device fixtures. The block change removes the second attachment scanner. `qubes/vm/adminvm.py:193-204` follows the existing `start_time` caching pattern at 159-173. The tests reuse `TestVM`, `get_qdb`, `domain_xml_template`, `PCI_XML` and the existing integration classes.
- Removals | No hunk or test needs deletion. `qubes/tests/devices_pci.py:512-521` checks that a failed enumeration cannot leave a partial cache. `qubes/tests/devices_block.py:428-433` checks that an empty listing makes no libvirt calls. Both test observable behavior rather than merely reaching a guard.
- Behavior beyond listing speed | Listed block devices retain their snapshot. Direct lookups now scan all running local domains rather than stopping at the first match. The existing map selects the last matching frontend if several exist. PCI changes outside qubesd do not invalidate the caches. Dom0 gains a read-only property that returns an empty string on read failure. The block fixture defaults to online mode at `qubes/tests/devices_block.py:147`; no existing assertion was removed.
- Commit layout and messages | The PCI squash includes the cache lifetime, invalidation and limitations, with Ben Grande credited. The two revised subjects are 48 and 54 characters; their bodies wrap within 72 columns. Commit 0006 ends with both requested `Fixes QubesOS/qubes-issues#N` lines. Tests remain separate, with fixture preparation before the block change. This follows the [repository's commit-splitting precedent](https://github.com/QubesOS/qubes-core-admin/pull/1006).
- Verification | All nine commit trees match the recorded per-commit module runs, including final tree `2cd6633452328da91302d525adca556e6f17c4a5`. Every recorded run passed, ending with 107 passed and 2 skipped. The shape checker recorded zero failures. I did not rerun integration tests.

CHOICE: n/a

VERDICT: ship
