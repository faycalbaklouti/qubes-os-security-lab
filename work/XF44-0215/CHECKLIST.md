# Bug-Class Checklist — X44-0215 (`tools/libs/light/libxl_create.c:1-1466`)

Tree: `r44` (`tools/libs/light/libxl_create.c`, lines 1-1466, 18 functions).

## Scope and `scope.tsv` Reachability Check

`scope.tsv` classifies `tools/libs/light/libxl_create.c` as class `G` with the reachability note:
> libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (`sys-net`, `sys-usb`) can write, or QMP replies

Checked against lines 1-1466 of `tools/libs/light/libxl_create.c`:
- Lines 1-1466 contain no QMP reads and no direct reads of xenstore paths writable by a guest, stub domain, or driver domain. (The `libxl__xswait_start` and `libxl__xs_read_*` calls in `libxl_create.c` sit in lines 2049-2335, outside this chunk.)
- The xenstore reads reached indirectly from lines 1-1466 are `libxl__resolve_domid` (line 405, Qubes patch 1012) and `libxl__domain_rename` (line 882), both of which read `/local/domain/<id>/name`, which is owned by dom0 (`roperm`, set at line 871) and not writable by guests.
- Lines 1-1466 remain security-relevant for the domain boundary because `libxl__domain_make` (lines 626-999) establishes the xenstore ACLs (`noperm`, `roperm`, `rwperm`) for every guest, stub domain, and driver domain and passes `xen_domctl_createdomain` flags to Xen, while `libxl__domain_config_setdefault` (lines 1139-1365) enforces IOMMU/PoD/altp2m/vPMU configuration constraints. A guest can also indirectly trigger `initiate_domain_create` -> `libxl__domain_make(..., soft_reset=true)` if the toolstack handles `SHUTDOWN_soft_reset`, though without supplying configuration inputs to lines 1-1466.

## Per-Class Review

### a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `domcreate_vgt_instance` (34-57): `int` parameters `low_gm`, `high_gm`, `fence` (lines 39-41) printed with `%u` (lines 48-52); all come from trusted dom0 `b_info` and `xengt` is unused under Qubes defaults.
- Checked `libxl__domain_build_info_setdefault` (120-507): `max_vcpus` (221-222, 236-246), `avail_vcpus.size > HVM_MAX_VCPUS` (229), `max_memkb`/`target_memkb`/`stubdomain_memkb` (251-265), `num_iomem` loop (273), `video_memkb` bounds per VGA kind (318-348), `max_grant_version` mask (479), and `altp2m_count` (485-493). All come from dom0 `b_info` and hypervisor `physinfo`.
- Checked `libxl__domain_build` (521-624): `vments` and `localents` `libxl__calloc` capacities against exact maximum writes plus trailing NULL terminator — HVM `vments` 7 (6 written + NULL, 543-549) and `localents` 13 (up to 12 written + NULL, 551-574), PV `vments` 11 (up to 10 written + NULL, 581-596), PVH `vments` 3 (2 written + NULL, 610-614); `info->u.hvm.mmio_hole_memkb << 10` (563, 569) uses `uint64_t` dom0 config.
- Checked `libxl__domain_make` (626-999): `b_info->vmtrace_buf_kb << 10` (664, `uint32_t` dom0 config, 0 under Qubes defaults); `v &= DOMID_MASK` (740, `uint16_t`).
- Checked `libxl__get_required_paging_memory` (1101-1122) and `libxl__get_required_iommu_memory` (1124-1137): unsigned arithmetic on dom0 `maxmem_kb` and `smp_cpus`; noted dom0-only ordering quirk where `libxl__domain_config_setdefault` (1293-1311) calls both before `libxl__domain_build_info_setdefault` (1321) resolves `LIBXL_MEMKB_DEFAULT` (`~0ULL`).
- Checked `libxl__domain_config_setdefault` (1139-1365) and `initiate_domain_create` (1367-1450): `poolid` sentinel `-1` checked by `libxl_cpupoolid_is_valid` (1196-1206), `num_virtios` loop (1353), `num_disks` loop (1405); all trusted dom0 config.
- Leads: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array accesses across lines 1-1466: `b_info->vcpu_hard_affinity[i]` (239-243), `b_info->iomem[i]` (274-275), `vments[...]` and `localents[...]` (544-612), `noperm`/`roperm`/`rwperm` (856-865), `d_config->virtios[i]` (1355), `d_config->disks[i]` (1406, 1416).
- All code is dom0 userspace (`libxl`) and no array index is derived from guest, stub domain, or driver-domain input.
- Leads: none.

