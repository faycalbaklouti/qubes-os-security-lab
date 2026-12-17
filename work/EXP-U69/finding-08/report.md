# Xen drivers: smaller error-path and teardown defects found next to the XSA-544 to 547 sites [bug:low]

These are reliability defects on resume, unbind, out-of-memory and connect-error paths. None of them is reachable by a guest across a boundary, so they stay in the tracker.

- `restore_pirqs()` (`drivers/xen/events/events_base.c`) walks `xen_irq_list_head` with `list_for_each_entry()` and calls `xen_free_irq()` on a failed re-map, which does `list_del()` on the current entry. The next step of the loop follows a poisoned pointer. This runs only when a guest's own kernel resumes after save and restore and a GSI re-map fails. Re-read and confirmed in this resume.
- `xen_destroy_irq()` reads the IRQ descriptor before taking `irq_mapping_update_lock` and uses it without a NULL check. Carried over from the earlier review, not re-checked here.
- `pcistub_device_release()` (`drivers/xen/xen-pciback/pci_stub.c`): the earlier review reports that `dev_data` is freed and the driver data cleared before the config fields are freed, which would leak them on unbind. Not re-checked here.
- `quirks_show()` in the same file walks the quirks list under a different lock than the writers use. Carried over, not re-checked.
- `xen-front-pgdir-shbuf.c` `alloc_storage()` zero-fills the grant reference array, so the error path can end foreign access on grant reference 0. The module isn't used by Qubes. Carried over, not re-checked.
- netback and scsiback threaded-IRQ request failures unbind an IRQ that has no action installed, and netback's `set_backend_state()` can report Connected after `connect()` failed. Carried over, not re-checked.

Written with AI assistance: Gemini 4 Neon listed these by source review, and Claude Opus 5.5 re-checked the first item and wrote this note. Nothing was run.
