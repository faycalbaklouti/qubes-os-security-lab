# Bug-Class Checklist — X43-0078

Chunk: `X43-0078` | tree `r43` | `tools/libs/light/libxl_internal.h:3592-4898` (1307 lines, 20 inline functions plus surrounding structs, declarations, and macros).

## a. Sizes, counts, and indices from a guest
- Checked `libxl__device_type_get_ptr` (`libxl_internal.h:3989-3993`), `libxl__device_type_get_elem` (`3995-4000`), and `libxl__device_type_get_num` (`4002-4006`), together with `DEFINE_DEVICE_TYPE_STRUCT` (`3968-3987`) and all callers (`libxl_device.c:1943-1957`, `libxl_dm.c:3812-3817`, `libxl_domain.c:2645-2681`, `libxl_create.c:2051`, `libxl_internal.c:584-590`). `dt->ptr_offset`, `dt->num_offset`, and `dt->dev_elem_size` are compile-time `offsetof`/`sizeof` constants on `libxl_domain_config`; element index `e` is bounded against dom0-owned `*num_dev` by every caller and receives no guest input.
- Checked `libxl__get_targetmem_fudge` (`libxl_internal.h:4747-4755`) and both callers (`libxl_dom.c:466`, `libxl_domain.c:2594`). Adds `info->video_memkb` (`uint64_t`) and `0` or `LIBXL_MAXMEM_CONSTANT` (`1024`, `libxl_internal.h:108`), all read from dom0 `libxl_domain_build_info` / `libxl-json` before any xenstore target update.
- Checked `ARRAY_SIZE_OK` (`4341`), `GCNEW` (`4351-4352`), `GCNEW_ARRAY` (`4362-4363`), and `GCREALLOC_ARRAY` (`4375-4378`) along with every call site in `r43/tools/libs/light/` (`flexarray.c:54`, `libxl_device.c:789`, `libxl_event.c:1266`, `libxl_usb.c:934,1023,1496`, `libxl_vnuma.c:221,299`, `libxl_x86.c:610`). `ARRAY_SIZE_OK` promotes `nmemb` to `size_t` against `INT_MAX / (sizeof(*(ptr)) * 2)`, so negative signed values fail the bound; `GCREALLOC_ARRAY` checks `nmemb > 0` and `ARRAY_SIZE_OK` before multiplication; all 8 callers pass side-effect-free expressions with no operator-precedence clash; `GCNEW_ARRAY` delegates to `libxl__calloc` (`libxl_internal.c:111-118`) which uses libc `calloc`.
- Checked `LIBXL_DEFINE_UPDATE_DEVID` (`3823-3834`) and `libxl__device_nextid` (`libxl_device.c:1542-1561`): reads `/libxl/<domid>/device/<kind>` (dom0-only writable) and rejects `type->devid < 0`.
- Checked `libxl__qemu_qmp_path` (`4848-4851`): uses `GCSPRINTF` (`vsnprintf` exact allocation) with compile-time `XEN_RUN_DIR` (`libxl_paths.c:35`) and dom0-assigned `domid`; socket callers (`libxl_qmp.c:1326`, `libxl_dm.c:1138`) check `sizeof(un->sun_path) - 1 <= strlen(path)` in `libxl__prepare_sockaddr_un` (`libxl_utils.c:1253`).
- Leads: none

## b. Guest-controlled array indices without nospec barriers
- Checked all functions and macros in `libxl_internal.h:3592-4898`. This chunk belongs to the dom0 userspace library `libxl`, not the Xen hypervisor, and none of the 20 inline functions or macros indexes an array using a guest-, stubdom-, or driver-domain-controlled index (`libxl__device_type_get_elem` at `3995-4000` uses dom0 `d_config` device counts).
- Leads: none

