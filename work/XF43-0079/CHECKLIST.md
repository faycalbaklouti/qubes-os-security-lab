# Bug-Class Checklist — X43-0079 (`tools/libs/light/libxl_pci.c:1-1415`, tree `r43`)

## `scope.tsv` reachability note verification

`scope.tsv` classifies `tools/libs/light/libxl_pci.c` (`r43`) as class `G` with the note:
"libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (`sys-net`, `sys-usb`) can write, or QMP replies".

Checking lines 1-1415 against the code:
- **Class `G` is accurate**: dom0 `libxl` processes QMP replies and socket events from a PV64 Linux stub domain (`pci_add_qmp_device_add_cb:1264-1297`, `pci_add_qmp_query_pci_cb:1308-1397`), waits on `xen-pciback` backend state transitions driven indirectly by a PV stub domain or PV guest's frontend `/local/domain/<id>/device/pci/0/state` (`libxl__device_pci_add_xenstore:161-165`, `libxl__device_pci_remove_xenstore:246-251,277-282`), and in `r43` reads stubdomain-writable `/local/domain/<dm_domid>/device-model/<domid>/{state,parameter}` nodes on the non-default `qemu-xen-traditional` path (`pci_ins_check:1028-1040`, `qemu_pci_add_xenstore:1042-1081`, `check_qemu_running:1083-1102`, `pci_add_qemu_trad_watch_state_cb:1191-1212`).
- **Two inaccuracies in the `scope.tsv` note**:
  1. `libxl_pci.c:1-1415` never reads any driver-domain backend tree: `backend_domid` is hardcoded to `0` (`libxl__device_from_pci:76`, `libxl__create_pci_backend:98`, `libxl__device_pci_add_xenstore:152`, `libxl__device_pci_remove_xenstore:233`). PCI backends always reside in dom0 (`xen-pciback`).
  2. `libxl_pci.c:1-1415` does not directly read guest-writable nodes under `/local/domain/<id>/` (it reads dom0-owned `/local/domain/<id>/name` via `libxl__domid_to_name:105`, dom0-owned `/local/domain/<id>/image/device-model-domid` via `libxl_get_stubdom_id`, dom0-private `/libxl/pci/*`, and dom0-owned `/local/domain/0/backend/pci/<id>/0/*`).

---

## Per-class checks

### a. Sizes, counts and indices from a guest
- Checked `pci_encode_bdf` (`28-38`): masks `bus & 0xff`, `dev & 0x1f`, `func & 0x7`; `domain` is dom0-supplied `int` shifted by 16 (`32`).
- Checked `libxl__device_pci_add_xenstore` (`154,170-173`) and `libxl__device_pci_remove_xenstore` (`236-265,294-331`): `num_devs` is parsed with `atoi` from dom0-owned `/local/domain/0/backend/pci/<domid>/0/num_devs` (`be_perms` grants only `XS_PERM_READ` to `domid` at `107-110`).
- Checked `libxl_device_pci_assignable_list` (`454-478`) and `pci_multifunction_check` (`997-1022`): `sscanf` parses dom0 sysfs directory entries (`func` in `0..7` from Linux PCI sysfs).
- Checked `libxl__device_pci_assignable_add` (`779-793`): `name` length capped at `<= 64` and restricted to `isgraph`; `name` is dom0-supplied.
- Checked `qemu_pci_add_xenstore` (`1053,1070-1078`) and `pci_ins_check` (`1028-1040`): unchecked `NULL` pointers read from stubdomain-writable xenstore `/state` and `/parameter` passed directly to `strcmp` (`1036`), `sscanf` (`1074`), and `strlen` (`1078`).
- Checked `pci_add_qmp_query_pci_cb` (`1348-1383`): QMP receive buffer is bounded at `QMP_MAX_SIZE_RX_BUF` (1 MiB, `libxl_qmp.c:89,1559`); `libxl__json_array_get` bounds `i < array->count` (`libxl_json.c:559`); `dev_slot` and `dev_func` (`int` assigned from `long long` via `libxl__json_object_get_integer`) are masked by `PCI_DEVFN(dev_slot, dev_func)` (`(((slot & 0x1f) << 3) | (func & 0x07))`, `libxl_internal.h:760`), but `dev_func` is never checked against `0` (for single-function passthrough) or requested `PCI_FUNC(pci->vdevfn)`.
- Leads produced: `X43-0079-04`, `X43-0079-05`, `X43-0079-06`.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Userspace dom0 toolstack (`libxenlight.so` running in `libvirtd`/`xl`), not hypervisor kernel code; Xen's `array_index_nospec()` / `evaluate_nospec()` primitives do not exist in `tools/libs/light/`.
- Checked all array indexing in lines 1-1415: `is_pci_in_array` (`357-358`), `libxl__is_igd_vga_passthru` (`627-628`), `libxl__device_pci_assignable_add` (`787-788`), `name2bdf` (`871-875`), `pci_add_qmp_query_pci_cb` (`1348,1355` via `libxl__json_array_get`). None use guest-supplied indices for speculative secret disclosure.
- Leads produced: none.

