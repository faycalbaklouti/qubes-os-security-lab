# Bug-Class Checklist — X44-0240 (`tools/libs/light/libxl_pci.c:1-1465`, tree `r44`)

## a. Sizes, counts and indices from a guest
- `pci_encode_bdf` (`libxl_pci.c:32-42`): checked bit shifts (`domain << 16`, `(bus & 0xff) << 8`, `(dev & 0x1f) << 3`, `func & 0x7`); inputs come from dom0 toolstack, dom0 sysfs, or dom0-owned backend xenstore.
- `libxl__device_pci_add_xenstore` (`libxl_pci.c:174-176`) and `libxl__device_pci_remove_xenstore` (`libxl_pci.c:243,250,257,272,298`): checked `atoi(num_devs)`, `atoi(state_before)`, and loop bounds `0..num-1`; all read from dom0-owned `/local/domain/0/backend/pci/<domid>/0`.
- `libxl_device_pci_assignable_list` (`libxl_pci.c:462-470`): checked `((*num) + 1) * sizeof(*new)` reallocation over dom0 `/sys/bus/pci/drivers/pciback`.
- `sysfs_dev_get_vendor` (`libxl_pci.c:543-555`), `sysfs_dev_get_device` (`libxl_pci.c:570-582`), `sysfs_dev_get_class` (`libxl_pci.c:597-609`): checked `fscanf` return handling (`uint16_t read_items` wraps `EOF` to `0xffff != 1`, caught by `!= 1`); all read dom0 sysfs.
- `libxl__device_pci_assignable_add` (`libxl_pci.c:783-797`): checked `strlen(name) > 64` bound and `isgraph(name[i])` loop (dom0-supplied name).
- `pci_multifunction_check` (`libxl_pci.c:1006-1026`): checked `1 << func` over dom0 `/sys/bus/pci/devices` entries (`func` in `0..7`).
- `pci_add_qmp_device_add_cb` (`libxl_pci.c:1170`): checked retry counter bound `pas->retries++ < 10`.
- `pci_add_qmp_query_pci_cb` (`libxl_pci.c:1241-1276`): checked JSON array traversal (`libxl__json_array_get` checks `i >= array->count` in `libxl_json.c:837`), `long long` to `int` truncation of QMP `slot`/`function`, `PCI_DEVFN(dev_slot, dev_func)` bit masking (`(slot & 0x1f) << 3 | (func & 0x07)` in `libxl_internal.h:761`), and missing validation of stubdomain-supplied `dev_func` against expected function `0` or requested `pci->vdevfn & 0x7`.
- `pci_add_dm_done` (`libxl_pci.c:1319,1346-1374,1394`): checked 64-bit `unsigned long long start, end, flags, size` BAR calculations (`size = end - start + 1`, `(size + (XC_PAGE_SIZE - 1)) >> XC_PAGE_SHIFT`) and legacy IRQ range check `irq > 0 && irq < PCI_IRQ_LINE_LIMIT` (`0xff`).
- Leads produced: `X44-0240-04`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses across `libxl_pci.c:1-1465` (`is_pci_in_array:362`, `libxl__is_igd_vga_passthru:632`, `libxl__device_pci_assignable_add:792`, `name2bdf:879`, `pci_add_qmp_query_pci_cb:1241,1248`).
- This file is dom0 userspace toolstack (`libxl`), not the Xen hypervisor, and no attacker-supplied value is used as an array index (`pci_add_qmp_query_pci_cb` iterates sequentially via `i` and `j`).
- Leads produced: none.

## c. Guest memory read twice (double fetch) and guest handle copies
- This file is dom0 userspace toolstack (`libxl`), with no hypervisor `copy_from_guest`/`copy_to_guest`/`guest_handle_okay` calls.
- Checked xenstore re-reads across transactions and waits:
  - `libxl__device_pci_add_xenstore` (`libxl_pci.c:158,202-220`): reads `num_devs` outside transaction `t` (dom0-owned `be_path`, guest read-only).
  - `libxl__device_pci_remove_xenstore` (`libxl_pci.c:244,250-255,272-286`): reads `be_path/state` into `state_before` once at line 244, then waits on `be_path/state` in `libxl__wait_for_backend` at lines 251 and 282 while a PV guest or stubdomain can transition `fe_path/state` (e.g., to `Closed` or directly to `Connected`) between reads.
- Leads produced: `X44-0240-03`.