## c. Guest memory double-fetch, post-check reuse, and guest copy handles
- Checked all functions and macros in `libxl_internal.h:3592-4898`. No hypervisor `copy_from_guest` / `copy_to_guest` / `guest_handle_okay` calls exist in this userspace header.
- Checked xenstore reads performed by macros in this chunk: `LIBXL_DEFINE_DEVID_TO_DEVICE` (`3851-3886`) and `LIBXL_DEFINE_UPDATE_DEVID` (`3823-3834`, via `libxl__device_nextid`). Both construct paths strictly under `libxl__xs_libxl_path(gc, domid)` (`/libxl/<domid>/...`), which is dom0-only writable rather than guest-writable `/local/domain/<id>/` or backend trees.
- Checked `COMPARE_DISK` (`4767`, `!strcmp((a)->vdev, (b)->vdev)`) and its caller `libxl_device_disk_compare` (`libxl_disk.c:1573`) / `retrieve_domain_configuration_end` (`libxl_domain.c:2658`): `libxl__disk_from_xenstore` (`libxl_disk.c:545-722`) reads from dom0-only `/libxl/<domid>/device/vbd/<devid>` and fails out at `libxl_disk.c:683-686` if `disk->vdev` is NULL.
- Leads: none

## d. Locking, RCU, teardown races, and use-after-free
- Checked `libxl__ctx_lock` (`4427-4430`), `libxl__ctx_unlock` (`4432-4435`), and `CTX_LOCK` / `CTX_UNLOCK` (`4437-4438`). `ctx->lock` is initialized with `PTHREAD_MUTEX_RECURSIVE` in `libxl_ctx_alloc` (`libxl.c:78`, `libxl_internal.c:354-379`), paired across `AO_CREATE` / `AO_INPROGRESS` / `AO_CREATE_FAIL` (`libxl_internal.h:2511-2535`) and `libxl_event.c` callbacks, and destroyed in `libxl_ctx_free` (`libxl.c:195-196`) after `CTX_UNLOCK`.
- Checked `LIBXL_TAILQ_INSERT_SORTED` (`4611-4628`) and both callers (`libxl_event.c:489` inserting into `CTX->etimes`, `libxl_domain.c:1026` inserting into `ctx->death_list`): both hold `CTX_LOCK` during traversal and insertion and operate on dom0-managed structs.
- Checked `struct libxl__domain_suspend_state` (`3609-3633`, including Qubes patch 612 pointers `dm_dsps` and `parent_dsps` at `3632`), `struct libxl__domain_destroy_state` (`4093-4106`), `struct libxl__domain_create_state` (`4206-4235`), and `libxl__flock` (`4708-4718`): declarations only; verified `libxl_dom_suspend.c:38,92-133` initializes and disposes `dm_dsps` and `parent_dsps`.
- Leads: none

## e. Reference counts and resource cleanup on error paths
- Checked all functions and macros in `libxl_internal.h:3592-4898`. No hypervisor page, domain, or grant reference counts exist in this userspace header.
- Checked libxl lifecycle helpers: `libxl__numa_candidate_init` (`4529-4534`), `libxl__numa_candidate_alloc` (`4536-4540`), and `libxl__numa_candidate_dispose` (`4541-4544`) pair bitmap initialization, allocation (with checked return codes in `libxl_numa.c:372-374,430-432`), and disposal (`libxl_dom.c:231`, `libxl_numa.c:523`).
- Checked `LIBXL_DEFINE_DEVICE_ADD` (`3764-3780`) and `LIBXL_DEFINE_DEVICE_REMOVE_EXT` (`3796-3821`): pair `AO_CREATE` with `AO_INPROGRESS` on normal exit and `AO_CREATE_FAIL(rc)` on early error (`3819`), releasing the ao and `ctx->lock`.
- Checked `LIBXL_DEFINE_DEVICE_LIST` (`3905-3922`) and `LIBXL_DEFINE_DEVID_TO_DEVICE` (`3851-3886`): both pair `GC_INIT(ctx)` with `GC_FREE` on every exit path.
- Leads: none

