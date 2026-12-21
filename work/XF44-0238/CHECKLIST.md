# Bug-Class Checklist — Chunk X44-0238

Chunk: `X44-0238` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue)
Files: `tools/libs/light/libxl_linux.c:1-371` (9 functions), `tools/libs/light/libxl_mem.c:1-659` (15 functions)

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- `tools/libs/light/libxl_linux.c`:
  - `get_hotplug_env` (45-103): checked `arraysize = 15` against worst-case `nr` path (`LIBXL__DEVICE_KIND_VIF` + `LIBXL_NIC_TYPE_VIF_IOEMU` fallthrough to `LIBXL_NIC_TYPE_VIF`): 8 base entries + 2 (`netdev`) + 2 (`INTERFACE`) + 2 (`vif`) + 1 (`NULL`) = 15 (`assert(nr <= arraysize)` at line 100). `dev->domid` and `dev->devid` come from dom0/backend directory names, never guest input.
  - `libxl__hotplug_nic` (107-161): checked `arraysize = 4` and both branches populating exactly 4 slots (`assert(nr == arraysize)` at line 156); `num_exec` is bounded by `libxl__get_hotplug_script_info` (line 224, `num_exec > 1`) and maintained internally in `libxl_device.c`.
  - `libxl__hotplug_disk` (163-199): checked `arraysize = 3` and 3 populated slots (`assert(nr == arraysize)` at line 192); `num_exec != 0` rejected at line 211.
  - `libxl__pci_numdevs` (245-265) and `libxl__pci_topology_init` (267-313): checked directory entry counting and `if (i == num_devs)` bounds check before writing `devs[i]` (line 289). Checked `sscanf(entry->d_name, "%x:%x:%x.%d", &dom, &bus, &dev, &func)` (line 296, minor signed `%d` format for `unsigned int func`, masked with `func & 7` at line 304) over dom0 `/sys/bus/pci/devices`.
  - `libxl__local_dm_preexec_restrict` (335-363): checked iteration over static 5-entry `rlimits[]` terminated by `RLIMIT_NLIMITS` (lines 318-333, 348).
- `tools/libs/light/libxl_mem.c`:
  - `libxl_domain_setmaxmem` (25-100): checked `strtoull` parsing of dom0-owned `memory/target` (lines 51-56; does not check empty string, leading minus, or `ERANGE`) and unchecked `uint64_t` addition `max_memkb + size` (line 76) on dom0-supplied `max_memkb`.
  - `libxl__fill_dom0_memory_info` (102-178): checked `strtoull` parsing of dom0 `/local/domain/0/memory/{target,static-max}` (lines 127-145).
  - `libxl_set_memory_target` (180-353): checked `strtoull` on dom0-owned `memory/target` and `memory/static-max` (lines 240-264), `atoi(videoram_s)` signed-to-`uint64_t` conversion (line 268; dom0 writes non-negative `video_memkb` at `libxl_dom.c:468`), `llabs(target_memkb)` (line 271, UB if dom0 passes `INT64_MIN` with `relative=1`), `current_target_memkb + target_memkb` (line 274), `target_memkb - videoram` unsigned underflow (line 276, rejected by `new_target_memkb > memorykb` at line 277 unless `memorykb` is huge), and `new_target_memkb + videoram`, `memorykb + size`, `new_target_memkb + size` (lines 296-297, 311). All inputs originate from dom0 or dom0-owned XenStore nodes.
  - `libxl__get_memory_target` (356-413): checked `strtoull` on dom0-owned `memory/target` and `memory/static-max` (lines 386-399).
  - `libxl__memkb_64to32` (415-433): checked narrowing check `*ptr32 = val64; if (*ptr32 == val64)` (lines 423-425).
  - `libxl__domain_need_memory_calculate` (457-487): checked `uint64_t` additions of dom0 `b_info` fields and 2 MiB alignment rounding (lines 463-483).
  - `libxl_get_free_memory` (554-569), `libxl_wait_for_free_memory` (580-603), `libxl_wait_for_memory_target` (605-651): checked `uint64_t` page-to-KiB conversions (`* 4`) and sums (`free_pages + scrub_pages`, `current_memkb + outstanding_memkb`), all bounded by host physical RAM in Xen.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Both files belong to userspace `libxenlight` (`tools/libs/light/`), where Xen hypervisor speculation macros do not apply.
