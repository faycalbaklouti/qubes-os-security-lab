# Findings — X44-0215 (`tools/libs/light/libxl_create.c:1-1466`)

No leads.

## Why the Bug-Class Pass Found No Security Leads

All 18 functions in `tools/libs/light/libxl_create.c:1-1466` execute exclusively in the trusted dom0 `libxl` toolstack during domain configuration defaulting and domain creation (or toolstack-driven `soft_reset` re-creation). None of these 18 functions read QMP responses or xenstore paths writable by an untrusted HVM/PVH guest, a PV64 stub domain, or a driver domain:

- Configuration inputs (`libxl_domain_config`, `libxl_domain_create_info`, `libxl_domain_build_info`) come from dom0 (`libvirt`/`xl`) and hypervisor `libxl_get_physinfo`.
- Indirect reads from lines 1-1466 touch only dom0-controlled sources: dom0 `/proc/cmdline` (`libxl__is_insecure_pv_passthrough_enabled`, line 1224), host PCI sysfs attributes (`libxl__is_igd_vga_passthru`, line 113), dom0 `/var/run/xen/domid-history` (`libxl__is_domid_recent`, line 789), and dom0-owned `/local/domain/<id>/name` (`libxl__resolve_domid` at line 405 and `libxl__domain_rename` at line 882, protected by `roperm` from line 871).
- Xenstore ACL setup in `libxl__domain_make` (lines 856-985) enforces `noperm` on `/libxl/<domid>` and `/libxl/<domid>/device` (XSA-175), `roperm` on `/local/domain/<domid>`, `/vm/<uuid>`, `cpu`, `memory`, `device` (since `xend_suspend_evtchn_compat` defaults to `false` at line 89), `control`, and `hvmloader`, and `rwperm` only on intended guest-writable leaves/subtrees (`device/suspend/event-channel`, `control/{shutdown,feature-*,sysrq}`, `data`, `error`, `drivers`, `feature`, `attr`, plus `dom_path/{libxl,device-model}` only if `driver_domain` is explicitly enabled).
- IOMMU/passthrough, PoD, vNUMA, altp2m, and vPMU compatibility checks in `libxl__domain_config_setdefault` (lines 1220-1351) fail closed, and Qubes-specific patches (600, 603, 1007, 1010, 1012, 1014, 1202) do not weaken guest, stubdom, or driver-domain isolation under Qubes OS defaults.
- Historical XSA fixes in this range (XSA-160, XSA-175, XSA-368, XSA-409, XSA-443) remain intact.

## `scope.tsv` Reachability Note Check

`scope.tsv` labels `tools/libs/light/libxl_create.c` class `G` with the generic tools note *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*. That note applies to the second half of `libxl_create.c` (lines 1467-2492, which contain `console_xswait_callback` and `libxl__xs_read_*` calls), not to lines 1-1466. Lines 1-1466 do not read guest-writable xenstore nodes or QMP replies; their security relevance under the threat model is setting up the domain's xenstore ACLs and hypervisor creation flags in `libxl__domain_make` and `libxl__domain_config_setdefault`.

## Dom0-Only Non-Security Bugs Noted (Out of Threat Model)

The following clear bugs exist in `tools/libs/light/libxl_create.c:1-1466` but can only be triggered by trusted dom0 toolstack inputs/environment and are therefore not security leads under the Qubes threat model:

1. **`libxl__domain_build_info_setdefault` (`libxl_create.c:236` and `libxl_create.c:504`):** `b_info->vcpu_hard_affinity` (deprecated `cpumap` path) and `b_info->bootloader_user` (`LIBXL_BOOTLOADER_USER` env var from XSA-443) are allocated on `gc` instead of `NOGC`, even though `libxl_domain_build_info_dispose()` later calls `free()` on them, causing double-free/UAF once `gc` is freed (and line 503 leaks any pre-existing `bootloader_user` string).
2. **`libxl__domain_build_info_setdefault` (`libxl_create.c:482`):** `return -ERROR_INVAL;` negates an already-negative `ERROR_INVAL` (`-6`), returning `+6` on out-of-range `max_grant_version`.
3. **`libxl__domain_make` (`libxl_create.c:736-738`):** When `info->domid == RANDOM_DOMID` (unused by Qubes, which uses `DOMID_ANY`), if `libxl__random_bytes()` fails, `break` exits the creation loop with `*domid == INVALID_DOMID` and uninitialized `rc`, hitting `assert(libxl_domid_valid_guest(*domid))` at line 835.
4. **`libxl__domain_make` (`libxl_create.c:868-984`):** Return values of `xs_transaction_start` (`XBT_NULL`), `libxl__xs_mknod`, `xs_write`, and `libxl__xs_writev` are not checked (and Qubes patch 600 at lines 942-944 duplicates upstream's `%s/error` `libxl__xs_mknod` at lines 954-956).
5. **`libxl__domain_config_setdefault` (`libxl_create.c:1293-1311`):** Passes `d_config->b_info.max_memkb` to `libxl__get_required_paging_memory` / `libxl__get_required_iommu_memory` before `libxl__domain_build_info_setdefault` (line 1321) replaces `LIBXL_MEMKB_DEFAULT` (`~0ULL`).
6. **`libxl__domain_build` (`libxl_create.c:601-604`):** On PVH with `pvshim` disabled, `info->u.pvh.pvshim_cmdline` is `NULL` and passed directly to `GCSPRINTF("%s%s%s", ...)`.
