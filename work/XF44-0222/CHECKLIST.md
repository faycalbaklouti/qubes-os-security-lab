# Bug-Class Checklist — Chunk X44-0222

Chunk: `X44-0222` | tree: `r44` | file: `tools/libs/light/libxl_dm.c:917-2391` | class: `G` (G11 dom0 tools) | 12 functions, 1475 lines.

Scope note check (`scope.tsv` for `tools/libs/light/libxl_dm.c`): `scope.tsv` classifies `libxl_dm.c` as class `G` because other parts of the file read XenStore nodes writable by a stub domain (`device-model/<id>/state` in `stubdom_xswait_cb` at line 2605) or QMP replies (`device_model_qmp_cb`, `device_model_postconfig_*` at lines 3088–3353). Within chunk `X44-0222` (lines 917–2391), all 12 functions execute in dom0 during domain creation before either the guest or the stub domain is unpaused. The only non-dom0-originating influence inside this chunk is the completion status `ret` passed into `spawn_stub_pcis_dm()` (line 2233) after `libxl__add_disks()` (a driver-domain block backend could fail or time out disk attachment and trigger the error path). Every XenStore read inside this chunk (`libxl__xs_read_mandatory` on `/local/domain/<guest_domid>/vm` at line 1930, `libxl__domid_to_name` at line 2072, and `libxl_domid_to_name` at line 2329) reads dom0-owned `roperm` nodes created by `libxl__domain_make()` (`libxl_create.c:871,881-882`). The `libxl__device_disk_find_local_path()` call at line 1665 (which reads `<backend>/physical-device-path` in `libxl_disk.c:1718`) is bypassed whenever `device_model_stubdomain=true` (line 1646, Qubes default for HVM) and `libxl_disk.c:1669` also refuses `backend_domname != NULL`.

---

## (a) Sizes, counts, and indices from a guest
- Checked all integer arithmetic, loop bounds, buffer sizing, and index comparisons across lines 917–2391:
  - `libxl__build_device_model_args_new()`: `num_channels` (990), `num_disks` (1111, 1614), `num_nics` (1305), `usbredirection` (`>= 0 && < 5`, 1257–1259), `max_ram_below_4g = (1ULL << 32) - (mmio_hole_memkb << 10)` (1570–1573), `ram_size = libxl__sizekb_to_mb(b_info->max_memkb - b_info->video_memkb)` (1605, printed with `%"PRId64` at 1607), `disk > 'z' - 'a'` (1647), `disk > 4` for CDROM (1678), `disk < 6` / `disk < 4` (1740, 1752). All values come from dom0 `guest_config`, not from a guest.
  - `libxl__dm_vifs_from_hvm_guest_config()`: `nr = guest_config->num_nics`, `GCNEW_ARRAY(dm_config->nics, nr)` (1846–1850). Dom0 config only.
  - `libxl__write_stub_dmargs()`: `dmargs_size` sum over `args[i]` (`int` accumulator at 1901–1910, MiniOS `!is_linux_stubdom` branch only; Qubes uses Linux stubdom) and `i = 1; args[i] != NULL; i++` (1944–1949). Dom0-generated `args` only.
  - `libxl__spawn_stub_dm()`: `dm_config->b_info.max_memkb = stubdomain_memkb + video_memkb` (2086–2087). Dom0 config only.
  - `spawn_stub_launch_dm()`: `num_console` incremented for `serial` / `serial_list` or set to `1` by Qubes patch 1003 (`else num_console = 1`, 2304–2313); `libxl__calloc(gc, num_console, sizeof(libxl__device_console))` (2315); `serial_list[i - STUBDOM_CONSOLE_SERIAL]` (2357–2358). Dom0 config only.
  - Note on dom0-only defect (not attacker-reachable): line 1678 checks `if (disk > 4)` instead of `disk >= 4` for emulated IDE CDROMs (`bus=ide.%u,unit=%u` with `disk / 2, disk % 2` at 1698), which allows `disk == 4` to produce `bus=ide.2,unit=0` despite the warning saying "first 4 disks".
