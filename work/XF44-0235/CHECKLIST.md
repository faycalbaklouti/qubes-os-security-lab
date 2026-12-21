# Bug-Class Checklist: X44-0235 (`tools/libs/light/libxl_internal.h:3541-4857`, tree `r44`)

Scope checked: all 20 inline functions, all struct definitions, and all function-like macros in `tools/libs/light/libxl_internal.h:3541-4857` (1,317 lines), along with direct callers in `r44` `tools/libs/light/`.

## a. Sizes, counts, and indices from a guest
- Checked `libxl__device_type_get_ptr` (3938-3942), `libxl__device_type_get_elem` (3944-3949), and `libxl__device_type_get_num` (3951-3955): offsets (`ptr_offset`, `num_offset`) and element size (`dev_elem_size`) come from compile-time `offsetof`/`sizeof` in `DEFINE_DEVICE_TYPE_STRUCT` (3917-3936). Index `e` in `libxl__device_type_get_elem` is supplied only by dom0 loops bounded by dom0-owned `*num_dev` (`libxl_device.c:1927-1937`, `libxl_dm.c:3771-3772`, `libxl_domain.c:2651-2672`, `libxl_internal.c:586-588`).
- Checked `libxl__get_targetmem_fudge` (4703-4714): reads only dom0-owned `libxl_domain_build_info` fields (`type`, `max_memkb`, `target_memkb`, `video_memkb`); checks `info->video_memkb != LIBXL_MEMKB_DEFAULT` at 4710 before adding to `mem_target_fudge` (`LIBXL_MAXMEM_CONSTANT` = 1024 or 0). `/local/domain/<domid>/memory` is created `roperm` (`libxl_create.c:890`).
- Checked `libxl__qemu_qmp_path` (4807-4810): formats `XEN_RUN_DIR "/qmp-libxl-%d"` using dom0-assigned `domid` (`libxl_dm.c:879,974,2428`, `libxl_qmp.c:1375`); socket path length is checked against `sizeof(un->sun_path) - 1` by `libxl__prepare_sockaddr_un` (`libxl_utils.c:1253`).
- Checked `ARRAY_SIZE_OK` (4297), `GCNEW_ARRAY` (4318-4319), and `GCREALLOC_ARRAY` (4331-4334): `ARRAY_SIZE_OK` compares `(nmemb) < INT_MAX / (sizeof(*(ptr)) * 2)` with unsigned `size_t` RHS; audited all 9 `GCREALLOC_ARRAY` call sites across `tools/libs/light/` (`libxl_usb.c:934,1023,1496`, `libxl_vnuma.c:221,299`, `libxl_device.c:789`, `libxl_x86.c:615`, `flexarray.c:54`) and `ARRAY_SIZE_OK` at `libxl_event.c:1266`. No call site passes a side-effecting `nmemb` expression; QMP JSON parsing via `flexarray.c:54` is bounded by `QMP_MAX_SIZE_RX_BUF` in `libxl_qmp.c:1612`; PVUSB (`libxl_usb.c`) is not used under Qubes OS defaults.
- Checked `LIBXL_DEFINE_UPDATE_DEVID` (3772-3783): obtains `devid` via `libxl__device_nextid` reading dom0-owned `/libxl/<domid>/device/<kind>` (`libxl_device.c:1530-1535`) and checks `type->devid < 0`.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 20 functions and macros in 3541-4857. This file is userspace dom0 `libxl` header code (not hypervisor kernel code); `array_index_nospec()`/`evaluate_nospec()` are not used in `tools/libs/light/`, and no indexing operation in lines 3541-4857 takes a guest-controlled index.
- Leads: none.

## c. Guest memory double-fetch, check-then-use, and `copy_*_guest` handles
- Checked lines 3541-4857 for guest memory copies or repeated reads of guest-writable xenstore paths. No `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay` calls exist in userspace `libxl_internal.h`.
- Checked xenstore-reading macro `LIBXL_DEFINE_DEVID_TO_DEVICE` (3800-3835): reads only under `libxl__xs_libxl_path(gc, domid)` (`/libxl/<domid>/device/<kind>/<devid>`), which is dom0-owned.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `libxl__ctx_lock` (4383-4386), `libxl__ctx_unlock` (4388-4391), and `CTX_LOCK`/`CTX_UNLOCK` (4393-4394): direct wrappers around `pthread_mutex_lock`/`pthread_mutex_unlock` on `&ctx->lock`, initialized with `PTHREAD_MUTEX_RECURSIVE` in `libxl__init_recursive_mutex` (`libxl_internal.c:365-370`).
- Checked `LIBXL_TAILQ_INSERT_SORTED` (4567-4584): both call sites (`libxl_event.c:489` and `libxl_domain.c:1028`) execute under `CTX_LOCK`.
- Checked struct/lock declarations for `libxl__flock` (4664-4674) and `libxl__domain_suspend_state` (3558-3582, including `dm_dsps`/`parent_dsps` from Qubes patch 610).
- Leads: none.

