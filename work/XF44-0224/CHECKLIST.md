# Bug-Class Checklist — X44-0224 (`tools/libs/light/libxl_dom.c:1-1465`, tree `r44`)

## Reachability & `scope.tsv` Check

`scope.tsv` classifies `tools/libs/light/libxl_dom.c` as class `G` with the note: *"libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (`sys-net`, `sys-usb`) can write, or QMP replies."*

Checking every XenStore and IPC call across `tools/libs/light/libxl_dom.c:1-1465` (and lines 1466-1535 for file-level reachability context):

- XenStore reads in the chunk (4 sites total):
  - `libxl__domain_type` (`libxl_dom.c:47`): reads `/libxl/<domid>/type` (`libxl__xs_libxl_path`, `libxl_xshelp.c:195`). Created with `noperm` (`id=0, XS_PERM_NONE`) in `libxl_create.c:856,877`; dom0-only. Driver domains only receive `rwperm` on `/local/domain/<domid>/libxl` (`libxl_create.c:963`), not `/libxl/<domid>`.
  - `libxl__build_pre` (`libxl_dom.c:363,367`): reads `/tool/xenstored/domid` and `/tool/xenconsoled/domid`. `/tool/xenstored` is owned by dom0 (`tools/xenstored/core.c:2346`, `tools/ocaml/xenstored/xenstored.ml:459`); neither guests, stub domains, nor driver domains can write under `/tool`.
  - `libxl__build_post` (`libxl_dom.c:486`): reads `/local/domain/<domid>/vm`. `/local/domain/<domid>` is created with `roperm` (`id=0, XS_PERM_NONE; id=domid, XS_PERM_READ`) in `libxl_create.c:859-862,871`, and `<dom_path>/vm` inherits `roperm` (`libxl_create.c:881`). Stub domains receive `xs_set_target(dm_domid, guest_domid)` (`libxl_dm.c:2205`) and `roperm` on `/vm/<uuid>/image/dm-argv` (`libxl_dm.c:1941`), which grants read-only access to `/local/domain/<guest_domid>/vm` and runs after `libxl__build_post`.
- XenStore writes in the chunk (`libxl__build_post:490-492`, `hvm_build_set_xs_values:782,789,821,832,839,848`): all write dom0-supplied configuration into `roperm` paths (`/local/domain/<domid>/{memory,domid,store,cpu,platform,hvmloader,bios-strings}` and `/vm/<uuid>`).
- XenStore watches and QMP/JSON calls in the chunk: none.
- Foreign memory mapping (`hvm_build_set_params:750-764`): maps `HVM_INFO_PFN` only during initial creation of a brand-new paused HVM domain (`libxl_create.c:1505`, `restore_fd < 0 && !dcs->soft_reset`) before guest or stubdom execution.

Accordingly, `scope.tsv`'s reachability note is overbroad for `tools/libs/light/libxl_dom.c`: under Qubes OS defaults (dom0-supplied kernels/firmware, no pygrub), none of the 24 functions in X44-0224 consume data writable by an HVM/PVH guest, a PV64 stub domain, or a driver domain (`sys-net`/`sys-usb`).

---

## Per-Class Review

### (a) Sizes, counts and indices from a guest
- Checked all integer arithmetic, sizes, counts, allocations, and copies across lines 1-1465:
  - `numa_cmpf` (`128,130`): subtracts `c1->nr_vcpus - c2->nr_vcpus` and `c2->free_memkb - c1->free_memkb`. Both fields come from hypervisor NUMA topology; line 130 truncates `uint64_t` difference to `int` on >2 TiB NUMA free-memory deltas (dom0-only placement heuristic, no guest input).
  - `libxl__build_pre` (`247,324-348,358`): `info->max_vcpus`, `num_vcpu_hard_affinity`, `num_vcpu_soft_affinity`, `target_memkb + size` all come from dom0 `d_config` and `libxl__arch_extra_memory`.
  - `libxl__build_post` (`461-479`): `ents` allocation `12 + (info->max_vcpus * 2) + 2` and `info->target_memkb - libxl__get_targetmem_fudge(gc, info)` use dom0 `info`.
  - `set_vnuma_info` (`533-557`): `info->max_vcpus`, `info->num_vnuma_nodes`, `nr_vdistance = num_vnuma_nodes * num_vnuma_nodes`, `v->num_distances` all come from dom0 `info` (vNUMA is also unused under Qubes defaults).
  - `libxl__build_dom` (`597-599`), `libxl__build_pv` (`654-680,705-720`), `libxl__build_hvm` (`1121-1169,1179,1199-1214`): memory/MMIO sizes and vNUMA array sizes come from dom0 `info` and `state`.
  - `hvm_build_set_params` (`758-763`): `info->avail_vcpus.size` is dom0-configured (`HVM_MAX_VCPUS/8` bound); `va_hvm->length` is written by dom0 in `xg_dom_x86.c:609` while the domain is paused.
  - `hvm_build_set_xs_values` (`795-805`): `info->u.hvm.num_smbios` is dom0-configured; `num_oem > 99` is checked at `798`.
  - `libxl__load_hvm_firmware_module` (`871,886`), `libxl__domain_firmware` (`1046,1058,1065,1077`), `libxl__userdata_store` (`1323,1336,1353`), `libxl__userdata_retrieve` (`1421,1426`): file sizes and buffer lengths come from dom0 files or dom0 toolstack callers.