## d. Locking, event/timer lifetime, teardown races, and use after free
- Checked file locks: `libxl__lock_domain_userdata` in `libxl__device_pci_add_xenstore` (`libxl_pci.c:185-225`) is released in `out:` on every path.
- Checked xenstore transactions: `libxl__device_pci_add_xenstore` (`libxl_pci.c:202-223`) aborts `t` in `out:`; `libxl__device_pci_remove_xenstore` (`libxl_pci.c:274-279,289-338`) commits or retries on `EAGAIN`.
- Checked `libxl__ev_qmp` and `libxl__ev_time` state machines across `do_pci_add` (`1064-1105`), `pci_add_qmp_device_add` (`1107-1155`), `pci_add_qmp_device_add_cb` (`1157-1190`), `pci_add_qmp_device_add_retry` (`1192-1199`), `pci_add_qmp_query_pci_cb` (`1201-1290`), `pci_add_timeout` (`1292-1299`), and `pci_add_dm_done` (`1310-1465`):
  - `pci_add_qmp_device_add_cb` (`libxl_pci.c:1165-1181`) registers `&pas->timeout_retries` on a QMP error without calling `libxl__ev_qmp_dispose(gc, qmp)` and without guarding against re-entry. Because `qmp_ev_handle_message` (`libxl_qmp.c:1828`) leaves `qmp` in `qmp_state_connected` with `POLLIN` active, a subsequent QMP error/disconnect from the stubdomain re-enters `pci_add_qmp_device_add_cb` and double-registers `&pas->timeout_retries`, self-looping `root->abortables` and `CTX->etimes` and orphaning an `osevent_hook_nexus` pointing into `pas`.
- Leads produced: `X44-0240-01`.

## e. Reference counts and resource/capability leaks
- Checked file/directory handles and memory allocations across `libxl_pci.c:1-1465`: `sysfs_write_bdf:376,388`, `libxl_device_pci_assignable_list:448-484`, `sysfs_dev_get_vendor:546,554`, `sysfs_dev_get_device:573,581`, `sysfs_dev_get_class:599,608`, `pciback_dev_has_slot:674,691`, `pci_multifunction_check:995,1022,1028`, `pci_add_dm_done:1337-1414`, and `libxl__device_pci_add_xenstore:154,226`. All local descriptors and `DIR *` streams are closed on all exit paths.
- Checked Xen hypervisor permission grants (`xc_domain_ioport_permission`, `xc_domain_iomem_permission`, `xc_physdev_map_pirq`, `xc_domain_irq_permission`) and `pciback/allow_interrupt_control` in `pci_add_dm_done` (`libxl_pci.c:1346-1465`): none are revoked when a subsequent step (`libxl__device_pci_add_xenstore`, `xc_assign_device`, or downstream `device_pci_add_stubdom_wait`/QMP) fails.
- Leads produced: `X44-0240-02`.

## f. Error paths that leave state half-updated
- `pci_add_dm_done` (`libxl_pci.c:1346-1465`): BAR `ioport`/`iomem` permissions, legacy `pirq`/`irq` permissions, and `pciback/allow_interrupt_control` are granted before `xc_assign_device` (`1447`) and `libxl__device_pci_add_xenstore` (`1458`), with no rollback on error; a stubdomain-triggered failure in `libxl__device_pci_add_xenstore:166` (or in subsequent stubdom wait/QMP steps) leaves the device marked unassigned (`/libxl/pci/<bdf>/domid` deleted by `device_pci_add_done:1778`) while the stubdomain keeps all granted permissions.
- `libxl__device_pci_remove_xenstore` (`libxl_pci.c:250-286`): returns `ERROR_FAIL` on `libxl__wait_for_backend` timeout without removing `dev-<i>` or calling `libxl__device_destroy` (`349`), leaving the PCI device exported in `xen-pciback` while caller `pci_remove_done` (`2216`) discards the return value.
- Also checked dom0-only error handling quirks (no attacker trigger): `do_pci_add:1096-1101` (`default: rc = ERROR_INVAL; break;` overwritten by `rc = 0;` at `1101`), `libxl__create_pci_backend:117-120,132-135` and `libxl__device_pci_add_xenstore:215` (unchecked `xs_*`/`libxl__xs_writev`), `libxl__device_pci_assignable_remove:925` (unchecked `pciback_dev_unassign`), and `pci_add_dm_done:1392` (`goto out_no_irq` skips `permissive`/`allow_interrupt_control` when sysfs `irq` cannot be opened).
- Leads produced: `X44-0240-02`, `X44-0240-03`.

