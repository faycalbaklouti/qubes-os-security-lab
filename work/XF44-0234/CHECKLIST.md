# Bug-Class Checklist for X44-0234 (`tools/libs/light/libxl_internal.h:2294-3540`)

Chunk scope: 1,247 lines (`2294-3540`), 4 compiled `static inline` functions (`libxl__device_disk_local_init` at `3042-3045`, `libxl__conversion_helper_inuse` at `3395-3397`, `libxl__stream_read_inuse` at `3460-3463`, `libxl__stream_write_inuse` at `3537-3540`), 10 preprocessor macros (`DEVICE_MODEL_XS_PATH`, `EGC_GC`, `LIBXL_INIT_EGC`, `EGC_INIT`, `CTX_UNLOCK_EGC_FREE`, `AO_CREATE`, `AO_INPROGRESS`, `AO_CREATE_FAIL`, `AO_GC`, `STATE_AO_GC`), and 16 struct/typedef declarations (`libxl__async_exec_state`, `libxl__force`, `libxl__ao_device`, `libxl__multidev`, `libxl__disk_local_state`, `libxl__datacopier_buf`, `libxl__datacopier_state`, `libxl__save_helper_state`, `libxl__checkpoint_device_instance_ops`, `libxl__checkpoint_devices_state`, `libxl__checkpoint_device`, `libxl__remus_state`, `libxl__conversion_helper_state`, `libxl__sr_record_buf`, `libxl__stream_read_state`, `libxl__stream_write_state`).

Note on `scope.tsv`: `scope.tsv` classifies `tools/libs/light/libxl_internal.h` as class `G` because libxl source files that include this header read guest-, stubdom-, or driver-domain-writable xenstore paths and QMP replies. Within lines `2294-3540`, the macros (`DEVICE_MODEL_XS_PATH`, `EGC_*`, `AO_*`, `STATE_AO_GC`) and several structs (`libxl__ao_device`, `libxl__multidev`, `libxl__async_exec_state`, `libxl__datacopier_state`) are used by guest-facing libxl code, whereas all 4 compiled inline functions sit exclusively on dom0-only bootloader or migration/save-restore/COLO/Remus paths (`libxl_bootloader.c`, `libxl_convert_callout.c`, `libxl_stream_read.c`, `libxl_stream_write.c`).

## a. Sizes, counts, and indices from a guest
- Checked all 4 inline functions (`libxl_internal.h:3042-3045`, `3395-3397`, `3460-3463`, `3537-3540`): none perform arithmetic, indexing, or size calculations; they only assign `dls->rc = 0` or return a boolean (`child.pid >= 0` / `stream->running`).
- Checked `DEVICE_MODEL_XS_PATH` (`libxl_internal.h:2295-2297`) and all 9 call sites (`libxl_dm.c:2213,2215,2413,2592,2958,2995,3512`; `libxl_dom_save.c:199,374`): formats `uint32_t` domids with `%u` and literal `fmt` strings (`""`, `"/state"`, `"/qmp-proxy-state"`) via `libxl__sprintf` (gc-allocated).
- Checked struct size/count fields in `libxl__multidev` (`2796`: `int used, allocd`), `libxl__datacopier_buf` (`3103-3104`: `int used; char buf[1000]`), `libxl__datacopier_state` (`3111-3112,3123`: `ssize_t maxsz, bytes_to_read, used`), and `libxl__checkpoint_devices_state` (`3287,3299,3301`): no executable bounds math lives in this header chunk.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all lines `2294-3540`: userspace dom0 toolstack header (`libxl`), no hypervisor speculation barriers apply and none of the 4 inline functions or 10 macros perform any array indexing on guest-controlled indices (`egc[0]` in `EGC_INIT` at `2357` and `AO_CREATE` at `2464` uses constant index `0`).
- Leads produced: none.

