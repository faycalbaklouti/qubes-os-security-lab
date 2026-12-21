# Bug-Class Checklist: X43-0077 (`tools/libs/light/libxl_internal.h:2345-3591`, tree `r43`)

Chunk scope: 1,247 lines containing 4 `static inline` functions (`libxl__device_disk_local_init`, `libxl__conversion_helper_inuse`, `libxl__stream_read_inuse`, `libxl__stream_write_inuse`), 10 preprocessor macros (`DEVICE_MODEL_XS_PATH`, `EGC_GC`, `LIBXL_INIT_EGC`, `EGC_INIT`, `CTX_UNLOCK_EGC_FREE`, `AO_CREATE`, `AO_INPROGRESS`, `AO_CREATE_FAIL`, `AO_GC`, `STATE_AO_GC`), 13 internal struct/typedef definitions, and internal function prototypes.

## Reachability Note Check Against `scope.tsv`

`scope.tsv` classifies `tools/libs/light/libxl_internal.h` as `G` with the note: "libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies". At the file level, class `G` matches the wave's header rule because other chunks of `libxl_internal.h` define inline helpers compiled into guest-facing files, and lines 2346-2348 (`DEVICE_MODEL_XS_PATH`), 2384-2558 (`EGC_*`/`AO_*` macros), and 2754-2786 (`struct libxl__ao_device`) are used across device-model and device-management paths. Within chunk `X43-0077` specifically, however, none of the 4 compiled inline functions are called on paths exposed to an untrusted qube, stub domain, or driver domain under Qubes OS defaults: `libxl__device_disk_local_init` is called only from `tools/libs/light/libxl_bootloader.c:473` (dom0 bootloader path, skipped for HVM at line 409 and when `info->bootloader == NULL` at line 415), and `libxl__conversion_helper_inuse`, `libxl__stream_read_inuse`, and `libxl__stream_write_inuse` are called only from `libxl_convert_callout.c`, `libxl_stream_read.c`, and `libxl_stream_write.c` (dom0 save/restore/migration and Remus/COLO paths, which Qubes OS does not use and `tools-selection.tsv` excludes).

## Per-Class Review

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked all 4 inline functions (`libxl_internal.h:3093-3096`, `3446-3448`, `3511-3514`, `3588-3591`): none accept guest-supplied sizes, counts, or indices or perform integer arithmetic (`libxl__device_disk_local_init` assigns `dls->rc = 0`; `libxl__conversion_helper_inuse` calls `libxl__ev_child_inuse(&chs->child)` checking `pid >= 0`; `libxl__stream_read_inuse` and `libxl__stream_write_inuse` return `stream->running`).
- Checked `DEVICE_MODEL_XS_PATH` (`libxl_internal.h:2346-2348`): formats `dm_domid` and `domid` with `%u` via `libxl__sprintf` and concatenates a compile-time literal `fmt`. Inspected all 23 call sites in `r43/tools/libs/light/` (`libxl_device.c:1485`, `libxl_dom_save.c:97,99,339,514`, `libxl_dom.c:1220`, `libxl_dm.c:2456,2458,2656,2835,2977,3039,3557`, `libxl_dom_suspend.c:533,642`, `libxl_pci.c:1052,1054,1069,1071,1164,1937,1939,1957,2035`); every caller passes a literal suffix with no extra variadic arguments and dom0-derived domids (`LIBXL_TOOLSTACK_DOMID`, `domid`, `dm_domid`, or `libxl_get_stubdom_id()` which reads `/local/domain/<id>/image/device-model-domid`, protected by `roperm` set in `libxl_create.c:881-884`).
- Checked size/count struct members in lines 2693-3572 (`libxl__async_exec_state.timeout_ms` at 2697; `libxl__ao_device.num_exec` at 2772; `libxl__multidev.{used,allocd}` at 2847; `libxl__datacopier_buf.{used,buf[1000]}` at 3154-3155; `libxl__datacopier_state.{maxsz,bytes_to_read,used}` at 3162-3174; `libxl__checkpoint_devices_state.{num_devices,num_nics,num_disks}` at 3338-3352): all are dom0-internal state declarations with no arithmetic in this header.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all lines `2345-3591` for array indexing: this is a dom0 userspace libxl header (not hypervisor code) and contains no guest-controlled array indexing. The only subscript expressions are constant index `egc[0]` on stack array `libxl__egc egc[1]` in `EGC_INIT` (2408) and `AO_CREATE` (2515), plus fixed-size struct member declarations `stdfds[3]` (2700), `buf[1000]` (3155), and `pipes[2]` (3221).
- Leads: none.