## g. Hypercall continuations, preemption, and unbounded work
- Userspace dom0 library (`libxl`), no hypercall continuations.
- Checked retry and wait loops:
  - `libxl__wait_for_backend` (`libxl_pci.c:166,251,282` -> `libxl_device.c:1476-1496`): bounded to `watchdog = 100` (10s).
  - `libxl__device_pci_add_xenstore` (`libxl_pci.c:202-220`) and `libxl__device_pci_remove_xenstore` (`libxl_pci.c:271-279,288-338`): `EAGAIN` loops touch only dom0-owned `be_path` (and `fe_path` under dom0-owned `roperm` `/local/domain/<domid>/device` when `xend_suspend_evtchn_compat` is false, which is the default in `libxl_create.c:89`), so guests cannot cause unbounded transaction retries.
  - `pci_add_qmp_query_pci_cb` (`libxl_pci.c:1241,1248`): bounded by `QMP_MAX_SIZE_RX_BUF` (1 MiB in `libxl_qmp.c`).
  - `pci_add_qmp_device_add_cb` (`libxl_pci.c:1170-1177`): retry count is bounded (`< 10`), but double-registering `&pas->timeout_retries` creates a self-cycle in `CTX->etimes` (`libxl_event.c:489`), causing unbounded spinning (`LIBXL_TAILQ_INSERT_SORTED` / poll traversal) under `CTX_LOCK`.
- Leads produced: `X44-0240-01`.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, or `abort()` paths reachable by a guest
- Checked `libxl_pci.c:1-1465` directly: no `assert()`/`abort()` calls inside the chunk.
- Checked NULL dereferences in `libxl__device_pci_remove_xenstore:260,301,305,309` (`sscanf(xsdev, ...)` and `strlen(tmp)` without NULL checks): all read dom0-owned `be_path`, unreachable by guests.
- Checked downstream assertions reachable from this chunk: double-registration of `&pas->timeout_retries` in `pci_add_qmp_device_add_cb:1172` allows two retry timers to fire `pci_add_qmp_device_add_retry` -> `pci_add_qmp_device_add` -> `libxl__ev_qmp_send`, hitting `assert(ev->state == qmp_state_disconnected || ev->state == qmp_state_connected)` at `libxl_qmp.c:1939` and aborting the dom0 toolstack process.
- Leads produced: `X44-0240-01`.

## i. Uninitialized data copied to a guest
- Checked all writes visible to guests or stubdomains:
  - `libxl_create_pci_backend_device` (`libxl_pci.c:54-73`) and `libxl__create_pci_backend` (`libxl_pci.c:87-136`): write formatted ASCII strings via `GCSPRINTF` into `be_path` and `fe_path`; all fields are initialized.
  - `pci_add_qmp_device_add` (`libxl_pci.c:1107-1155`): serializes initialized `libxl_device_pci` fields into JSON strings/booleans for QMP `device_add`.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM and PVH path differences; other vCPUs
- Userspace 64-bit dom0 library, no 32-bit hypercall compat translation.
- Checked PV vs HVM vs stubdomain branches across `libxl_pci.c:1-1465`:
  - `libxl__device_pci_add_xenstore:165` and `libxl__device_pci_remove_xenstore:250,281` execute `libxl__wait_for_backend` only for `domtype == LIBXL_DOMAIN_TYPE_PV` (which includes PV64 Linux stubdomains in Qubes OS).
  - `pci_add_qmp_device_add_cb:1167` executes the retry timer path only when `libxl_get_stubdom_id(CTX, qmp->domid) != 0` (HVM with stubdomain, Qubes OS default).
  - `pci_add_dm_done:1425` (Qubes patch `0617`) writes `pciback/allow_interrupt_control` only when `libxl_is_stubdom(ctx, domid, NULL)` is true.
  - `pci_add_dm_done:1448-1454` (Qubes patch `1014`) relaxes `xc_assign_device` `EOPNOTSUPP` only for PV domains when dom0 `/proc/cmdline` sets `qubes.enable_insecure_pv_passthrough` (off by default).
  - `pci_add_dm_done:1457` calls `libxl__device_pci_add_xenstore` only when `!libxl_get_stubdom_id(CTX, domid)`, which skips creating `/local/domain/0/backend/pci/<hvm_domid>/0` for HVM-with-stubdomain and discards QMP-parsed `pas->pci.vdevfn` in that mode.
- Leads produced: `X44-0240-01`, `X44-0240-02`, `X44-0240-03`, `X44-0240-04`.