### c. Guest memory read twice (double fetch) or unchecked guest copy helpers
- Checked all external reads and helper calls in lines 1-1466: no hypervisor `copy_from_guest`/`copy_to_guest` calls exist here (userspace `libxl`), and no guest-, stubdom-, or driver-domain-writable xenstore nodes or QMP replies are read.
- Verified external inputs read in this range: hypervisor `libxl_get_physinfo` (280, 1149), dom0 `/sys/bus/pci/devices/*` via `libxl__is_igd_vga_passthru` (113, `libxl_pci.c:624-650`), dom0 `/proc/cmdline` via `libxl__is_insecure_pv_passthrough_enabled` (1224, `libxl_pci.c:1504-1529`), dom0 `/var/run/xen/domid-history` via `libxl__is_domid_recent` (789, `libxl_domain.c:1535-1566`), and dom0-owned `/local/domain/*/name` via `libxl__resolve_domid` (405) and `libxl__domain_rename` (882).
- Leads: none.

### d. Locking, transaction atomicity, teardown races, and use-after-free
- Checked xenstore transaction handling in `libxl__domain_make` (867-998): all `dom_path`, `vm_path`, and `libxl_path` removals, node creations, ACLs, rename, and writes execute inside one transaction `t` with `EAGAIN` retry (986-988) and abort on `out:` (997).
- Checked `soft_reset` teardown ordering: `libxl_domain.c:1598` removes `/local/domain/<domid>` and `libxl_domain.c:1148` destroys the stubdom before `domain_soft_reset_cb` calls `initiate_domain_create` -> `libxl__domain_make(..., soft_reset=true)`.
- Checked `gc` vs `NOGC` allocation lifetimes in `libxl__domain_build_info_setdefault`: noted two dom0-only lifetime bugs where `b_info->vcpu_hard_affinity` (236, deprecated `cpumap` path) and `b_info->bootloader_user` (504, `LIBXL_BOOTLOADER_USER` env var from XSA-443) are allocated on `gc` rather than `NOGC` despite `libxl_domain_build_info_dispose` freeing them; neither path is reachable from an untrusted domain.
- Checked `init_console_info` (516, `NOGC`) and `libxl__domain_build_state_dispose` (1017-1025, idempotent unmap and `dm_monitor_fd = -1`).
- Leads: none.

### e. Reference counts and resource leaks / underflows on error paths
- Checked userspace resource ownership across all error paths in lines 1-1466:
  - `domcreate_vgt_instance` (43-55): closes `vgt_file` on both `fprintf` success and failure.
  - `libxl__domain_make` (751-822, 867-998): records `*domid = local_domid` immediately after `xc_domain_create` (767) so `initiate_domain_create` (1388) hands the created domain to `domcreate_complete` -> `libxl__domain_destroy` on subsequent failure; destroys and clears `*domid = INVALID_DOMID` when retrying a recent domid (812-819); aborts open transaction `t` on `out:` (997).
  - `libxl__domain_build_state_init`/`dispose` (1012-1025): `dm_monitor_fd` initialized to `-1`, closed only if `>= 0` and reset to `-1`; `pv_kernel` and `pv_ramdisk` unmapped on dispose.
  - `initiate_domain_create` (1378-1450): `dcs->guest_domid` is signed `int` (`libxl_internal.h:4176`), so `INVALID_DOMID` (`-1`) and `0` are skipped by `domcreate_complete` (`if (dcs->guest_domid > 0)` at 2131), while any created `domid > 0` is destroyed on error.
  - Noted dom0-only leak if `libxl_cpu_bitmap_alloc` fails mid-loop in `libxl__domain_build_info_setdefault` (238-245) or if `b_info->bootloader_user` is overwritten at line 503.
- Leads: none.