- Leads produced: none.

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing operations in lines 1-1465 (`174,178,336,341,408,462-478,542,546,550,554,710-713,720,762,797-822,1204-1207,1214,1313-1314`).
- This file is dom0 userspace (`libxl`), not hypervisor kernel code, and none of the indices are guest-, stubdom-, or driver-domain-controlled.
- Leads produced: none.

### (c) Guest memory read twice (double fetch) / unchecked guest handles
- Checked every foreign memory access and XenStore read:
  - `hvm_build_set_params` (`750-764`): the only `xc_map_foreign_range` in the chunk. Maps `HVM_INFO_PFN` and reads `va_hvm->length` (`761`) while computing the table checksum. Traced caller `libxl__build_hvm:1221` <- `libxl__domain_build:539` <- `domcreate_bootloader_done` (`libxl_create.c:1505`, guarded by `restore_fd < 0 && !dcs->soft_reset`). Runs only on a brand-new paused domain initialized by dom0 (`xg_dom_x86.c:600-609`) before guest or stubdom execution begins.
  - All XenStore reads (`47,363,367,486`) target dom0-only-writable nodes, ruling out guest/stubdom concurrent modification.
- Leads produced: none.

### (d) Locking, RCU, races with vCPU or domain teardown, use after free
- Checked all lock acquisition/release sites and domain-lifecycle interactions:
  - `libxl_userdata_store` (`1388-1402`) and `libxl_userdata_retrieve` (`1449-1463`): acquire `CTX_LOCK`, then `libxl__lock_domain_userdata(gc, domid)`, unlock file before `CTX_UNLOCK`, symmetric on both success and failure.
  - `libxl__userdata_store` (`1321-1378`) and `libxl__userdata_retrieve` (`1406-1439`): verified all internal callers (`libxl_internal.c:522,556` and the public wrappers) hold the domain userdata lock.
  - `libxl__userdata_destroyall` (`1290-1319`): called during domain teardown (`libxl_domain.c:1610`), preserves `domain-userdata-lock` (`1313`) for the unlock path.
  - `libxl__userdata_path` (`1253-1277`): qualifies filenames with both `domid` and hypervisor `info.uuid` (`1270-1272`), preventing cross-domain collision across domid reuse.
  - `libxl__domain_type` (`29-66`): if a domain is torn down concurrently between `xc_domain_getinfo_single` (`35`) and `libxl__xs_read_mandatory` (`47`), logs a warning and returns `LIBXL_DOMAIN_TYPE_HVM` without memory corruption; guests cannot remove `/libxl/<domid>/type`.
- Leads produced: none.

