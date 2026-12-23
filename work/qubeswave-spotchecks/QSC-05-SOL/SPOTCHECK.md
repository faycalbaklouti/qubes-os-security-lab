# QSC-05 second-pass code review

Reviewed all 32 functions in the `r44` tree. I agreed with 21 clean verdicts, found 4 caveats that did not change the clean verdict for the normal path, and found 7 missed defects.

| Verdict | Count |
| --- | ---: |
| `agree` | 21 |
| `clean-with-note` | 4 |
| `missed-defect` | 7 |

`SPOTCHECK.tsv` preserves the input row order and metadata. This was a source review, with isolated checks of PCI ID parsing and memory accounting. No live Qubes system was tested.

## Missed defects

### `create_servers`: rollback skips the newest listener

`qubes-core-admin/qubes/api/__init__.py:652` changes the socket's group before recording the new server at line 654. If that call raises, the exception handler only unlinks and closes servers already in the list. The listener that just failed setup is left outside the rollback. The current daemon entry point exits on startup failure; this is an incomplete rollback, not a claim that a failed daemon continues running.

### `decode_vm`: invalid UUIDs do not all get the same API error

`qubes-core-admin/qubes/api/__init__.py:148` checks total length but accepts a regex prefix match. If that prefix matches but the UUID text as a whole is malformed, `uuid.UUID` raises `ValueError` at line 150. The responder's generic exception path at line 518 aborts the call instead of sending the typed `QubesVMInvalidUUIDError` used for other malformed UUIDs.

### `BlockDeviceExtension.on_device_pre_attached_block`: failed attach leaves a cached frontend

`qubes-core-admin/qubes/ext/block.py:508` renders the XML and calls libvirt after `pre_attachment_internal` has already recorded the frontend at line 583. If rendering or libvirt fails, the attachment does not complete, but this handler leaves the cached frontend in place.

### `BlockDeviceExtension.on_domain_shutdown`: one failed detach skips remaining cleanup

`qubes-core-admin/qubes/ext/block.py:654` awaits a detach inside the loop without handling its failure. A libvirt error from the detach at line 692 stops the loop. It also skips clearing the backend cache at line 655 and walking the cache for devices attached to the shutting-down frontend at line 658.

### `CustomPersist.on_domain_qdb_create`: a rejected setting can stop a later start

`qubes-core-admin/qubes/ext/custom_persist.py:104` revalidates each stored persistence value during QubesDB creation. The feature-set handler also validates it, but that handler runs after `Features.__setitem__` has changed the mapping (`qubes-core-admin/qubes/features.py:84`). A failed feature-set call can therefore leave a rejected value in memory. The next start sees the same value and raises before the qube is resumed (`qubes-core-admin/qubes/vm/qubesvm.py:1705`).

### `ServicesExtension.on_domain_feature_set`: runtime flag can disagree with `maxmem`

For the legacy `service.meminfo-writer` feature, the handler resets `maxmem` to its default on enable and deletes the compatibility entry. It then writes the flag from the original input at `qubes-core-admin/qubes/ext/services.py:172`. If the default is zero, as it is when memory balancing is unavailable, the runtime flag becomes `1` even though the startup path at line 111 would publish `0` for the same `maxmem`.

### `mem_info`: demand can exceed the domain's memory cap

`qubes-core-admin/qubes/qmemman/algo.py:254` adds demand to the total without capping it at the domain's available growth. For a non-dom0 domain, the floor in `pref_mem` at line 60 can raise the preference above `mem_max`. The computed available memory at line 257 is then too low, which can select the low-memory branch unnecessarily. In an isolated check, a domain at 128 MiB with a 160 MiB cap counted as needing 72 MiB under the 200 MiB floor, although it could grow by at most 32 MiB.

## Clean with notes

### `QubesAdminAPI.vm_remove`: API success does not imply disk cleanup

`qubes-core-admin/qubes/api/admin.py:1817` logs a disk-removal failure but still persists the domain's deletion at line 1822. This is the handler's explicit best-effort disk cleanup path. A caller can get success after the domain record is gone even if the storage removal left files or volumes behind.

### `AdminExtension.on_qubes_close`: the watcher has a single-app lifetime

`qubes-core-admin/qubes/ext/admin.py:225` deletes the cache from the extension singleton (`qubes-core-admin/qubes/ext/__init__.py:38`). If two app objects overlap in one process, closing one removes the cache the other uses. Normal `qubesd` uses one app object, so this is a caveat for overlapping app lifetimes.

### `PCIDevice.interfaces`: the backend-less case has no interface fallback

`qubes-core-admin/qubes/ext/pci.py:265` returns an empty list if the device has no backend and no cached interfaces. That differs from the base class, which supplies an unknown interface (`qubes-core-admin/qubes/device_protocol.py:1100`). The normal PCI enumeration path provides dom0 as the backend.

### `load_pci_classes`: a truncated row aborts the load

`qubes-core-admin/qubes/ext/pci.py:86` unpacks a class row without checking the number of fields. A truncated class row in the local database raises `ValueError` instead of leaving the other classes available. The installed `pci.ids` parsed successfully and yielded 292 class, subclass, and interface entries.