### f. Error paths that leave state half-updated
- Checked all error returns and `goto out`/`goto error_out` sites across lines 1-1466:
  - `libxl__domain_build_info_setdefault` (482): returns `-ERROR_INVAL` (`+6` instead of `-6`) when `max_grant_version` fails mask validation (dom0-only config error; callers test `if (ret)` so failure still aborts domain creation).
  - `libxl__domain_make` (736-738): on `info->domid == RANDOM_DOMID` and `libxl__random_bytes` failure, `break` leaves `*domid == INVALID_DOMID` and `rc` uninitialized before hitting `assert(libxl_domid_valid_guest(*domid))` at 835 (dom0-only; Qubes uses `DOMID_ANY`).
  - `libxl__domain_make` (868-984): return values of `xs_transaction_start` (`t == XBT_NULL`), `xs_rm`, `libxl__xs_mknod`, `xs_write`, and `libxl__xs_writev` are unchecked; only `libxl__domain_rename` (882) and `xs_transaction_end` (986) are checked. Verified no untrusted guest, stubdom, or driver domain can force dom0 xenstore writes or permission changes inside `libxl__domain_make` to fail (dom0 is exempt from xenstored quotas and access checks).
  - `store_libxl_entry` (1001-1010): return value ignored at `initiate_domain_create:1403` (dom0-only `/libxl/<domid>/dm-version`).
  - `initiate_domain_create` (1382-1450): all failures route through `error_out` -> `domcreate_complete`.
- Leads: none.