## k. XSM and privilege boundaries
- `libxl` executes in privileged dom0; checked xenstore permissions and Xen hypervisor capability grants issued by this chunk:
  - `libxl__create_pci_backend:111-114,126-129`: `be_perms` grants dom0 ownership and `domid` `XS_PERM_READ`; `fe_perms` grants `domid` ownership and dom0 `XS_PERM_READ`.
  - `pci_info_xs_*` (`libxl_pci.c:398-437`): operates under `/libxl/pci`, inheriting root `/` `n0` (dom0-only) xenstore permissions (`tools/xenstored/core.c:2332`).
  - `pci_add_dm_done:1352-1455`: grants `xc_domain_ioport_permission`, `xc_domain_iomem_permission`, `xc_physdev_map_pirq`, `xc_domain_irq_permission`, `pciback/allow_interrupt_control`, and `xc_assign_device` without revoking them when attach fails.
- Leads produced: `X44-0240-02`.

## l. Chunk XSA history (`XSA-57`, `XSA-61`, `XSA-302`, `XSA-476`)
- `XSA-57` (`28d386fc4341`, xenstore frontend node permissions): checked `libxl__create_pci_backend:111-135`. Commit `0fdb48ffe7a1` replaced `libxl__device_generic_add` with direct `xs_set_permissions(fe_perms)` followed by `libxl__xs_writev(front)`, making `fe_path/backend` and `fe_path/backend-id` writable by `domid` again; checked all dom0 consumers (`libxl_pci.c` hardcodes `backend_domid = 0` and `xen-pciback` reads dom0-owned `be_path/frontend`), so no dom0 consumer trusts `fe_path/backend*`.
- `XSA-61` (`826eb17271d3`, suppress HVM assignment without IOMMU): commit noted it was a stopgap for missing error recovery in libxl's PCI assignment paths; `pci_add_dm_done:1346-1465` still lacks error-path rollback of `iomem`/`ioport`/`pirq`/`irq` permissions -> `X44-0240-02`.
- `XSA-302` (`319f9a0ba94c`, PCI quarantine to `DOMID_IO`): checked `libxl__device_pci_assignable_add:855-860` and `libxl__device_pci_assignable_remove:914-919`. Quarantine/de-quarantine calls remain intact in those functions, but `X44-0240-02` leaks direct BAR `iomem`/`ioport` permissions to a stubdomain across quarantine/reassignment, and `X44-0240-04` allows skipping `libxl__device_pci_reset` on detach/destroy in non-stubdom HVM configurations.
- `XSA-476` (`421432b82218`, 64-bit BAR address truncation leaving `iomem` permission granted): checked `pci_add_dm_done:1319,1346-1374` — uses 64-bit `unsigned long long` (`0x%llx`), so no truncation occurs on grant, but the same underlying defect (leaving `iomem`/`ioport` BAR permissions granted on an untrusted domain for a device no longer assigned to it) is actively triggerable via missing error rollback in `pci_add_dm_done` -> `X44-0240-02`.
- Leads produced: `X44-0240-02`, `X44-0240-04`.

## `scope.tsv` reachability note verification
`scope.tsv` for `r44 tools/libs/light/libxl_pci.c` classifies the file as `G` with the note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies."*
- Confirmed `G` (accurate): `libxl` parses untrusted QMP replies and socket events from the stub domain (`pci_add_qmp_device_add_cb:1157`, `pci_add_qmp_query_pci_cb:1201`), and reads dom0 `xen-pciback` state (`be_path/state`) driven by the PV stubdomain/guest's `fe_path/state` writes (`libxl__device_pci_add_xenstore:166`, `libxl__device_pci_remove_xenstore:244,251,282`).
- Inaccurate parts in `r44` (`libxl_pci.c:1-1465`):
  1. `r44` removed `qemu-xen-traditional` (`qemu_pci_add_xenstore` / `pci_add_qemu_trad_watch_state_cb`), so `libxl_pci.c:1-1465` never reads `device-model/<id>/` xenstore nodes (that existed in `r43:1029-1104,1188-1211`).
  2. PCI backends are hardcoded to dom0 (`backend_domid = 0` at `libxl_pci.c:80,102,156,237`), so `libxl_pci.c` never reads a driver-domain backend tree (`sys-net`, `sys-usb`).
  3. `libxl_pci.c:1-1465` does not directly read any guest-writable node under `/local/domain/<id>/` (`/local/domain/<id>/name` and `/local/domain/<id>/target` are dom0-owned `roperm`, and `/local/domain/<id>/device` is dom0-owned `roperm` under default `xend_suspend_evtchn_compat = false`).