## e. Reference counts and resource leaks on error paths
- Checked lines 3541-4857: no Xen page, domain, or grant reference-count operations appear in this userspace header.
- Checked bitmap/GC lifecycle helpers in this chunk: `libxl__numa_candidate_init`/`alloc`/`dispose` (4485-4500) pair `libxl_bitmap_init`, `libxl_node_bitmap_alloc`, and `libxl_bitmap_dispose` across both callers (`libxl_dom.c:145,231`, `libxl_numa.c:323,372,430,523`).
- Checked `LIBXL_DEFINE_DEVICE_ADD` (3713-3729), `LIBXL_DEFINE_DEVICE_REMOVE_EXT` (3745-3770), and `LIBXL_DEFINE_DEVID_TO_DEVICE` (3800-3835): GC allocations are freed via `AO_CREATE_FAIL(rc)` or `GC_FREE` on all exit paths.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `LIBXL_DEFINE_DEVICE_REMOVE_EXT` (3756-3769): aborts via `AO_CREATE_FAIL(rc)` before invoking `libxl__initiate_device_*_remove` if `libxl__device_from_*` fails.
- Checked `LIBXL_DEFINE_UPDATE_DEVID` (3777-3782): returns `ERROR_FAIL` when `type->devid < 0`.
- Checked `LIBXL_DEFINE_DEVID_TO_DEVICE` (3811-3834): initializes `type` via `libxl_device_*_init` before reading xenstore so caller disposal works after a `from_xenstore` error; checked all three instantiations (`libxl_nic.c:548`, `libxl_usb.c:2140`, `libxl_vdispl.c:204`).
- Checked `libxl__numa_candidate_alloc` (4492-4496): propagates `libxl_node_bitmap_alloc` error code to callers (`libxl_numa.c:373,431`).
- Leads: none.

## g. Hypercall continuations, preemption, and unbounded loops
- No hypercall continuations or preemption logic exist in userspace `libxl_internal.h:3541-4857`.
- Checked loops in chunk macros/helpers: `LIBXL_DEFINE_DEVICES_ADD` (3738) iterates over dom0 `d_config->num_*s`; `LIBXL_TAILQ_INSERT_SORTED` (4570-4576) traverses dom0 `CTX->etimes` (`libxl_event.c:489`) and `ctx->death_list` (`libxl_domain.c:1028`); `libxl__string_list_is_empty` (4651-4654) and `libxl__key_value_list_is_empty` (4656-4659) walk dom0 config lists in `libxl.c:242-264`.
- Leads: none.

## h. `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`assert()` aborts
- Verified `tools/libs/light/` is built without `-DNDEBUG` (`-DNDEBUG` appears only in `tools/firmware/Rules.mk:11`).
- Checked every `assert()` in lines 3541-4857:
  - `GCREALLOC_ARRAY` (4332-4333): `assert(nmemb > 0)` and `assert(ARRAY_SIZE_OK((var), (nmemb)))`; audited all 9 call sites (`libxl_usb.c`, `libxl_vnuma.c`, `libxl_device.c`, `libxl_x86.c`, `flexarray.c`), confirming no untrusted guest, stub domain, or Qubes driver domain can supply `nmemb <= 0` or `nmemb >= INT_MAX / (2 * sizeof(*var))` (`libxl_qmp.c:1612` caps `rx_buf_size` at `QMP_MAX_SIZE_RX_BUF`).
  - `libxl__ctx_lock` (4385) and `libxl__ctx_unlock` (4390): `assert(!r)` on recursive `ctx->lock` mutex.
  - Indirectly called `libxl_bitmap_copy` (`libxl_utils.c:634`) from `libxl__numa_candidate_get_nodemap`/`put_nodemap` (4508, 4516): all bitmaps allocated with host node count (`n_nodes = 0`).
  - Indirectly called `libxl_defbool_val` from `libxl__acpi_defbool_val` (4761-4762): both `b_info->acpi` and `b_info->u.hvm.acpi` are defaulted by `libxl__domain_build_info_setdefault`.