### g. Hypercall continuations, preemption, and unbounded work
- Checked all loops in lines 1-1466: `libxl__domain_build_info_setdefault` (238, 273), `libxl__domain_make` (729-822 domid allocation retry, 867-992 xenstore `EAGAIN` retry), `libxl__get_required_iommu_memory` (1130, fixed 4 iterations), `libxl__domain_config_setdefault` (1353), and `initiate_domain_create` (1405).
- No loop counter or retry condition is controlled by an untrusted guest, stubdom, or driver domain (during `libxl__domain_make`, the newly created domain is not yet running, and during `soft_reset` the old `dom_path` and stubdom have already been removed).
- Leads: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` / `abort()` reachable by a guest
- Checked all `assert()` and `abort()` sites in lines 1-1466:
  - `libxl__domain_build_info_setdefault` (180, 204, 216): `default: abort();` in switches on `b_info->device_model_version` (only reachable if dom0 passes an invalid `device_model_version` together with a pre-set `u.hvm.bios`).
  - `libxl__domain_make` (644, 687, 835): `assert(soft_reset || *domid == INVALID_DOMID)`, `assert(info->passthrough != LIBXL_PASSTHROUGH_DEFAULT)`, `assert(libxl_domid_valid_guest(*domid))` — all upheld by dom0 callers (except the dom0-only `RANDOM_DOMID` + `libxl__random_bytes` error path at 737).
  - `libxl__domain_config_setdefault` (1251-1252): `assert` on resolved `c_info->passthrough` after `libxl__arch_passthrough_mode_setdefault` (1247).
  - `initiate_domain_create` (1448): `assert(ret)` on `error_out`, reached only when `ret != 0`.
- None are reachable by an untrusted guest, stubdom, or driver domain.
- Leads: none.

### i. Uninitialized data copied to a guest (padding, partial structures)
- Checked `libxl__domain_make` (653-666): `struct xen_domctl_createdomain create = { ... };` zero-initializes all unspecified fields and padding before `xc_domain_create`.
- Checked guest-readable (`roperm`) xenstore entries written in `libxl__domain_make` (870-980) and `libxl__domain_build` (543-616): `vments` and `localents` are zero-allocated via `libxl__calloc` and populated with explicit strings; dom0-only `/libxl/<domid>` uses `noperm`.
- Checked `init_console_info` (513): zero-initializes struct via `libxl__device_console_init`.
- Leads: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; state of other vCPUs
- 32-bit compat hypercall translation does not apply to x86_64 userspace `libxl`.
- Checked PV, HVM, and PVH branches in `libxl__domain_create_info_setdefault` (70-81), `libxl__domain_build_info_setdefault` (162-219, 298-469), `libxl__domain_build` (537-620), `libxl__domain_make` (668-679, 910-913, 927-934), and `libxl__domain_config_setdefault` (1222-1227, 1257-1296, 1313-1319, 1327-1345):
  - PVH properly shares HVM/PVH paging, HAP, APIC, `timer_mode`, `nested_hvm`, PoD+IOMMU/altp2m restrictions, and `libxl__build_hvm`, without enabling HVM BIOS, device model, `hvmloader`, or `gfx_passthru`.
  - Qubes patch 1014 (1222-1227) permits no-IOMMU PCI passthrough only for PV domains when dom0 `/proc/cmdline` explicitly sets `qubes.enable_insecure_pv_passthrough` (not HVM/PVH, off by default).
  - Qubes patch 1010 (362) defaults `u.hvm.vkb_device` to `false`; Qubes patch 1007 (186-187) permits HVM `cmdline` without `kernel` only when `device_model_stubdomain` is enabled; upstream `024e7131be` (365) defaults `u.hvm.pirq` to `false`.
  - Noted harmless PVH quirk at `libxl__domain_build:601-604`: passes `NULL` `info->u.pvh.pvshim_cmdline` to `GCSPRINTF("%s%s%s", ...)` when `pvshim` is false (`state->shim_cmdline` is unused when `state->shim_path == NULL`).
- Leads: none.

### k. XSM / privilege checks for stub domains and driver domains
- XSM/FLASK is disabled under Qubes defaults; checked security-label and privilege-boundary setup in dom0 toolstack:
  - `libxl__domain_create_info_setdefault` (84-87): defaults `driver_domain` to `false` and `ssidref` to `SECINITSID_DOMU`.
  - `libxl__domain_build_info_setdefault` (143-145): defaults stubdom `device_model_ssidref` to `SECINITSID_DOMDM`.
  - `libxl__domain_config_setdefault` (1152-1193): resolves FLASK labels via `libxl_flask_context_to_sid`, failing closed on any error except `ENOSYS`.
  - `libxl__domain_make` (856-985): sets `noperm` on `/libxl/<domid>` and `/libxl/<domid>/device`; `roperm` on `/local/domain/<domid>`, `/vm/<uuid>`, `cpu`, `memory`, `device`, `control`, `hvmloader`; and `rwperm` only on designated guest-writable subtrees/leaves (`device/suspend/event-channel`, `control/{shutdown,feature-*,sysrq}`, `data`, `error`, `drivers`, `feature`, `attr`, plus `dom_path/{libxl,device-model}` only when `driver_domain=true`). Verified `/local/domain/<driver_domid>/{libxl,device-model}` cannot alias dom0's `/libxl/` or `/local/domain/0/device-model/`.
- Leads: none.

### l. Chunk XSA history (`xsa-history.tsv`)
Checked all six XSAs whose fixes touched `tools/libs/light/libxl_create.c`:
1. **XSA-46 (`545607eb3cfe`)** — guest IRQ mapping and permission in `domcreate_launch_dm`: lies after line 1466 (outside this chunk); no IRQ permission setup exists in lines 1-1466.
2. **XSA-160 (`40412e3c9972`)** — `pv_kernel`/`pv_ramdisk` mmap leak on PV build failure: handled in `libxl__domain_build_state_dispose` (1017-1025), called from `domcreate_complete` (2102) and `stubdom_xswait_cb` (2623). Both file references are unmapped and `dm_monitor_fd` is closed and reset to `-1`.
3. **XSA-175 (`811b188addb9`)** — dom0-private device tracking in `/libxl/<domid>/device` separated from guest-writable frontend entries: verified in `libxl__domain_make` (876-905) that `/libxl/<domid>` and `/libxl/<domid>/device` use `noperm`, `/local/domain/<domid>/device` uses `roperm` (because `xend_suspend_evtchn_compat` defaults to `false` at line 89), and only `device/suspend/event-channel` gets `rwperm`. `store_libxl_entry` (1001-1010) and line 983 write dom0-private `dm-version` and `type` under `/libxl/<domid>`.
4. **XSA-368 (`3ebe9a1a82` / `b0d7739f10dc`)** — rejecting PoD combined with altp2m (plus PoD with IOMMU/vNUMA): verified in `libxl__domain_config_setdefault` (1257-1281, 1327-1345) for both HVM (legacy boolean and enum `altp2m`) and PVH.
5. **XSA-409 (`156a239ea288`)** — `EXTRA_DEFAULT_PAGING_MEM_MB` in `libxl__get_required_paging_memory` (1101-1122): present and intact (0 on x86).
6. **XSA-443 (`1f762642d2ca`)** — restricted bootloader defaults (`bootloader_restrict`, `bootloader_user`) in `libxl__domain_build_info_setdefault` (495-504): present; external dom0 bootloaders are unused under Qubes defaults (noted the dom0-only `gc` allocation defect on `LIBXL_BOOTLOADER_USER` at line 504 under class d).
- Leads: none.