- Leads produced: none.

## (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `libxl_dm.c:917-2391` (`channels[i]`, `disks[i]`, `nics[i]`, `extra[i]`, `extra_pv[i]`, `extra_hvm[i]`, `args[i]`, `console[i]`, `serial_list[i - STUBDOM_CONSOLE_SERIAL]`).
- This chunk is dom0 userspace (`libxl`), not hypervisor code, and none of the indices are guest-controlled.
- Leads produced: none.

## (c) Guest memory read twice (double fetch) / unchecked guest handles
- Checked for any guest memory access, shared-ring reads, or repeated reads of guest-writable XenStore nodes across lines 917–2391.
- No hypervisor `copy_from_guest`/`copy_to_guest` exists here. XenStore reads in this chunk are:
  - `libxl__xs_read_mandatory(gc, t, "/local/domain/<guest_domid>/vm", &vm_path)` (1930–1933) inside a XenStore transaction; node is dom0-owned `roperm` (`libxl_create.c:871,881`).
  - `libxl__domid_to_name(gc, guest_domid)` (2072) and `libxl_domid_to_name(ctx, guest_domid)` (2329); `/local/domain/<guest_domid>/name` is dom0-owned `roperm` (`libxl_create.c:871,882`).
  - `libxl__device_disk_find_local_path()` (1665) reads `<backend>/physical-device-path` (`libxl_disk.c:1718`) only when `!device_model_stubdomain`, `backend_domname == NULL`, and `(disk->script || backend == TAP)`. Under Qubes defaults, HVM uses `device_model_stubdomain=true`, and driver-domain disks have `backend_domname != NULL`.
- Leads produced: none.

## (d) Locking, RCU, teardown races, and use-after-free
- Checked libxl AO/EGC event-loop state ownership, multidev reuse, and async callbacks in lines 917–2391:
  - `libxl__spawn_stub_dm()` starts `sdss->multidev` with callback `spawn_stub_pcis_dm` for `libxl__add_disks` (2221–2224).
  - `spawn_stub_pcis_dm()` runs only after `libxl__multidev_one_callback()` (`libxl_device.c:804-822`) sees all disk `aodev` entries inactive and invokes `multidev->callback(egc, multidev, error)` as its final action before returning; reinitializing `sdss->multidev` for `libxl__add_pcis` with callback `spawn_stub_launch_dm` (2249–2252) does not alias or corrupt live state.
  - `dm_config->disks` aliases `guest_config->disks` (2104) and `dm_config->nics` shallow-copies `guest_config->nics` (1851) for the lifetime of `domcreate_launch_dm` (`guest_config` outlives `sdss`).
  - `dmss_init()` (1987–1991) and `dmss_dispose()` (1993–1997) initialize and idempotently dispose `dmss->qmp` and `dmss->timeout`; `libxl__spawn_stub_dm()` initializes both `sdss->dm` and `sdss->pvqemu` before any error `goto out`, and `stubdom_xswait_cb()` disposes both at 2625–2626.
  - Neither guest nor stub domain is unpaused until `stubdom_pvqemu_cb()` (2572, outside this chunk), eliminating concurrent guest/stubdom teardown races during lines 917–2391.
- Leads produced: none.