- Checked all array indexing in both files: `env[nr++]` (`libxl_linux.c:55-99`), `(*args)[nr++]` (`libxl_linux.c:144-154, 189-191`), `devs[i]` (`libxl_linux.c:302-304`), and `rlimits[i]` (`libxl_linux.c:348-357`). None are indexed by guest-controlled values.
- Leads produced: none.

## c. Guest memory read twice (double fetch) / unchecked guest handles / cross-boundary XenStore reads
- Userspace `libxl` has no `copy_from_guest` / `copy_to_guest` / `guest_handle_okay` calls; checked the equivalent XenStore read surface (`libxl__xs_read`, `libxl__nic_type`, `libxl_get_stubdom_id`) and permissions of every path read:
  - `libxl_linux.c`:
    - `be_path/gatewaydev` (line 67), `be_path/type` via `libxl__nic_type` (lines 72, 125; `libxl_device.c:149`), `be_path/script` (lines 116, 171): `device_hotplug` (`libxl_device.c:1265`) requires `aodev->dev->backend_domid == local domid`, so `be_path` is always owned by the local backend domain (`backend_perms` at `libxl_device.c:193-196`: owner = `backend_domid`, default `XS_PERM_NONE`, frontend `XS_PERM_READ` only). Noted that `be_path/type` is read twice without a transaction (once at line 125 in `libxl__hotplug_nic` and once at line 72 in `get_hotplug_env`), which cannot be triggered by a frontend guest because the frontend has read-only access and `arraysize=15` accommodates `VIF_IOEMU` regardless.
    - `<dompath>/image/device-model-domid` via `libxl_get_stubdom_id` (line 225; `libxl_utils.c:204`): `/local/domain/<domid>` is created with `roperm` (`libxl_create.c:859-871`: owner 0, `<domid>` READ-ONLY).
  - `libxl_mem.c`:
    - `<dompath>/memory/target` (lines 45, 119, 223, 365), `<dompath>/memory/static-max` (lines 120, 249, 367), `<dompath>/memory/videoram` (line 266): `/local/domain/<domid>/memory` is created with `roperm` (`libxl_create.c:889-891`: owner 0, `<domid>` READ-ONLY). Qubes `qubes-core-admin/qubes/vm/qubesvm.py:3302-3306` grants guest write permissions only to `memory/meminfo` and `memory/swapinfo`, neither of which `libxl_mem.c` reads (confirmed in live Qubes XenStore dump `EXP-U29/raw-u29/xs-dump-2.txt`).
    - Noted dom0-only TOCTOU between `libxl__get_memory_target` (lines 365-375, unlocked/non-transactional reads) and `libxl__fill_dom0_memory_info` (lines 119-124, transactional re-read): only applies to `domid == 0` when dom0's own `memory/{target,static-max}` nodes are populated concurrently.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- `libxl_linux.c`: acquires no locks; uses GC-managed allocations (`GCNEW_ARRAY`, `GCSPRINTF`, `libxl__xs_read`) and balanced `opendir`/`closedir`.
- `libxl_mem.c`:
  - `libxl_domain_setmaxmem` (37-43, 95-98) and `libxl_set_memory_target` (200-206, 348-351): acquire `CTX_LOCK` then `libxl__lock_domain_userdata(gc, domid)` and release in reverse order on every exit path, with matching `libxl_domain_config_init`/`_dispose`.
  - `libxl__fill_dom0_memory_info` (114-176) and `libxl_wait_for_memory_target` (616-650): properly dispose and re-init `libxl_dominfo` on every loop iteration and exit path.
  - `libxl_domain_need_memory_0x041200` (524-539): properly disposes local `libxl_domain_build_info` copy on all paths.
  - `libxl__get_memory_target` (356-413): reads `memory/target` and `memory/static-max` without `CTX_LOCK` or a XenStore transaction (dom0-only read; can race with concurrent dom0 updates or initial dom0 fill as noted in class c/f).
- Leads produced: none.

