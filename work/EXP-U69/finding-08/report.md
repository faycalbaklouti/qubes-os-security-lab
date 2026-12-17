# Low-impact teardown, locking, and error-path defects across Xen drivers

Six small reliability and memory-hygiene bugs affect unbind, sysfs, resume, and error paths in Linux 6.18.68 and 7.3.9. None crosses a guest-to-host security boundary, so all six stay low priority and tracker-only.

## Findings

- `drivers/xen/xen-pciback/pci_stub.c` (lines 153-158): `pcistub_device_release()` frees driver data and clears the driver-data pointer before calling `xen_pcibk_config_free_dyn_fields()` and `xen_pcibk_config_free_dev()`. Both helpers return early when driver data is NULL, leaking every config field allocation on unbind.
- `drivers/xen/xen-pciback/pci_stub.c` (line 1378): `quirks_show()` acquires `device_ids_lock` while walking the quirks list, whereas `pcistub_remove()` locks `pcistub_devices_lock` and `pcistub_init_device()` modifies the list without a lock.
- `drivers/xen/xen-front-pgdir-shbuf.c` (lines 479 and 532-546): `alloc_storage()` zero-fills the grant reference array instead of setting entries to `INVALID_GRANT_REF`. On an allocation error, `xen_front_pgdir_shbuf_free()` calls `gnttab_end_foreign_access()` on grant reference zero.
- `drivers/xen/events/events_base.c` (lines 1953-1977): `restore_pirqs()` walks the IRQ list with a non-safe loop while its error branch at line 1975 removes the current entry via `xen_free_irq()`.
- `drivers/xen/events/events_base.c` (line 1154): `xen_destroy_irq()` fetches the IRQ descriptor before taking `irq_mapping_update_lock` and dereferences it without checking for NULL.
- `drivers/net/xen-netback/interface.c:661` and `drivers/xen/xen-scsiback.c:890`: on threaded IRQ request failure, both error paths call `unbind_from_irqhandler()`, freeing an IRQ with no installed action. In `drivers/net/xen-netback/xenbus.c` (lines 358-359), `set_backend_state()` also switches the backend to Connected after `connect()` failed with a fatal error.

## Affected versions

- Linux `v6.18.68`, Linux `v7.3.9`, and `linux-next` (`3d13cb0c61f3`)

## Duplicate check

Absent from existing tracker advisories, submission records, and xenbits advisories through XSA-552.

Written with AI assistance: Gemini 4 Neon performed the static source audit of Linux 6.18.68 and 7.3.9 without running a live test.