### (e) Reference counts and resource leaks on error paths
- Checked userspace allocations, file descriptors, mappings, globs, and libxl objects across all 24 functions:
  - `libxl__domain_scheduler` (`92-100`): disposes `poolinfo` on all paths.
  - `numa_place_domain` (`145-234`): disposes `candidate`, `cpupool_nodemap`, `cpumap`, `cpupool_info` on `out:`.
  - `libxl__build_pre` (`276-305,363-370`): disposes `cpumap_soft` on error (`287`) and success (`304`); frees `xs_domid` and `con_domid` (`365,369`). `info->nodemap` allocated at `276` remains attached to caller's `d_config` for caller disposal.
  - `set_vnuma_affinity` (`395-426`): disposes `cpumap` on `out:`.
  - `libxl__build_post` (`486,521`): frees `vm_path` on `out:`.
  - `libxl__build_pv` (`643,738`) and `libxl__build_hvm` (`1105,1237,1242`): release `dom` via `xc_dom_release(dom)` on all paths after allocation.
  - `hvm_build_set_params` (`750-764`): calls `munmap(va_map, XC_PAGE_SIZE)` whenever `xc_map_foreign_range` succeeds.
  - `libxl__load_hvm_firmware_module` (`882`) and `libxl__domain_firmware` (`1054,1073`): register `libxl_read_file_contents` buffers with `libxl__ptr_add(gc, data)`.
  - `libxl__userdata_path` (`1262-1275`): disposes `info` on `out:`.
  - `libxl__userdata_destroyall` (`1303-1316`): calls `globfree(&gl)` after `glob()` (skips on `GLOB_NOMATCH`, where no paths are allocated).
  - `libxl__userdata_store` (`1349-1372`): closes `fd` on all error paths; leaves temporary `newfilename` on disk if write/rename fails (dom0 filesystem failure only).
- Leads produced: none.

### (f) Error paths that leave state half-updated
- Checked every error branch across lines 1-1465. Observed dom0-only non-security error-handling defects (none guest-triggerable):
  - `numa_place_domain` (`178-189,202`): computes `cpumap` from `vcpu_hard_affinity[0] & cpupool_info.cpumap`, checks non-empty, but never assigns `map = &cpumap` before `libxl__get_numa_candidate` (`202`).
  - `libxl__build_pre` (`371-372`): does not check `< 0` error return from `xc_evtchn_alloc_unbound` for `store_port` / `console_port`.
  - `libxl__build_post` (`494-496,510`): ignores `xs_transaction_end` failure when `errno != EAGAIN` and ignores `xs_introduce_domain` return value.
  - `libxl__build_pv` (`706-710,717-720`): does not check `xc_dom_malloc` for NULL before writing vNUMA arrays (vNUMA unused in Qubes).
  - `libxl__userdata_store` (`1337`): returns positive `errno` from `userdata_delete` rather than a negative `ERROR_*` libxl error code.
  - `libxl__userdata_retrieve` (`1422`): tests `errno != ENOENT` instead of `e != ENOENT`.
- Leads produced: none.

### (g) Hypercall continuations, preemption, and unbounded loops
- Dom0 userspace code (no hypercall continuations).
- Checked all loops (`173,221,327,407,416,475,487-496,541,549,709,719,761,795,814,1203,1213,1312`):
  - `libxl__build_post` (`487-496`): `retry_transaction:` retries on `EAGAIN`, but operates solely on `/local/domain/<domid>` (`roperm`) and `/vm/<uuid>` (`roperm`) before guest execution (and while paused/DM-suspended on soft reset), so no guest or stubdom can induce transaction conflicts.
  - Every other loop is bounded by dom0 config, hypervisor vcpu/node counts, fixed `sizeof(struct hvm_info_table)`, or dom0 `glob()` results.
- Leads produced: none.

### (h) `ASSERT()`-only checks and reachable `BUG()`/`abort()`/`panic()` paths
- Checked all `assert()` and `abort()` sites in lines 1-1465:
  - `174` (`numa_place_domain`, `#ifdef DEBUG`), `553` (`set_vnuma_info`), `995` (`libxl__domain_firmware`), `1019` (`abort()` in `libxl__domain_firmware` on invalid/ROMBIOS `info->u.hvm.bios` with `QEMU_XEN`), `1083` (`libxl__domain_firmware`), `1156` (`libxl__build_hvm`, non-x86 `#else assert(1)`), `1241` (`libxl__build_hvm`), `1428` (`libxl__userdata_retrieve`, checks `assert(!*data_r)` instead of `!data` on an empty userdata file under `/var/lib/xen`).
- None are reachable with guest-, stubdom-, or driver-domain-controlled inputs.
- Leads produced: none.