## e. Reference counts and resource leaks on error paths
- `libxl_linux.c`: checked `opendir`/`closedir` in `libxl__pci_numdevs` (251-262) and `libxl__pci_topology_init` (276-310); `dir` is closed on both normal and error paths. All dynamic buffers belong to `gc`.
- `libxl_mem.c`:
  - Checked `GC_INIT`/`GC_FREE` pairing in all 8 functions that initialize a GC (`libxl_domain_setmaxmem`, `libxl_set_memory_target`, `libxl__memkb_64to32`, `libxl_get_memory_target`, `libxl_domain_need_memory`, `libxl_domain_need_memory_0x041200`, `libxl_get_free_memory`, `libxl_wait_for_free_memory`).
  - Checked `libxl_physinfo` usage without `libxl_physinfo_dispose` in `libxl__fill_dom0_memory_info` (153), `libxl_get_free_memory` (560), and `libxl_wait_for_free_memory` (588): verified in `libxl_types.idl:1187-1217` that `libxl_physinfo` contains only scalar fields and fixed-size `libxl_hwcap` (no heap allocations).
  - Checked XenStore transactions `t` in `libxl__fill_dom0_memory_info` (117, 169) and `libxl_set_memory_target` (221, 225, 342): ended on all paths (noted missing `t == XBT_NULL` check after `xs_transaction_start`).
- Leads produced: none.

## f. Error paths that leave state half-updated
- `libxl_linux.c`:
  - `libxl__local_dm_preexec_restrict` (335-363): if `setrlimit` fails after `unshare`, caller `device_model_launch` (`libxl_dm.c:3022-3023`) immediately calls `_exit(-1)`.
  - Hotplug builders return `NULL` or `ERROR_FAIL` without side effects.