## c. Guest memory double-fetch / `copy_from_guest` / `copy_to_guest` / `guest_handle_okay`
- Checked all lines `2294-3540`: userspace dom0 toolstack header; no guest-memory copy primitives or xenstore reads occur directly inside the 4 inline functions or 10 macros.
- Checked macro argument re-evaluation in all 10 macros (`2295-2507`): `LIBXL_INIT_EGC(egc, ctx)` (`2338-2344`) evaluates `egc` 5 times, called only with local variable `egc[0]` (`2357`, `2464`) or `egc` (`libxl_event.c:2190,2247`); `AO_CREATE_FAIL(rc)` (`2479-2487`) evaluates `rc` twice (`assert(rc)` and `(rc)`), checked all 13 call sites across `tools/libs/light/` (`libxl_device.c:1914`, `libxl_qmp.c:983`, `libxl_test_fdevent.c:78`, `libxl_create.c:2223,2366`, `libxl_domain.c:478,541,576,587,858,873,2270`, `libxl_internal.h:3768`) — every caller passes a plain local `int rc` or `ERROR_FAIL` constant with no side effects.
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, and use-after-free
- Checked `CTX_UNLOCK_EGC_FREE` (`2360-2364`), `AO_CREATE` (`2459-2465`), `AO_INPROGRESS` (`2467-2477`), and `AO_CREATE_FAIL` (`2479-2487`) against `libxl_event.c:184-208,1580-1627,2043-2079,2150-2238`.
- In `CTX_UNLOCK_EGC_FREE` (`2360-2364`): calls `libxl__egc_ao_cleanup_1_baton(&egc->gc)` under `CTX_LOCK`, unlocks `CTX`, then runs `libxl__egc_cleanup_2_ul_cb_gc(egc)` unlocked, preserving the documented lock-outside-callbacks rule (`2320-2328`).
- In `AO_INPROGRESS` (`2467-2477`): caches `ao__ctx = libxl__gc_owner(&ao->gc)` before releasing `CTX_LOCK`, runs `libxl__egc_cleanup_2_ul_cb_gc(egc)` while `ao->in_initiator` keeps `ao` alive, re-acquires `CTX_LOCK`, runs `libxl__ao_inprogress(ao, ...)` (which runs `libxl__egc_ao_cleanup_1_baton(gc)` at `libxl_event.c:2233` before clearing `ao->in_initiator` and calling `ao__manip_leave`), then unlocks `ao__ctx` directly because `ao` and `gc` may already be destroyed.
- In `AO_CREATE_FAIL` (`2479-2487`): caches `ao__ctx`, calls `libxl__ao_create_fail(ao)` (which asserts `!ao->complete`, `!ao->progress_reports_outstanding`, `!ao->aborting` before destroying `ao`), calls `libxl__egc_ao_cleanup_1_baton(&egc->gc)`, unlocks `ao__ctx`, then runs `libxl__egc_cleanup_2_ul_cb_gc(egc)`.
- Checked `libxl__conversion_helper_inuse`, `libxl__stream_read_inuse`, and `libxl__stream_write_inuse` (`3395-3397`, `3460-3463`, `3537-3540`): only read single fields under libxl's `CTX_LOCK` event-loop discipline in `libxl_convert_callout.c`, `libxl_stream_read.c`, and `libxl_stream_write.c`.
- Leads produced: none.

## e. Reference counts and resource leaks on error paths
- Checked `AO_CREATE` (`2459-2465`): unlocks `ctx` and returns `ERROR_NOMEM` if `libxl__ao_create` returns `NULL`.
- Checked `AO_CREATE_FAIL` (`2479-2487`): destroys `ao` via `libxl__ao_create_fail`, passes baton, unlocks `ao__ctx`, and frees `egc` via `libxl__egc_cleanup_2_ul_cb_gc`.
- Checked `libxl__carefd` interface documentation/declarations (`2597-2613`) and the 4 inline functions (`3042-3045`, `3395-3397`, `3460-3463`, `3537-3540`): no file descriptors, pages, domains, or grants are acquired or released in the chunk's executable code.
- Leads produced: none.