### c. Guest memory read twice (double fetch) or unchecked guest handles (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`)
- Hypervisor guest-memory copy primitives do not appear in this userspace header. Checked macro argument double-evaluation across all 10 macros in lines `2345-2558`:
  - `DEVICE_MODEL_XS_PATH` (2346-2348) and `STATE_AO_GC` (2556-2558) evaluate their arguments once.
  - `LIBXL_INIT_EGC` (2389-2395), `EGC_INIT` (2407-2409), and `AO_CREATE` (2510-2516) evaluate `egc` / `ctx` multiple times; checked callers in `r43/tools/libs/light/` (`libxl_event.c:2190,2247`, `libxl_internal.h:2408,2515`), all passing plain variables or `egc[0]`.
  - `AO_CREATE_FAIL(rc)` (2530-2538) evaluates `rc` twice (`assert(rc)` and `(rc)`); checked all 14 call sites across `r43/tools/libs/light/` (`libxl_device.c:1933`, `libxl_qmp.c:930`, `libxl_test_fdevent.c:78`, `libxl_create.c:2245,2388`, `libxl_domain.c:476,539,574,585,856,871,2279`, `libxl_internal.h:3819`), all passing the local variable `rc` or constant `ERROR_FAIL`.
- No xenstore or QMP double fetch occurs in lines `2345-3591`.
- Leads: none.

### d. Locking (missing lock, wrong order, lock dropped while state reused, RCU, races with teardown, UAF)
- Checked `CTX_UNLOCK_EGC_FREE` (`libxl_internal.h:2411-2415`) against `libxl_event.c:184,1621`: passes the osevent baton via `libxl__egc_ao_cleanup_1_baton(&egc->gc)` under `CTX_LOCK`, unlocks `CTX`, and then invokes `libxl__egc_cleanup_2_ul_cb_gc(egc)` unlocked so application callbacks may reenter libxl without deadlock.
- Checked `AO_CREATE` (2510-2516), `AO_INPROGRESS` (2518-2528), and `AO_CREATE_FAIL` (2530-2538) against `libxl_event.c:2043-2062,2162-2238`:
  - `AO_CREATE` unlocks `ctx` if `libxl__ao_create` returns NULL.
  - `AO_INPROGRESS` caches `ao__ctx = libxl__gc_owner(&ao->gc)` before releasing `CTX_LOCK`, runs `libxl__egc_cleanup_2_ul_cb_gc(egc)` unlocked while `ao->in_initiator` keeps `ao` pinned, re-acquires `CTX_LOCK`, runs `libxl__ao_inprogress(ao, ...)`, and unlocks `ao__ctx` without dereferencing `ao` after `libxl__ao_inprogress` may have freed it.
  - `AO_CREATE_FAIL` caches `ao__ctx` before `libxl__ao_create_fail(ao)` frees `ao`, calls `libxl__egc_ao_cleanup_1_baton(&egc->gc)` on the stack-allocated `egc->gc`, unlocks `ao__ctx`, and runs `libxl__egc_cleanup_2_ul_cb_gc(egc)`.