### (i) Uninitialised data copied to a guest
- Checked `hvm_build_set_params` (`756-764`): writes `apic_mode`, `nr_vcpus`, zero-filled `vcpu_online`, and checksum into `HVM_INFO_PFN`, which was zero-allocated and initialized by `xg_dom_x86.c:600-609`.
- Checked `libxl__build_post` (`461-492`) and `hvm_build_set_xs_values` (`779-852`): write formatted ASCII strings of dom0 configuration values to XenStore; no uninitialized stack/heap padding is copied to any guest.
- Leads produced: none.

### (j) 32-bit compat translation; PV, HVM and PVH differences; other vCPUs
- No 32-bit compat path (64-bit dom0 userspace toolstack).
- Checked PV (`libxl__build_pv`), HVM (`libxl__build_hvm`), and PVH (`libxl_create.c:606` -> `libxl__build_hvm`) handling:
  - Inactive union-member accesses on PVH builds: `hvm_build_set_xs_values:795` (`info->u.hvm.num_smbios`), `libxl__build_hvm:1124` (`info->u.hvm.mmio_hole_memkb`), and `libxl__build_hvm:1179` (`info->u.hvm.rdm_mem_boundary_memkb`) read `u.hvm` fields without an `info->type == LIBXL_DOMAIN_TYPE_HVM` check when called for `LIBXL_DOMAIN_TYPE_PVH`. Verified against `libxl_types.idl:669-753` that `sizeof(u.pvh)` is 32 bytes while all three `u.hvm` fields lie well beyond offset 32 in the zero-initialized union tail, and `info` is dom0-controlled.
  - PVH PoD target fudge: `libxl__build_post:466` calls `libxl__get_targetmem_fudge` (`libxl_internal.h:4706`, outside this chunk), which checks `info->type == LIBXL_DOMAIN_TYPE_HVM` rather than `info->type != LIBXL_DOMAIN_TYPE_PV` (unlike `libxl_create.c:1257` and `libxl_mem.c:309`). Affects only a PVH guest's own initial `memory/target` margin under PoD, not host or cross-domain security.
- Leads produced: none.

### (k) XSM checks for stub domains and driver domains
- Dom0 userspace library; hypercalls are issued by dom0 `libvirtd`/`xl`, never by a stub domain or driver domain.
- Verified XenStore ACLs created in `libxl_create.c:856-984` and `libxl_dm.c:1895-1961,2205-2216` confirm neither a guest, a stub domain, nor a driver domain (`sys-net`, `sys-usb`) can write any node read in `libxl_dom.c:1-1465` (`/libxl/<domid>/type`, `/tool/xenstored/domid`, `/tool/xenconsoled/domid`, `/local/domain/<domid>/vm`).
- Leads produced: none.

### (l) Chunk XSA history (`XSA-153`, `XSA-160`, `XSA-409`)
- `XSA-153` (`e294a0c3af9f`, *"libxl: adjust PoD target by memory fudge, too"*): originally adjusted `memory/target` in `libxl__build_post`, later refactored to `libxl__get_targetmem_fudge(gc, info)` (`libxl_internal.h:4703`, called at `libxl_dom.c:466`). Checked completeness: HVM PoD guests receive the `LIBXL_MAXMEM_CONSTANT` fudge; PVH PoD guests are omitted in `libxl_internal.h:4706` (outside this chunk; affects only the PVH guest's own balloon margin, not host or cross-domain isolation).
- `XSA-160` (`40412e3c9972`, *"libxl: Fix bootloader-related virtual memory leak on pv build failure"*): removed success-only `libxl__file_reference_unmap` calls from `libxl__build_pv` and moved cleanup to `libxl__domain_build_state_dispose` (`libxl_create.c:1019`). Checked `libxl__build_pv` (`653-681,738`), `libxl__load_hvm_firmware_module` (`871-891`), `libxl__domain_firmware` (`938-989,1046-1078`), and `libxl__build_hvm` (`1237,1242`): all firmware file buffers are gc-tracked via `libxl__ptr_add`, `xc_dom_image` is released on all paths, and Qubes OS does not use `pygrub`/bootloader. Fix is complete.
- `XSA-409` (`7c3bbd940dd8`, *"xen/arm, libxl: Revert XEN_DOMCTL_shadow_op; use p2m mempool hypercalls"*): added `libxl__domain_set_paging_mempool_size` (`libxl_dom.c:1503-1527`, outside X44-0224's range `1-1465`). Checked memory-sizing calls in `libxl__build_pre` (`352-361`): dom0-supplied config only, no sibling defect.
- Leads produced: none.