- Checked `COMPARE_DISK` (4726) `strcmp((a)->vdev, (b)->vdev)`: `libxl__disk_from_xenstore` (`libxl_disk.c:681-686`) reads `dev` from dom0-owned `/libxl/...` and errors out if NULL.
- Leads: none.

## i. Uninitialized data or struct padding copied to a guest
- No structs are copied directly to guest memory in lines 3541-4857.
- Checked `libxl__numa_candidate_init` (4485-4490): initializes every field of `libxl__numa_candidate` (4434-4439); struct stays dom0-internal.
- Checked values written to guest-readable xenstore derived from chunk helpers: `libxl__get_targetmem_fudge` (4703-4714) feeds decimal `memory/target` (`libxl_dom.c:465`); `libxl__acpi_defbool_val` (4759-4763) feeds `"1"`/`"0"` `platform/acpi` (`libxl_create.c:554`).
- Leads: none.

## j. 32-bit compat translation and PV/HVM/PVH path differences
- No 32-bit hypercall compat code in userspace `libxl_internal.h`.
- Checked PV/HVM/PVH handling in lines 3541-4857:
  - `libxl__get_targetmem_fudge` (4706-4708): checks `info->type == LIBXL_DOMAIN_TYPE_HVM`.
  - `libxl__acpi_defbool_val` (4759-4763): accesses union branch `b_info->u.hvm.acpi`; verified both callers guard `b_info->type == LIBXL_DOMAIN_TYPE_HVM` (`libxl_create.c:538`, `libxl_dm.c:1096`).
  - Checked Qubes patch 610 field addition at line 3581 (`dm_dsps`, `parent_dsps` in `struct libxl__domain_suspend_state`) and Qubes patch 1014 declaration at line 4812 (`libxl__is_insecure_pv_passthrough_enabled`); implementations live in `libxl_dom_suspend.c` and `libxl_pci.c`.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Userspace dom0 `libxl_internal.h:3541-4857` contains no hypervisor `xsm_*` checks; `libxl` runs in dom0 and is not directly callable by stub domains or driver domains.
- Leads: none.

## l. Chunk XSA history (`XSA-57`, `XSA-175`, `XSA-258`, `XSA-368`, `XSA-409`, `XSA-443`)
- Checked commits touching `libxl_internal.h` in `/srv/qubes-lab/repos/xen`:
  - `XSA-57` (`28d386fc4341`): PV console xenstore read-only frontend keys (earlier lines in header). Verified `device_set_xenstore_config_fn_t` (3890-3892) preserves the separate `ro_front` flexarray parameter.
  - `XSA-175` (`e4dccc73a36f` + 14): Avoid reading guest-writable frontend xenstore nodes; read `/libxl/<domid>/` instead. Checked lines 3541-4857 for the same pattern: `LIBXL_DEFINE_DEVID_TO_DEVICE` (3814) and `LIBXL_DEFINE_UPDATE_DEVID` -> `libxl__device_nextid` (`libxl_device.c:1530`) both read `/libxl/<domid>/`, and `libxl__disk_from_xenstore` (`libxl_disk.c:681`) reads `dev` from `/libxl/` before `COMPARE_DISK` (4726).
  - `XSA-258` (`d8f65e68a7c1`): CD-ROM format prototype (earlier lines in header; not in 3541-4857).
  - `XSA-368` (`6ae35286ac`): Removed stray `libxl__hotplug_settings` prototype (earlier lines in header; no hotplug parsing in 3541-4857).
  - `XSA-409` (`7c3bbd940dd8`): Added `libxl__domain_set_paging_mempool_size` prototype at lines 4833-4834 (declaration only in this chunk; implementation in `libxl_dom.c`).
  - `XSA-443` (`9c114178ffd7` + 7): Added `libxl__ev_time time;` to `struct libxl__bootloader_state` at line 3698 to enforce restricted bootloader timeout; verified field is present in `r44` (implementation in `libxl_bootloader.c`).
- Leads: none.