### c. Guest memory read twice (double fetch) / unchecked guest handles
- Not applicable to hypervisor `copy_from_guest`/`copy_to_guest` macros (userspace dom0 library).
- Checked xenstore double-reads of untrusted nodes:
  - `qemu_pci_add_xenstore` (`1052-1079`): reads `/state` at `1053` and `/parameter` at `1070` from stubdom-writable `device-model/<domid>/` outside any xenstore transaction and without `NULL` checks; a stubdom can remove `/state` between `check_qemu_running` (`1203`) and line `1053` (TOCTOU leading to `NULL` dereference in `pci_ins_check:1036` and `strlen:1078`) or remove `/parameter` before line `1070` (`NULL` dereference in `sscanf:1074`).
  - `libxl__device_pci_add_xenstore` (`154,198-216`) and `libxl__device_pci_remove_xenstore` (`236-240,255,270-334`): read dom0-owned `be_path`, not guest-writable nodes.
- Leads produced: `X43-0079-04`, `X43-0079-05`.

### d. Locking, event-loop lifetimes, races with teardown, use after free
- Checked `libxl__device_pci_add_xenstore` (`180-220`): acquires `libxl__lock_domain_userdata` for `!is_stubdomain && !starting` and unlocks on `out:` (`220`).
- Checked async event / timer / QMP state machine in `do_pci_add` (`1138-1189`), `pci_add_qmp_device_add` (`1214-1262`), `pci_add_qmp_device_add_cb` (`1264-1297`), `pci_add_qmp_device_add_retry` (`1299-1306`), `pci_add_qmp_query_pci_cb` (`1308-1397`), and `pci_add_timeout` (`1399-1406`):
  - `do_pci_add` initializes `xswait`, `qmp`, `timeout`, and `timeout_retries` (`1147-1152`), and `pci_add_dm_done` disposes `qmp` (`1438`) and deregisters `timeout` (`1557`) and `timeout_retries` (`1558`).
  - In `pci_add_qmp_device_add_cb` (`1272-1288`), after a QMP error reply, `qmp_ev_handle_message` (`libxl_qmp.c:1770-1776`) leaves `qmp` in `qmp_state_connected` with `efd` registered for `POLLIN` (`libxl_qmp.c:1180,1191`) and `qmp->callback == pci_add_qmp_device_add_cb`. `pci_add_qmp_device_add_cb` registers `&pas->timeout_retries` (`1279`) without calling `libxl__ev_qmp_dispose(gc, qmp)`. A stubdom socket close (`POLLHUP`) or unexpected JSON frame within 1 s re-enters `pci_add_qmp_device_add_cb` via `qmp_ev_fd_callback` (`libxl_qmp.c:1445`) and registers `&pas->timeout_retries` a second time, self-looping `CTX->etimes` (`libxl_event.c:489`, `xen_list.h:450-455`) and `root->abortables` (`libxl_event.c:2360`) and overwriting `ev->nexus` (`libxl_event.c:300-312`), producing permanent `CTX_LOCK` hang, NULL function pointer call (`libxl_event.c:632`), `assert()` abort (`libxl_qmp.c:1886`), or heap UAF on freed `GCNEW(pas)` in `libvirtd`.