## f. Error paths leaving state half-updated
- Checked `LIBXL_DEFINE_DEVICE_REMOVE_EXT` (`3796-3821`): if `libxl__device_from_<type>` returns non-zero (`3808`), returns `AO_CREATE_FAIL(rc)` before creating `aodev` or mutating state.
- Checked `LIBXL_DEFINE_UPDATE_DEVID` (`3823-3834`): returns `ERROR_FAIL` if `type->devid < 0` after `libxl__device_nextid`.
- Checked `LIBXL_DEFINE_DEVID_TO_DEVICE` (`3851-3886`): initializes caller-owned `type` via `libxl_device_<name>_init(type)` before reading `/libxl/<domid>/device/<kind>/<devid>` and calling `from_xenstore` (`nic`, `usbctrl`, `vdispl`); callers own and dispose `type`, and all paths read only dom0-only `/libxl` xenstore nodes.
- Checked `libxl__numa_candidate_alloc` (`4536-4540`), `libxl__numa_candidate_get_nodemap` (`4548-4553`), and `libxl__numa_candidate_put_nodemap` (`4556-4561`): both `libxl_numa.c` and `libxl_dom.c` handle errors via `goto out` and dispose initialized candidates.
- Leads: none

## g. Hypercall continuations and preemption
- Checked all functions and macros in `libxl_internal.h:3592-4898`. No hypercalls or hypercall continuations exist in this userspace header.
- Checked the two loops defined in macros in this chunk: `LIBXL_DEFINE_DEVICES_ADD` (`3789-3793`, bounded by dom0 `d_config->num_<type>s`) and `LIBXL_TAILQ_INSERT_SORTED` (`4614-4620`, bounded by dom0 timers/death-watch entries). Neither iterates over a guest-controlled count.
- Leads: none

## h. ASSERT/assert, BUG/BUG_ON, domain_crash, and panic paths
- Checked all `assert(...)` statements inside `libxl_internal.h:3592-4898`:
  - `GCREALLOC_ARRAY` (`4376-4377`): `assert(nmemb > 0)` and `assert(ARRAY_SIZE_OK((var), (nmemb)))`. Checked all 8 call sites (`flexarray.c:54`, `libxl_device.c:789`, `libxl_usb.c:934,1023,1496`, `libxl_vnuma.c:221,299`, `libxl_x86.c:610`). For QMP JSON parsing via `libxl_json.c:456,487` -> `flexarray_append` -> `flexarray_grow`, `libxl__ev_qmp` caps received QMP messages at `QMP_MAX_SIZE_RX_BUF = MB(1)` (`libxl_qmp.c:89,1559`), which keeps element counts well below `INT_MAX / (sizeof(void *) * 2)` (`134,217,727`). `libxl_usb.c` is excluded/unused under Qubes defaults (`tools-selection.tsv`), and the remaining callers use dom0 configuration counts.
  - `libxl__ctx_lock` (`4429`) and `libxl__ctx_unlock` (`4434`): `assert(!r)` on `PTHREAD_MUTEX_RECURSIVE` mutex `ctx->lock`, not reachable with failing status from guest input.
- Checked indirect assertions reachable from inline functions in this chunk:
  - `libxl__numa_candidate_get_nodemap` (`4552`) and `libxl__numa_candidate_put_nodemap` (`4560`) call `libxl_bitmap_copy` (`libxl_utils.c:634`, `assert(dptr->size == sptr->size)`); all bitmaps involved are allocated with `libxl_node_bitmap_alloc(..., 0)` for the host node count.
  - `libxl__acpi_defbool_val` (`4802-4803`) calls `libxl_defbool_val` (which asserts non-default); all 3 callers (`libxl_create.c:605`, `libxl_dm.c:862,1542`) run on HVM domains after `libxl__domain_build_info_setdefault`.
- Leads: none