## (e) Reference counts and resource leaks on error paths
- Checked allocations, file descriptors, XenStore transactions, and domain creation cleanup across lines 917–2391:
  - `libxl__write_stub_dmargs()` (1886–1975): transaction `t` is initialized to `XBT_NULL` and cleanly aborted in `out:` via `libxl__xs_transaction_abort(gc, &t)` on every error path (1927–1973).
  - `libxl__build_device_model_args_new()`: `*dm_state_fd = open(state->saved_state, O_RDONLY)` at 1544 (non-stubdom only): return value is not checked for `< 0`, and if a later error occurs (e.g., 1590, 1593, 1744, 1756) the caller `device_model_launch()` still closes `dm_state_fd` in `out:` if `>= 0`; dom0-only non-stubdom path.
  - `libxl__spawn_stub_dm()` (2147–2155): carries an upstream comment `/* fixme: this function can leak the stubdom if it fails */`; any failure after `libxl__domain_make()` (2148) calls `spawn_stubdom_pvqemu_cb()` -> `stubdom_xswait_cb()` -> `domcreate_devmodel_started()`, where `domcreate_complete()` cleans up or reports failure in dom0. In `spawn_stub_pcis_dm()` (2244–2247), a driver-domain disk backend failing `libxl__add_disks()` can trigger `ret != 0`, which flows to `spawn_stubdom_pvqemu_cb()` -> `stubdom_xswait_cb()` -> `sdss->callback(egc, &sdss->dm, rc)` (where `libxl_create.c` handles domain creation failure; `libxl__domain_destroy` destroys both guest and stubdom because `image/device-model-domid` was already written at 2172–2175).
  - `spawn_stub_launch_dm()` (2329): `libxl_domid_to_name(ctx, guest_domid)` returns a `malloc`-allocated string that is passed directly to `GCSPRINTF` without `free()`, leaking one short string per stubdom launch (dom0-only minor leak; `libxl__domid_to_name(gc, guest_domid)` should have been used as at line 2072).
- Leads produced: none.

## (f) Error paths that leave state half-updated
- Checked every error return and `goto out` in lines 917–2391:
  - `libxl__build_device_model_args_new()`: returns `ERROR_INVAL`/`ERROR_FAIL` on invalid config or chroot `rmdir`/`mkdir` failure (1507–1522); leaves `*args`/`*envs` untouched on error.
  - `libxl__write_stub_dmargs()`: uses an atomic XenStore transaction for `dm-argv/*` or `dmargs` + `rtc/timeoffset` (1923–1972); partial writes are aborted on failure.
  - `libxl__spawn_stub_dm()` (2167–2220): return values of `libxl__store_libxl_entry` (2167), `libxl__write_stub_dmargs` (2170), `libxl__xs_printf` (2172, 2176, 2183, 2194), `xs_set_target` (2205), and `xs_transaction_start`/`xs_mkdir`/`xs_set_permissions`/`xs_transaction_end` (2212–2219, when `errno != EAGAIN`) are not checked. These are dom0-only XenStore operations executing before guest or stubdom startup; a guest/stubdom cannot induce errors here.
  - `spawn_stub_pcis_dm()` (2244–2257) and `spawn_stub_launch_dm()` (2278–2390): both check `ret` and propagate errors through `spawn_stubdom_pvqemu_cb` / `qmp_proxy_spawn_outcome` with `assert(ret)`.
  - `spawn_stub_launch_dm()` (2367): `need_qemu = libxl__need_xenpv_qemu(gc, &sdss->dm_config)` does not check for negative error returns (unlike `qmp_proxy_spawn_outcome` at line 2508); if `libxl__get_domid()` failed, `need_qemu < 0` would be truthy in `if (need_qemu)` (2371), setting `consback = LIBXL__CONSOLE_BACKEND_IOEMU` before `qmp_proxy_spawn_outcome` aborts on `need_pvqemu < 0`. Dom0-only, not guest-reachable.
- Leads produced: none.

## (g) Hypercall continuations and preemption
- Not applicable: this chunk is dom0 userspace `libxl` code, not a hypercall handler.
- Checked for unbounded loops in userspace:
  - `mkdir` `EINTR` retry loop at 1514–1522 (bounded by signal handling, dom0 only).
  - XenStore transaction retry loops at 1923–1967 (`libxl__write_stub_dmargs`, dom0-owned `/vm/<uuid>` and `/local/domain/<guest_domid>/vm`) and 2211–2219 (`libxl__spawn_stub_dm`, `DEVICE_MODEL_XS_PATH`, before `dm_domid` or `guest_domid` is unpaused). Neither guest nor stubdom can run yet to cause `EAGAIN` livelock.
- Leads produced: none.