- Checked `libxl__device_pci_assignable_remove` (`895-952`): de-quarantines PCI device from `DOMID_IO` back to dom0's IOMMU (`910`) before calling `pciback_dev_unassign` (`921`), creating a race window (and permanent exposure if unbind fails) if an untrusted PV stubdomain still holds the device in `xen-pciback`.
- Leads produced: `X43-0079-01`, `X43-0079-03`.

### e. Reference counts and resource leaks on error paths
- Checked file descriptors (`open`/`close`), `FILE *` (`fopen`/`fclose`), `DIR *` (`opendir`/`closedir`), xenstore transactions (`libxl__xs_transaction_start`/`abort`), and `libxl__flock` across all 41 functions:
  - `sysfs_write_bdf` (`372-384`), `libxl_device_pci_assignable_list` (`444-480`), `sysfs_dev_get_vendor` (`542-550`), `sysfs_dev_get_device` (`569-577`), `sysfs_dev_get_class` (`595-604`), `pciback_dev_has_slot` (`670-687`), `pci_multifunction_check` (`991-1024`): all close descriptors/streams/dirs on every path.
  - `libxl__device_pci_add_xenstore` (`149-165,218-223`): early returns at `158` and `164` occur before `libxl__lock_domain_userdata`, `libxl__get_domain_configuration`, and `libxl__xs_transaction_start`, so nothing is leaked; `d_config` is only zero-initialized at `150`.
  - `libxl__device_pci_remove_xenstore` (`270-275,285-334`): transactions are always ended by `xs_transaction_end` (note non-`EAGAIN` errors are ignored rather than reported).
  - `pci_add_qmp_device_add_cb` (`1279`): double-registering `&pas->timeout_retries` orphans the first `libxl__osevent_hook_nexus` (`libxl_event.c:300-312`).
- Leads produced: `X43-0079-01`.

### f. Error paths that leave state half-updated
- Checked `libxl__device_pci_remove_xenstore` (`246-350`):
  - On PV wait failure (`247-250` or `278-281`), returns `ERROR_FAIL` before `retry_transaction2` (`285`) and `libxl__device_destroy` (`345`), leaving `be_path/state = XenbusStateReconfiguring` (`7`), `state-i = XenbusStateClosing` (`5`), and the device exported in `xen-pciback`, while caller `pci_remove_done:2373` discards the return value and `pci_remove_stubdom_done:2362` passes `0`.
  - Worse, when `num >= 2`, a PV stubdom can jump `fe_path/state` to `XenbusStateConnected` without entering `XenbusStateReconfiguring`, causing `xen_pcibk_frontend_changed` (`drivers/xen/xen-pciback/xenbus.c:534-538`) to switch `be_path/state` back to `Connected` without calling `xen_pcibk_remove_device()`, so `libxl__device_pci_remove_xenstore` deletes `dev-i` and returns `0` while `xen-pciback` keeps the device exported.
- Checked `libxl__device_pci_assignable_remove` (`910-925`): ignores the return value of `pciback_dev_unassign` (`921`) after already calling `xc_deassign_device(DOMID_IO)` (`910`), leaving the device de-quarantined in dom0's IOMMU if unbinding fails.
- Checked `do_pci_add` (`1179-1185`): `default: rc = ERROR_INVAL; break;` is immediately overwritten by `rc = 0;` at `1185` (dom0-only config bug; noted in ledger, not guest-triggerable).
- Checked `libxl__device_pci_assignable_add` (`813-856`): if `pciback_dev_assign` (`835`) fails, `/libxl/pci/<bdf>/driver_path` remains written (`822`), harmless for future rebind; if `xc_assign_device(DOMID_IO)` (`851`) fails, device remains bound to `pciback` (dom0-only error path).
- Leads produced: `X43-0079-02`, `X43-0079-03`.