## i. Uninitialized data copied to a guest
- Checked all 20 inline functions and all macros in `libxl_internal.h:3592-4898`. None copies data or structs to guest memory or guest-readable xenstore. `libxl__numa_candidate_init` (`4529-4534`) initializes all fields of `libxl__numa_candidate` (`free_memkb`, `nr_cpus`, `nr_nodes`, `nr_vcpus`, `nodemap`) for dom0-only use.
- Leads: none

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked all domain-type branches and declarations in `libxl_internal.h:3592-4898` (no 32-bit hypercall compat translation exists in this userspace header):
  - `libxl__get_targetmem_fudge` (`4750`): applies `LIBXL_MAXMEM_CONSTANT` only for `LIBXL_DOMAIN_TYPE_HVM` when `max_memkb > target_memkb`.
  - `libxl__acpi_defbool_val` (`4800-4804`): reads union member `b_info->u.hvm.acpi`; verified all 3 callers (`libxl_create.c:605`, `libxl_dm.c:862,1542`) execute only on `LIBXL_DOMAIN_TYPE_HVM`.
  - Qubes patch 612 (`3632`): adds `dm_dsps`/`parent_dsps` pointers to `struct libxl__domain_suspend_state` for suspending PV/PVH stubdomains alongside HVM guests.
  - Qubes patch 1014 (`4853`): declares `libxl__is_insecure_pv_passthrough_enabled` (implemented in `libxl_pci.c:1599`, checked in `libxl_create.c:1246` and `libxl_pci.c:1545`).
- Leads: none

## k. XSM checks for stub domains and driver domains
- Checked all functions and macros in `libxl_internal.h:3592-4898`. This chunk is part of the trusted dom0 toolstack (`libxl`), not hypervisor hypercall handlers; XSM is disabled under Qubes defaults (`dummy.h`), and no XSM-gated hypervisor operation is implemented here.
- Leads: none

## l. Chunk XSA history
Checked all 6 XSAs recorded for `tools/libs/light/libxl_internal.h` in `xsa-history.tsv` against lines `3592-4898`:
- `XSA-57` (`28d386fc4341`): PV console xenstore permissions. Modified earlier declarations (`libxl__xs_writev_perms`, `libxl__device_generic_add`) outside lines `3592-4898`. Checked all xenstore paths in chunk macros (`LIBXL_DEFINE_DEVID_TO_DEVICE` at `3864-3868`, `LIBXL_DEFINE_UPDATE_DEVID` at `3829-3830`): all read dom0-only `/libxl/<domid>/...` nodes.
- `XSA-175` (`e4dccc73a36f`): disk eject trusted frontend path. Modified `struct libxl__evgen_disk_eject` outside lines `3592-4898`. Checked `LIBXL_DEFINE_DEVID_TO_DEVICE`, `LIBXL_DEFINE_DEVICE_LIST`, and `COMPARE_DISK` (`4767`): all operate on `/libxl/<domid>/...` paths rather than guest-writable frontend nodes.
- `XSA-258` (`d8f65e68a7c1`): CD-ROM format in QMP. Added `libxl__qemu_disk_format_string` declaration outside lines `3592-4898`.
- `XSA-368` (`dae3c3e8b2` / `b0d7739f10dc` in `xsa-history.tsv`): domain soft-reset `libxl__domain_suspend_state` init/dispose. Added `libxl__domain_suspend_dispose` declaration at lines `3637-3638` inside this chunk. Re-checked `struct libxl__domain_suspend_state` (`3609-3633`), including Qubes patch 612 fields `dm_dsps`/`parent_dsps` (`3632`), and verified `libxl_dom_suspend.c:38,92-133` initializes and disposes both primary and stubdom states.
- `XSA-409` (`7c3bbd940dd8`): paging mempool size hypercall. Added `libxl__domain_set_paging_mempool_size` prototype at lines `4874-4875` inside this chunk (declaration only; implementation lies outside this chunk).
- `XSA-443` (`1f762642d2`, `9c114178ffd7`): restricted bootloader mode and timeout. Added `libxl__ev_time time;` to `struct libxl__bootloader_state` (`3749`) and `userlookup_helper_getpwnam`/`userlookup_helper_getpwuid` prototypes (`4882-4888`) inside this chunk (declarations/struct field only, and Qubes does not use dom0 pygrub/bootloader under defaults).
- Leads: none