- Checked `LIBXL_INIT_EGC` (2389-2395) against `struct libxl__egc` (`libxl_internal.h:770-778`): all 5 fields (`gc`, `occurred_for_callback`, `aos_for_callback`, `aops_for_callback`, `ev_immediates`) are initialized.
- Checked all 4 inline functions (3093-3096, 3446-3448, 3511-3514, 3588-3591): called under `CTX_LOCK` by dom0-only state machines; none manipulate locks or free memory.
- Leads: none.

### e. Reference counts (pages, domains, RCU locks, grant map counts, error-path leaks/underflows)
- No hypervisor page, domain, RCU, or grant reference counts exist in this userspace header.
- Checked dom0 AO/EGC lifecycle cleanup in `AO_CREATE` (2510-2516), `AO_INPROGRESS` (2518-2528), `AO_CREATE_FAIL` (2530-2538), and `CTX_UNLOCK_EGC_FREE` (2411-2415): every path frees `egc->gc` and releases `CTX_LOCK`; `AO_CREATE_FAIL` destroys `ao`.
- None of the 4 inline functions allocate memory, open carefds/fds, or modify reference counts.
- Leads: none.

### f. Error paths leaving state half-updated
- Checked `AO_CREATE` (2514) and `AO_CREATE_FAIL` (2530-2538): failure paths release `CTX_LOCK`, destroy `ao`, pass the baton, and free `egc->gc`.
- Checked `libxl__device_disk_local_init` (3093-3096): sets only `dls->rc = 0` without clearing `dls->diskpath` or `dls->disk.vdev`. Inspected its sole caller `libxl__bootloader_run` (`libxl_bootloader.c:407,473`) and `libxl__bootloader_init` (`libxl_bootloader.c:295`) plus allocation in `libxl_create.c:2207`: `cdcs` is zero-allocated via `GCNEW(cdcs)` and `libxl__bootloader_init` clears `bl->dls.diskpath = NULL` and sets `bl->dls.ao = bl->ao` before any error jump to `bootloader_callback` -> `libxl__device_disk_local_initiate_detach`, so `dls` is never read half-initialized.
- Checked `libxl__conversion_helper_inuse` (3446-3448), `libxl__stream_read_inuse` (3511-3514), and `libxl__stream_write_inuse` (3588-3591): pure read-only queries with no error paths or state updates.
- Leads: none.

### g. Hypercall continuations and preemption (guest-controlled counters, progress, unbounded work)
- Not applicable to this dom0 userspace header: no hypercall handlers, continuations, or loops appear in lines `2345-3591`. All 4 inline functions and all 10 macros execute in constant time.
- Leads: none.

### h. `ASSERT()`-only checks and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` paths
- Grepped lines `2345-3591` for `assert`, `ASSERT`, `BUG`, `abort`, `panic`: only `assert(rc);` inside `AO_CREATE_FAIL(rc)` at line 2532 appears.
- Checked all 14 callers of `AO_CREATE_FAIL` in `r43/tools/libs/light/`: every caller invokes `AO_CREATE_FAIL` only on a verified non-zero error code (`if (rc)`, `rc ? ...`, `ERROR_FAIL`, or error label with non-zero `rc`). None of the 4 inline functions contain `assert()` or abort paths.
- Leads: none.

### i. Uninitialized data copied to a guest (padding, partial structures)
- Checked all structs and functions in lines `2345-3591` (`libxl__async_exec_state`, `libxl__ao_device`, `libxl__multidev`, `libxl__disk_local_state`, `libxl__datacopier_buf`, `libxl__datacopier_state`, `libxl__save_helper_state`, `libxl__checkpoint_device_instance_ops`, `libxl__checkpoint_devices_state`, `libxl__checkpoint_device`, `libxl__remus_state`, `libxl__conversion_helper_state`, `libxl__sr_record_buf`, `libxl__stream_read_state`, `libxl__stream_write_state`): all are dom0-internal structures; nothing in this chunk copies structures or padding to a guest.
- Leads: none.