### g. Hypercall continuations and preemption / unbounded work
- Userspace dom0 toolstack (no hypercall continuations).
- Checked polling/loop bounds:
  - `libxl__wait_for_backend` (`libxl_device.c:1492-1516`, called at `162,247,278`): bounded to 100 iterations x 100 ms = 10 s.
  - `libxl__wait_for_device_model_deprecated` (`1067`): bounded to `LIBXL_DEVICE_MODEL_START_TIMEOUT` (`libxl_exec.c:188`).
  - `pci_add_qmp_device_add_cb` (`1277`): retry counter bounded to 10 retries, and outer `pas->timeout` in `do_pci_add` (`1174`) bounded to `LIBXL_QMP_CMD_TIMEOUT` (10 s). However, double-registering `pas->timeout_retries` creates a self-loop in `CTX->etimes` (`libxl_event.c:489`) and `root->abortables` (`libxl_event.c:2360`) causing an unbounded infinite loop under `CTX_LOCK`!
  - `pci_add_qmp_query_pci_cb` (`1348-1383`): bounded by `QMP_MAX_SIZE_RX_BUF` (1 MiB).
- Leads produced: `X43-0079-01`.

### h. `ASSERT()` / `assert()` / `BUG()` / crash paths reachable by a guest
- Checked `assert()` calls reachable via lines 1-1415:
  - `libxl__ev_qmp_send` (`libxl_qmp.c:1886`): `assert(ev->state == qmp_state_disconnected || ev->state == qmp_state_connected)`. Reachable by a stubdomain via `pci_add_qmp_device_add_cb` (`1279`) double-registering `pas->timeout_retries` so two nexi invoke `pci_add_qmp_device_add_retry` -> `pci_add_qmp_device_add` -> `libxl__ev_qmp_send` back-to-back while `qmp` is in `waiting_lock`/`connecting`/`waiting_reply` (or hitting `NULL` `etime->func` at `libxl_event.c:632`).
  - `qemu_pci_add_xenstore` (`1074,1078`) and `pci_ins_check` (`1036`): direct `SIGSEGV` via unchecked `NULL` pointers from stubdom-writable xenstore.
- Note: `libxl` is compiled without `-DNDEBUG` in Qubes, so `assert()` terminates `libvirtd`/`xl` with `SIGABRT`.
- Leads produced: `X43-0079-01`, `X43-0079-04`, `X43-0079-05`.

### i. Uninitialised data copied to a guest
- Checked data written to guest-readable xenstore or sent over QMP:
  - `libxl_create_pci_backend_device` (`50-69`), `libxl__create_pci_backend` (`83-132`), `libxl__device_pci_add_xenstore` (`134-224`), `qemu_pci_add_xenstore` (`1055-1064`), `pci_add_qmp_device_add` (`1214-1262`): all strings are formatted from explicitly initialized `libxl_device_pci` fields or string literals via `GCSPRINTF`/`libxl__qmp_param_add_*`. No uninitialized stack or struct padding bytes are exposed.
- Leads produced: none.

### j. 32-bit compat translation; PV / HVM / PVH path differences; other vCPUs
- 64-bit x86_64 dom0 toolstack only (no 32-bit compat hypercall layer).
- Checked PV vs HVM vs PVH paths in lines 1-1415:
  - `libxl__device_pci_add_xenstore` (`161`) and `libxl__device_pci_remove_xenstore` (`246,277`): `libxl__wait_for_backend` runs only when `domtype == LIBXL_DOMAIN_TYPE_PV` (which includes PV64 Linux stubdomains under Qubes defaults!).
  - `do_pci_add` (`1159`): QMP/qemu-trad device-model path runs only for `LIBXL_DOMAIN_TYPE_HVM`; PV (including stubdomains) and PVH go straight to `pci_add_dm_done`.
  - `pci_add_qmp_device_add_cb` (`1274`): retry path is gated on `libxl_get_stubdom_id(CTX, qmp->domid) != 0` (HVM with stubdomain — Qubes default).
  - `pci_add_qmp_query_pci_cb` (`1378`): downstream `pci_add_dm_done` (`1552`) skips `libxl__device_pci_add_xenstore` when `libxl_get_stubdom_id(CTX, domid) != 0`, so `pci->vdevfn` is only persisted for non-stubdom HVM domains.
