# PATCH-SPEC for EXP-U69-08 (for Claude patch writer)

Each sub-item is an independent small fix (keep separate commits/patches if sent upstream):
- `pci_stub.c`: in `pcistub_device_release()`, call `xen_pcibk_config_free_dyn_fields(dev)` and `xen_pcibk_config_free_dev(dev)` *before* `kfree(dev_data)` and `pci_set_drvdata(dev, NULL)`.
- `pci_stub.c` / `conf_space_quirks.c`: protect all reads and writes of `xen_pcibk_quirks` with a single consistent lock (e.g., `pcistub_devices_lock` or a dedicated mutex/spinlock).
- `xen-front-pgdir-shbuf.c`: initialize every element of `buf->grefs[0..num_grefs-1]` to `INVALID_GRANT_REF` immediately after allocation in `alloc_storage()`, and clear `buf->grefs = NULL` / `buf->directory = NULL` after freeing in `xen_front_pgdir_shbuf_free()`.
- `events_base.c`: use `list_for_each_entry_safe()` in `restore_pirqs()`, and in `xen_destroy_irq()` move `info = info_for_irq(irq)` inside `irq_mapping_update_lock` and return `-ENOENT` if `!info`.
- `xen-netback/interface.c` & `xen-scsiback.c`: call `unbind_from_irq()` (or add an exported helper / use `bind_interdomain_evtchn_to_irqhandler_lateeoi()`-equivalent cleanup without `free_irq`) when `request_threaded_irq()` fails; in `xen-netback/xenbus.c`, propagate an error return from `connect()` / `backend_connect()` so `set_backend_state()` does not switch to `Connected` after `xenbus_dev_fatal()`.