### j. 32-bit compat translation; PV, HVM, and PVH differences; state of other vCPUs
- Hypervisor 32-bit compat translation and cross-vCPU state do not apply to this dom0 userspace header.
- Checked domain-type guards reaching the 4 inline functions: `libxl__bootloader_run` returns early for HVM (`libxl_bootloader.c:409`) and for PV/PVH without a configured dom0 bootloader (`libxl_bootloader.c:415`); `libxl__conversion_helper_state.hvm` (3428) is only used by legacy restore stream conversion, which Qubes does not invoke.
- Leads: none.

### k. XSM: privileged operations reachable by a stub domain or driver domain without an `xsm_*` check
- Hypervisor XSM hooks do not exist in this dom0 userspace header.
- Checked domain-scoped xenstore path isolation in `DEVICE_MODEL_XS_PATH` (`libxl_internal.h:2346-2348`): formats `/local/domain/%u/device-model/%u` with unsigned `dm_domid` and `domid` and compile-time literal `fmt`, preventing path traversal or cross-domain path substitution by a stub domain or guest.
- Leads: none.

### l. Chunk's own XSA history (`xsa-history.tsv`: XSA-57, XSA-175, XSA-258, XSA-368, XSA-409, XSA-443)
- Inspected the upstream fix commits in `/srv/qubes-lab/repos/xen` for all 6 XSAs recorded for `tools/libs/light/libxl_internal.h`:
  - `XSA-57` (`28d386fc4341`): added `libxl__xs_writev_perms` and `ro_fents` parameter to `libxl__device_generic_add` (outside lines 2345-3591) for read-only guest console nodes. Checked `DEVICE_MODEL_XS_PATH` (2346-2348) and its `libxl_get_stubdom_id()` callers for guest-writable xenstore path trust; `device-model-domid` resides under `dom_path/image` with `roperm` (`libxl_create.c:881-884`).
  - `XSA-175` (`e4dccc73a36f`): added `be_ptr_path` in `struct libxl__evgen_disk_eject` (outside lines 2345-3591) to avoid trusting guest-writable frontend `backend` pointers. No frontend-pointer dereference or path construction appears in lines 2345-3591.
  - `XSA-258` (`d8f65e68a7c1`): added `libxl__qemu_disk_format_string` declaration (outside lines 2345-3591) for explicit QMP cdrom format. No QMP or disk-format handling appears in lines 2345-3591.
  - `XSA-368` (`b0d7739f10dc` / upstream `dae3c3e8b257`): added `libxl__domain_suspend_dispose` at line ~3617 (outside lines 2345-3591) because `do_domain_soft_reset` used an uninitialized/undisposed `libxl__domain_suspend_state` and triggered an `assert()` abort. Checked all state structs and init/inuse helpers in lines 2345-3591 for the same class of uninitialized-state bug: `LIBXL_INIT_EGC` initializes every field of `struct libxl__egc`; `libxl__device_disk_local_init`'s sole caller (`libxl_bootloader.c:407,473`) zero-allocates via `GCNEW` and initializes `dls.diskpath`/`dls.ao`; and the three `*_inuse` predicates read fields initialized by `libxl__conversion_helper_init` (`libxl_convert_callout.c:42`), `libxl__stream_read_init` (`libxl_stream_read.c:212`), and `libxl__stream_write_init` (`libxl_stream_write.c:214`).
  - `XSA-409` (`7c3bbd940dd8`): added `libxl__domain_set_paging_mempool_size` declaration (outside lines 2345-3591). No mempool accounting exists in lines 2345-3591.
  - `XSA-443` (`9c114178ffd7`): added `LIBXL_BOOTLOADER_TIMEOUT` and `libxl__bootloader_state.time` (outside lines 2345-3591) to time-limit restricted bootloaders. Checked `libxl__device_disk_local_init` (3093-3096): it performs no waiting and is only called on the dom0 bootloader path unused under Qubes defaults.
- Leads: none.