- Leads produced: `X43-0079-01`, `X43-0079-02`, `X43-0079-06`.

### k. XSM / privilege checks
- `libxl` runs in dom0 (`DOMID_SELF = 0`) with full toolstack privileges; no `xsm_*` checks live inside `libxl_pci.c`.
- Checked xenstore ACLs set in `libxl__create_pci_backend` (`107-110,122-125`):
  - `be_path` (`/local/domain/0/backend/pci/<domid>/0`): `be_perms[0] = {0, XS_PERM_NONE}`, `be_perms[1] = {domid, XS_PERM_READ}` — dom0-only writable, `domid` read-only.
  - `fe_path` (`/local/domain/<domid>/device/pci/0`): `fe_perms[0] = {domid, XS_PERM_NONE}`, `fe_perms[1] = {0, XS_PERM_READ}` — `domid` writable.
  - `/libxl/pci`: inherits dom0-only root permissions (`n0`).
- Checked IOMMU / quarantine privilege boundary in `libxl__device_pci_assignable_add` (`851`) and `libxl__device_pci_assignable_remove` (`910-921`): `libxl__device_pci_assignable_remove` de-quarantines a device back to dom0 (`xc_deassign_device(DOMID_IO)`) before unbinding it from `xen-pciback` and ignores unbind failure.
- Leads produced: `X43-0079-03`.

### l. Chunk's own XSA history (`XSA-57`, `XSA-61`, `XSA-302`, `XSA-476`)
- **`XSA-57` (`28d386fc4341` + 2)**: Restricted guest-writable frontend xenstore nodes and moved `libxl` private metadata to `/libxl/`.
  - Re-checked lines 1-1415 for reliance on guest/stubdom-writable xenstore nodes: `libxl__create_pci_backend` (`107-125`) sets `be_path` read-only to `domid`, and `/libxl/pci` is dom0-only; **however**, `qemu_pci_add_xenstore` (`1053,1070-1078`) and `pci_ins_check` (`1036`) still trust stubdom-writable `device-model/<domid>/{state,parameter}` without `NULL` checks (`X43-0079-04`, `X43-0079-05`), and `libxl__device_pci_remove_xenstore` (`246-282`) relies on untrusted PV frontend transitions to detach a device in `xen-pciback` (`X43-0079-02`).
- **`XSA-61` (`826eb17271d3` + 2)**: Added `xc_test_assign_device` in `libxl__device_pci_add` (`1708`, outside chunk lines 1-1415) so HVM PCI attach fails if no IOMMU or device already assigned. Lines 1-1415 do not bypass this check.
- **`XSA-302` (`319f9a0ba94c` + 5)**: Added `DOMID_IO` PCI quarantine in `libxl__device_pci_assignable_add` (`851`) and de-quarantine in `libxl__device_pci_assignable_remove` (`910`).
  - Re-checked the fixed sites directly: `libxl__device_pci_assignable_add` (`813,835,851`) properly unbinds dom0 driver -> binds `pciback` -> quarantines into `DOMID_IO`. **However**, `libxl__device_pci_assignable_remove` (`910,921`) performs the reverse in the unsafe order: it de-quarantines from `DOMID_IO` back to dom0's IOMMU at line `910` **before** unbinding from `xen-pciback` at line `921` and ignores `pciback_dev_unassign` errors (`X43-0079-03`).
- **`XSA-476` (`421432b82218` + 4)**: Fixed 64-bit BAR address truncation (`unsigned int` -> `uint64_t`) in `pci_remove_detached` (`2229`, outside chunk lines 1-1415). Checked all integer parsing and BAR/BDF formatting in lines 1-1415: no 64-bit address truncation exists in lines 1-1415 (BDF components are 16/8/5/3-bit integers; `sysfs_dev_get_class` uses `unsigned long`).
- Leads produced: `X43-0079-02`, `X43-0079-03`, `X43-0079-04`, `X43-0079-05`.