- `libxl_mem.c` (all dom0-only paths):
  - `libxl_domain_setmaxmem` (31, 46-58, 76-91): returns positive `rc = 1` on early validation failures instead of a negative `ERROR_*`; if `libxl__xs_printf` fails at line 87, `xc_domain_setmaxmem` has already changed hypervisor maxmem without updating `memory/static-max`.
  - `libxl__fill_dom0_memory_info` (121-124, 158-174): if both `target` and `staticmax` already exist when transaction starts, jumps to `out` returning `rc = 0` without writing `*target_memkb` or `*max_memkb` (leaving caller `libxl__get_memory_target`'s stack locals uninitialized); ignores return values of `libxl__xs_printf` (158, 162); passes `abort = 0` to `xs_transaction_end` even on error paths (169) and retries on `EAGAIN`; makes an unused `libxl_get_physinfo` call (153).
  - `libxl_set_memory_target` (295-346): calls `xc_domain_setmaxmem` (297) and `xc_domain_set_pod_target` (310) inside the XenStore transaction retry loop prior to commit, so failure at lines 312 or 327 or transaction abort leaves hypervisor limits already changed; ignores `libxl__xs_printf` errors (323, 336); if `xs_transaction_end` fails with `errno != EAGAIN` (342-345), returns `rc = 0` without reporting the commit failure.
  - `libxl__memkb_64to32` (423-428): writes truncated `*ptr32 = val64` before checking `*ptr32 == val64`, modifying `*ptr32` even when returning `ERROR_FAIL`.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- Neither file implements hypercalls.
- Checked all loops for guest-controllable unbounded execution:
  - `libxl__pci_numdevs` (257) and `libxl__pci_topology_init` (283): iterate dom0 `/sys/bus/pci/devices`.
  - `libxl__local_dm_preexec_restrict` (348): iterates 5-entry static `rlimits[]`.
  - `libxl__fill_dom0_memory_info` (116) and `libxl_set_memory_target` (220): XenStore `EAGAIN` retry loops operate only on dom0-owned `memory/*` nodes that guests cannot write.
  - `libxl_wait_for_free_memory` (587): strictly bounded by `while (wait_secs > 0)` (decrements every second, returns `ERROR_NOMEM`).
  - `libxl_wait_for_memory_target` (619-641): does not decrement `wait_secs` when `current_memkb < prev_memkb` (documented in `tools/include/libxl.h:2048-2058`). Checked callers: `xl` (`tools/xl/xl_vmcontrol.c:393`) calls it only for `domid = 0` when `autoballoon != 0`, and Qubes sets `autoballoon=0` in `/etc/xen/xl.conf` (`qubes-core-admin/rpm_spec/core-dom0.spec.in:147`) and manages memory via `qmemman` (`qubes/qmemman/systemstate.py`). Checked `EXP-U29/step4/libvirt-10.5.0-libxl-calls.txt` (1 call site in libvirt, dom0 autoballoon path). No untrusted guest can trigger or be passed as `domid` under Qubes defaults.
- Leads produced: none.

## h. `ASSERT()`-only checks and `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()` / `abort()` paths
- `libxl_linux.c`:
  - `assert(nr <= arraysize)` at line 100 (`get_hotplug_env`): invariant (`nr <= 15 == arraysize`).
  - `assert(nr == arraysize)` at line 156 (`libxl__hotplug_nic`): invariant (`nr == 4 == arraysize`).
  - `assert(nr == arraysize)` at line 192 (`libxl__hotplug_disk`): invariant (`nr == 3 == arraysize`).
  - `libxl__device_nic_devname` (called at lines 79, 90) has `abort()` on default `type`, but both call sites pass constant enum values `LIBXL_NIC_TYPE_VIF_IOEMU` and `LIBXL_NIC_TYPE_VIF`.
- `libxl_mem.c`: no `assert()`, `abort()`, or panic paths.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- Neither file copies buffers directly to a guest. Checked all XenStore writes (`libxl_mem.c:84, 158, 162, 323, 336`): all format initialized `uint64_t` values as decimal strings.
- Checked whether the dom0-only uninitialized stack variables `target_memkb`/`max_memkb` in `libxl__get_memory_target` (lines 363-408, when racing with concurrent dom0 init in `libxl__fill_dom0_memory_info:121-124`) can reach any guest: callers are `libxl_get_memory_target` (used in-process by `libxl_wait_for_memory_target`) and `retrieve_domain_configuration_end` (`libxl_domain.c:2571`, dom0 in-memory config retrieval), and the path only runs for `domid == 0`. No uninitialized data reaches a guest.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked ABI compatibility wrappers in `libxl_mem.c`: `libxl__memkb_64to32` (415-433), `libxl_get_memory_target_0x040700` (447-455), `libxl_domain_need_memory_0x041200` (515-541), `libxl_domain_need_memory_0x040700` (543-552), `libxl_get_free_memory_0x040700` (571-578). Truncation past `UINT32_MAX` is caught by `libxl__memkb_64to32`. Noted that `libxl_get_memory_target_0x040700:450` and `libxl_domain_need_memory_0x040700:547` pass uninitialized `uint64_t` stack locals by value when `rc != 0` (unused by `libxl__memkb_64to32` due to `if (rc) goto out` at line 420).
- Checked PV/HVM/PVH handling:
  - `libxl_set_memory_target` (309): calls `xc_domain_set_pod_target` only when `domid && d_config.c_info.type != LIBXL_DOMAIN_TYPE_PV` (r44 adds `domid &&` vs r43 via upstream commit `489a7c50c0`).
  - `libxl__domain_need_memory_calculate` (466-481): handles `PVH`, `HVM` (with `device_model_stubdomain` adding `stubdomain_memkb + video_memkb`), and `PV`, rejecting unknown types with `ERROR_INVAL`.
- Other vCPUs: not applicable in userspace `libxl`.
- Leads produced: none.

## k. XSM / privilege boundaries for stub domains and driver domains
- Userspace `libxl` relies on XenStore ACLs and hypervisor XSM checks on domctl/sysctl hypercalls.
- Verified XenStore ACLs for every path accessed in chunk X44-0238:
  - `/local/domain/<be>/backend/<kind>/<fe>/<devid>/*` (`libxl_linux.c:67,72,116,125,171`): `backend_perms` (`libxl_device.c:193-196`) gives ownership to `<be>` and read-only (`XS_PERM_READ`) to `<fe>`. In dom0, `device_hotplug` (`libxl_device.c:1265`) skips hotplug info whenever `backend_domid != 0`, so driver domains (`sys-net`, `sys-usb`) cannot cause dom0 to read their backend nodes. Inside driver domains running `xl devd` (`xendriverdomain.service`), frontend AppVMs cannot write the driver domain's backend nodes.
  - `/local/domain/<domid>/image/device-model-domid` (`libxl_linux.c:225`) and `/local/domain/<domid>/memory/{target,static-max,videoram}` (`libxl_mem.c:45,119,120,223,249,266,365,367`): `roperm` (`libxl_create.c:859-891`) owned by dom0 with read-only access for `<domid>` (and stubdomain via `xs_set_target` at `libxl_dm.c:2205`). Qubes `qubesvm.py:3302-3306` opens write access only on `memory/meminfo` and `memory/swapinfo`.
- Leads produced: none.

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: neither `tools/libs/light/libxl_linux.c` nor `tools/libs/light/libxl_mem.c` has any historical XSAs (`-`).
- Also checked against the general `libxl` XenStore-trust XSA pattern (XSA-175 / XSA-178, reading guest-writable nodes instead of dom0-owned nodes): confirmed every XenStore read in both files targets a dom0-owned (`roperm`) or local-backend-owned (`backend_perms`) node.
- Leads produced: none.