## (h) Checks existing only as `ASSERT()`, and `BUG()` / `abort()` paths a guest can reach
- Checked every `assert()` and `abort()` in lines 917–2391:
  - `abort()` at 1602 (`libxl__build_device_model_args_new`): default case of `b_info->type` switch; `b_info->type` is set by dom0 (`PV`/`PVH`/`HVM`).
  - `assert(dm_state_fd != NULL); assert(*dm_state_fd < 0);` at 1826–1827 (`libxl__build_device_model_args`): internal caller contract in `device_model_launch` (2915, 2939).
  - `assert(libxl_defbool_val(guest_config->b_info.device_model_stubdomain));` at 2065 (`libxl__spawn_stub_dm`): caller `domcreate_launch_dm` checks this exact condition at `libxl_create.c:1876`.
  - `assert(ret);` at 2229 (`libxl__spawn_stub_dm`), 2256 (`spawn_stub_pcis_dm`), and 2389 (`spawn_stub_launch_dm`): all `goto out` jumps are guarded by non-zero `ret`.
  - `assert(guest_config->b_info.u.hvm.serial_list);` at 2356 (`spawn_stub_launch_dm`): reachable only when `i >= STUBDOM_CONSOLE_SERIAL` and `!hvm.serial`, which by 2304–2313 requires `hvm.serial_list != NULL`.
- No guest, stubdom, or driver domain can trigger any `assert()` or `abort()` in this chunk.
- Leads produced: none.

## (i) Data copied to a guest that wasn't fully initialised
- Checked all data exposed to the guest or stubdom in lines 917–2391:
  - `libxl__write_stub_dmargs()` (1886–1975): writes NUL-terminated QEMU argv strings into `/vm/<uuid>/image/dm-argv/%03d` (Linux stubdom) or `dmargs` (MiniOS stubdom) with `roperm` (`dom0: NONE`, `dm_domid: READ`). Note that `vnc->passwd` and `spice->passwd` are skipped when `is_stubdom` (1032, 1162), so dom0 VNC/SPICE credentials are not leaked into stubdom XenStore args.
  - `libxl__spawn_stub_dm()` (2172–2216): writes formatted domids/strings to `/local/domain/<guest_domid>/image/device-model-domid`, `/local/domain/<dm_domid>/target`, `/local/domain/<guest_domid>/hvmloader/{bios,allow-memory-relocate}`, and creates `DEVICE_MODEL_XS_PATH` with `dm_domid` owner + `guest_domid` read-only. No uninitialized structs or stack padding are written to XenStore or guest memory.
- Leads produced: none.

## (j) 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked domain-type branches across lines 917–2391:
  - `libxl__build_device_model_args_new()`: handles `LIBXL_DOMAIN_TYPE_HVM` (1096–1480, 1560–1600, 1609–1804) vs `PV`/`PVH` (1024–1026, 1481–1485, 1554–1559). Under Qubes defaults, PVH qubes have no QEMU device model (`libxl__need_xenpv_qemu` returns 0) and HVM qubes use a PV64 Linux stubdom (`is_stubdom=true`, `dm_config->c_info.type = LIBXL_DOMAIN_TYPE_PV`, `max_vcpus = 1` at line 2085).
  - `libxl__vfb_and_vkb_from_hvm_guest_config()` checks `b_info->type != LIBXL_DOMAIN_TYPE_HVM` (1868).
  - No 32-bit compat layer or multi-vCPU guest state handling exists in this chunk.
- Leads produced: none.