## f. Error paths that leave state half-updated
- Checked `libxl__device_disk_local_init` (`3042-3045`): sets only `dls->rc = 0` (leaving `dls->diskpath`, `dls->disk`, `dls->aodev` untouched). Traced its sole caller `libxl__bootloader_run` (`libxl_bootloader.c:473`) <- `initiate_domain_create` (`libxl_create.c:1443`): `dcs` is zero-allocated via `GCNEW` (`libxl_create.c:2185`), `libxl__bootloader_init` (`libxl_bootloader.c:295,297`) explicitly sets `bl->dls.diskpath = NULL` and `bl->dls.ao = bl->ao`, and `libxl__device_disk_local_initiate_attach` (`libxl_disk.c:1754`) sets `disk->vdev = NULL` before attach. No uninitialized use occurs on this path.
- Checked `libxl__conversion_helper_inuse`, `libxl__stream_read_inuse`, and `libxl__stream_write_inuse`: read-only predicates; initialization happens in `libxl__conversion_helper_init` (`libxl_convert_callout.c:42` / `libxl_no_convert_callout.c:21`), `libxl__stream_read_init` (`libxl_stream_read.c:212`), and `libxl__stream_write_init` (`libxl_stream_write.c:214`) before any inuse check.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked all lines `2294-3540`: userspace dom0 toolstack header (`libxl`); contains no hypercall continuations, preemption loops, or unbounded loops.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, and `assert()`
- Checked all executable code in `2294-3540` for `assert()`/`BUG()`/`abort()`: the only assertion in the chunk is `assert(rc);` inside `AO_CREATE_FAIL(rc)` (`2481`).
- Audited all 13 call sites of `AO_CREATE_FAIL` (`libxl_device.c:1914`, `libxl_qmp.c:983`, `libxl_test_fdevent.c:78`, `libxl_create.c:2223,2366`, `libxl_domain.c:478,541,576,587,858,873,2270`, `libxl_internal.h:3768`): every call site guards entry with `if (rc)` / `if (rc < 0)` / `if (rc != 0)` / `if (r < 0)` or passes `ERROR_FAIL`, so `rc` is non-zero on every reaching path.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- Checked all 4 inline functions and 10 macros in `2294-3540`: none serialize or copy structures to a guest, stub domain, or driver domain.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked all lines `2294-3540`: userspace dom0 toolstack header on x86_64; no hypervisor compat translation or vCPU-state handling. Noted `libxl__conversion_helper_state.hvm` (`3377`) and `libxl__bootloader_run` HVM skip (`libxl_bootloader.c:409`), both dom0-only paths.
- Leads produced: none.

## k. XSM checks for stub domains and driver domains
- Checked all lines `2294-3540`: userspace dom0 toolstack (`libxl`) runs in dom0; no XSM hook invocations occur in this chunk.
- Checked `DEVICE_MODEL_XS_PATH` (`2295-2297`): formats `/local/domain/%u/device-model/%u...`; xenstore permissions for stubdom paths are set by callers in `libxl_dm.c:2207-2216` (outside this chunk).
- Leads produced: none.

## l. Chunk XSA history (`XSA-57, XSA-175, XSA-258, XSA-368, XSA-409, XSA-443`)
- Inspected the upstream fix commits listed in `xsa-history.tsv` for `libxl_internal.h`:
  - `XSA-57` (`28d386fc4341`): added `libxl__xs_writev_perms` and `ro_fents` parameter to `libxl__device_generic_add` (outside `2294-3540`).
  - `XSA-175` (`e4dccc73a36f`): added `be_ptr_path` to `struct libxl__evgen_disk_eject` (outside `2294-3540`).
  - `XSA-258` (`d8f65e68a7c1`): added `libxl__qemu_disk_format_string` declaration (outside `2294-3540`).
  - `XSA-368` (`b0d7739f10dc` / `dae3c3e8b2`): added `libxl__domain_suspend_dispose` declaration around line `3618` (outside `2294-3540`) to fix uninitialized `dsps.qmp` state triggering `assert()` in `do_domain_soft_reset`. Checked this same class of bug (partial initialization / missing dispose leading to `assert()` or stale state) in `libxl__device_disk_local_init` (`3042-3045`), `libxl__conversion_helper_inuse` (`3395-3397`), `libxl__stream_read_inuse` (`3460-3463`), `libxl__stream_write_inuse` (`3537-3540`), and `AO_CREATE` / `AO_CREATE_FAIL` / `AO_INPROGRESS` (`2459-2487`): all callers initialize the containing structs before use and guard `AO_CREATE_FAIL` with non-zero `rc`.
  - `XSA-409` (`7c3bbd940dd8`): added `libxl__domain_set_paging_mempool_size` declaration near EOF (outside `2294-3540`).
  - `XSA-443` (`9c114178ffd7`): added `LIBXL_BOOTLOADER_TIMEOUT` (line `103`) and `libxl__ev_time time` in `struct libxl__bootloader_state` (line `3746`, outside `2294-3540`). Checked `libxl__disk_local_state` (`3024-3036`) and `libxl__async_exec_state` (`2642-2657`) in this chunk: both carry timeout/ao fields (`aodev.timeout`, `aes.time`) used by their `.c` implementations.
- Also confirmed none of the 4 Qubes patches touching `libxl_internal.h` (`605` at line `1527`, `606` at `1733-1735`, `610` at `3581`, `1014` at `4812-4813`) modify lines inside `2294-3540`.
- Leads produced: none.