## (k) XSM / privilege separation (stubdom & driver domain boundaries)
- Checked privilege setup and XenStore permissions in lines 917–2391:
  - `libxl__build_device_model_args_new()`: disables default QEMU devices (`-nodefaults`, `-no-user-config`, `-display none`, `-vnc none` for non-stubdom, `-net none` when no IOEMU NICs); passes `-xen-domid-restrict` + chroot when `dm_restrict` is enabled (1487–1532); strips `-chardev`/`-mon`/`-vnc`/`-display sdl`/`-spice` when `is_stubdom` (956, 1032, 1084, 1162).
  - `libxl__write_stub_dmargs()` (1895–1898, 1941, 1953): `dm-argv` and `dmargs` are owned by dom0 with read-only permission for `dm_domid` (and not readable by `guest_domid`).
  - `libxl__spawn_stub_dm()`:
    - `dm_config->c_info.ssidref = guest_config->b_info.device_model_ssidref` (2076) preserves stubdom XSM label when XSM is enabled.
    - `xc_domain_set_target(ctx->xch, dm_domid, guest_domid)` (2198) and `xs_set_target(ctx->xsh, dm_domid, guest_domid)` (2205) scope stubdom authority strictly to `guest_domid` (with `xc_domain_set_target` error checked at 2199–2204).
    - `DEVICE_MODEL_XS_PATH(gc, dm_domid, guest_domid, "")` is set to `dm_domid` owner (`XS_PERM_NONE`) and `guest_domid` read-only (`XS_PERM_READ`) (2207–2216), preventing `guest_domid` from forging stubdom state or QMP paths.
  - Qubes patches `0616` and `1003` in `spawn_stub_launch_dm()` (2311–2313, 2367) intentionally avoid spawning a dom0 PV QEMU process for stubdomain consoles, reducing dom0 attack surface.
  - `spawn_stub_pcis_dm()` (Qubes patch `0606`, 2233–2258) attaches dom0-configured guest PCI devices to the paused stubdomain before launch (only devices already configured for `guest_config`).
- Leads produced: none.

## (l) Chunk's own XSA history
- `xsa-history.tsv` lists six XSAs touching `libxl_dm.c`: XSA-119, XSA-142, XSA-180, XSA-258, XSA-266, XSA-443. Checked every one against lines 917–2391:
  - **XSA-119** (`91b0ae9db33f`, explicitly disable default QEMU VNC/SDL backends): lines 1071–1076 (`-vnc none` when `!is_stubdom && !vnc`) and 1082 (`-display none` unconditionally before any `-display sdl` or `-display qubes-gui`) are intact.
  - **XSA-142** (`fa30003c1357`, handle read-only drives with qemu-xen) and **XSA-266** (`724e5aa31b58` + `dd64d3c41a2d`, restore `readonly=` for SCSI drives and COLO secondary):
    - CDROM drives unconditionally include `readonly=on` (1687).
    - Qubes patch `1008` routes all non-CDROM read-only drives (`!disks[i].readwrite`) to SCSI (`lsi53c895a` at 1115, `qemu_disk_scsi_drive_string` at 1718–1739), where `qemu_disk_scsi_drive_string()` (761–762) sets `readonly=on` and the COLO secondary drive (1722–1724) sets `readonly=on`.
    - AHCI (1741–1745) and IDE (1753–1757) branches still reject `!disks[i].readwrite` with `ERROR_INVAL` (defensive, unreachable after Qubes patch `1008` routes `!readwrite` to SCSI).
    - One subtle check: for `disks[i].is_cdrom && disks[i].format == LIBXL_DISK_FORMAT_EMPTY`, `target_path` is `NULL` (1640–1645), so line 1689 omits `file=`, leaving `if=none,readonly=on,id=ide-%i` (still read-only). For stubdom disks (`is_stubdom`), `format = "host_device"` (1634) and `target_path = /dev/xvd<c>` (1655) — no format probing (XSA-258 class) occurs on startup.
  - **XSA-180** (`b0d409d9c494`, `XEN_QEMU_CONSOLE_LIMIT`): implemented in `libxl__spawn_local_dm` / `device_model_launch` (outside lines 917–2391); not regressed in this chunk.
  - **XSA-258** (`d8f65e68a7c1`, specify format on CDROM insert): `format=%s` is explicitly passed on initial CDROM `-drive` at line 1690–1691 (`format` is `"host_device"` for stubdom, `libxl__qemu_disk_format_string(...)` for QDISK, or `"raw"` otherwise; `NULL` format is rejected at 1657–1663).
  - **XSA-443** (`1f762642d2ca`, restricted bootloader mode): touches bootloader/depriv code outside lines 917–2391; in this chunk `dm_restrict` chroot + `-xen-domid-restrict` + `-run-with user=` (1487–1532, 1795–1803) remain intact.
- Leads produced: none.
