# Bug-Class Checklist — Chunk X44-0216 (`tools/libs/light/libxl_create.c:1467-2492`, tree `r44`)

## Scope note check (`scope.tsv`)

`scope.tsv` classifies `tools/libs/light/libxl_create.c` as `G` with note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies."*

Checked against `libxl_create.c:1467-2492`:
- Class `G` is accurate, and stub-domain xenstore (`device-model/<domid>/physmap/*` via `do_domain_soft_reset:2347` -> `libxl__save_emulator_xenstore_data`) plus driver-domain/stubdom async return codes (`domcreate_launch_dm:1762`, `domcreate_devmodel_started:1995`, `domcreate_attach_devices:2020`, `soft_reset_dm_suspended:2369`) do reach this chunk.
- Two corrections to the note for this range:
  1. Direct hypercall entry point omitted: an untrusted HVM guest kernel triggers `libxl_domain_soft_reset` (`2471`) -> `do_domain_soft_reset` (`2270`) -> `soft_reset_dm_suspended` (`2369`) -> `domain_soft_reset_cb` (`2227`) -> `domcreate_complete` (`2092`) via `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` (reason 5), because Qubes's `libvirtd` (`libvirt_driver_libxl.so`, `libxlDomainShutdownThread`) invokes `libxl_domain_soft_reset` unconditionally on `LIBXL_SHUTDOWN_REASON_SOFT_RESET` regardless of `<on_reboot>preserve</on_reboot>`.
  2. Xenstore permissions for nodes read directly in this chunk: `/local/domain/<domid>/store/ring-ref`, `/local/domain/<domid>/console/ring-ref` (`do_domain_soft_reset:2318,2327`), and `/local/domain/<domid>/console/tty` (`domcreate_attach_devices:2042`, `console_xswait_callback:2068`, `do_domain_soft_reset:2336`) reside under `roperm` (`libxl_create.c:871`) and `ro_front` (`libxl_console.c:337-347`), writable only by dom0, not by the guest.

---

## Per-class checks

### a. Sizes, counts, and indices from a guest
- Checked `domcreate_stream_done` (`1650-1686`): `vments` array sizes (`7` HVM, `11` PV, `3` PVH) match the maximum written entries plus NULL terminator.
- Checked `domcreate_launch_dm` (`1767-1903`): all counts (`num_ioports`, `num_irqs`, `num_iomem`, `num_channels`, `num_pvcallsifs`, `num_virtios`, `num_vkbs`, `num_vfbs`) come from dom0 `d_config`; `io->first + io->number - 1` (`1771,1778,1802,1809,1820`) is log-only.
- Checked `libxl__add_dtdevs` (`1949`), `set_disk_colo_restore` (`2423`), `unset_disk_colo_restore` (`2431`): loops bounded by dom0 `num_dtdevs` / `num_disks`.
- Checked `domcreate_attach_devices` (`2020-2040`): `dcs->device_type_idx` starts at `-1` (`domcreate_devmodel_started:2000`), increments before indexing `device_type_tbl[]` (`1972-1985`, NULL-terminated), and is only indexed at `2022` when `ret != 0` from a prior `multidev` callback (`device_type_idx >= 0`).
- Checked `do_domain_soft_reset` (`2317-2342`): `atol(xs_store_mfn)` and `atol(xs_console_mfn)` read dom0-owned `roperm`/`ro_front` xenstore nodes (`store/ring-ref`, `console/ring-ref`); `srs->toolstack_buf`/`srs->toolstack_len` (`2347-2348`) are populated from stubdom-writable `device-model/<domid>/physmap/*` inside `libxl__save_emulator_xenstore_data` (`libxl_dom_save.c:186-234`, outside this chunk) and passed to `libxl__restore_emulator_xenstore_data` at `domain_soft_reset_cb:2242`.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array indexing in `libxl_create.c:1467-2492` (`vments[]`, `d_config->b_info.ioports[]`, `irqs[]`, `iomem[]`, `channels[]`, `pvcallsifs[]`, `virtios[]`, `vkbs[]`, `vfbs[]`, `dtdevs[]`, `disks[]`, `device_type_tbl[]`). This file is userspace dom0 toolstack (`libxl`), not hypervisor code, and none of these indices are guest-controlled.
- Leads produced: none.

### c. Guest memory read twice (double fetch) / unchecked guest handles
- Checked all input reads in `libxl_create.c:1467-2492`. Userspace toolstack code has no `copy_from_guest` / `guest_handle_okay` calls.
- Checked xenstore reads (`console_xswait_callback:2068-2090`, `do_domain_soft_reset:2310-2342`): `console_xswait_callback` tests `p && p[0] != '\0'` without parsing; `do_domain_soft_reset` reads `store/ring-ref`, `console/ring-ref`, and `console/tty` once each from dom0-owned `roperm`/`ro_front` nodes.
- Leads produced: none.

### d. Locking, races, teardown, and use-after-free
- Checked `domcreate_complete` (`2109-2126`): holds `CTX` lock, acquires `libxl__lock_domain_userdata`, checks NULL (`2116`), and releases via `libxl__unlock_file(lock)` (`2124`) before returning.
- Checked `do_domain_soft_reset` (`2285,2306`) with `domain_create_cb` (`2403`): stores pointer to stack-local `uint32_t domid_out` in `cdcs->domid_out`; for asynchronous callers (`ao_how != NULL`), `AO_INPROGRESS` (`2363`) returns before `domain_create_cb` writes `*cdcs->domid_out = domid`, causing a 4-byte stack use-after-return.
- Checked `domcreate_launch_dm` (`1875-1892`) with `domcreate_complete` (`2092-2141`): invokes `libxl__spawn_stub_dm` / `libxl__spawn_local_dm` before calling `libxl__grant_vga_iomem_permission`; on VGA grant error (`1886-1887`), jumps to `error_out` -> `domcreate_complete` while `dcs->sdss` async callbacks remain active (or already completed `dcs` synchronously), leading to use-after-free / double completion of `dcs`/`ao`.
- Leads produced: `X44-0216-04`, `X44-0216-05`.

### e. Reference counts and resource lifecycle (FDs, heap allocations, watches)
- Checked `do_domain_soft_reset` (`2288-2308`) -> `domain_soft_reset_cb` (`2263-2264`) -> `domcreate_complete` (`2102`) -> `libxl__domain_build_state_dispose` (`1017-1025`): `do_domain_soft_reset` zero-allocates `srs` via `GCNEW(srs)` without calling `libxl__domain_build_state_init(&dcs->build_state)`, leaving `dcs->build_state.dm_monitor_fd == 0`. Any error in `domain_soft_reset_cb` invokes `domcreate_complete` before `initiate_domain_create:1379` runs `libxl__domain_build_state_init`, causing `libxl__domain_build_state_dispose` to execute `close(0)` on the dom0 toolstack (`libvirtd`).
- Checked `do_domain_soft_reset` (`2296-2298, 2365-2366`) and `do_domain_create` (`2188-2189, 2197, 2222-2223`): `libxl_domain_config_copy(ctx, &...guest_config_saved, d_config)` allocates heap memory outside `gc`, and error exits returning `AO_CREATE_FAIL(rc)` omit `libxl_domain_config_dispose(&...guest_config_saved)`. In `do_domain_soft_reset:2347-2351`, a compromised stubdomain can trigger `libxl__save_emulator_xenstore_data` failure to leak `guest_config_saved` in `libvirtd`.
- Checked `console_xswait` lifecycle (`do_domain_create:2202`, `do_domain_soft_reset:2303`, `domcreate_attach_devices:2049-2059`, `console_xswait_callback:2088`, `domcreate_complete:2100`): always initialized before use and stopped idempotently.
- Checked PV kernel/ramdisk unmap (`domcreate_stream_done:1706-1709`, `domcreate_complete:2102` -> `libxl__domain_build_state_dispose:1019-1020`): idempotent.
- Leads produced: `X44-0216-01`, `X44-0216-03`.

### f. Error paths leaving state half-updated
- Checked `domcreate_bootloader_done` (`1486-1566`): sets `dcs->srs.dcs = dcs` (`1512`) before any `goto out` (`1530,1535`), and `domcreate_stream_done` (`1629-1630`) uses `srs->dcs->ao` rather than `srs->ao`.
- Checked `domcreate_launch_dm` (`1828-1938`): return values of `libxl__device_console_add` (`1837,1872,1914`), `libxl__device_add` (`1842,1846,1860,1901`), and `libxl__device_vuart_add` (`1908`) are ignored; `libxl__grant_vga_iomem_permission` failure (`1885-1887`) leaves `dcs->sdss` in flight while calling `domcreate_complete`.
- Checked `domcreate_complete` (`2107-2140`): if `retain_domain` is true (`rc == 0`) and userdata locking or `libxl__set_domain_configuration` fails (`2116-2123`), `retain_domain` is not recomputed so the domain remains alive while error `rc` is returned to the caller alongside `guest_domid`.
- Checked `soft_reset_dm_suspended` (`2369-2393`): ignores its `int rc` parameter from `libxl__domain_suspend_device_model`, proceeding to `xs_release_domain` (`2386`) and `libxl__domain_destroy(soft_reset=true)` (`2392`) even when device-model/stubdom suspend failed.
- Checked `domain_soft_reset_cb` (`2236-2264`): on `rc != 0` at `2236`, jumps to `domcreate_complete` while `cdcs->dcs.guest_domid` is still `0` (skipping `libxl__domain_destroy` at `domcreate_complete:2131`) and `dm_monitor_fd` is `0` (calling `close(0)`); at `2242`, invokes `libxl__restore_emulator_xenstore_data` after `srs->dds` destroyed the stubdom so `libxl_get_stubdom_id` returns `0` (writing stubdom `physmap/*` under `/local/domain/0/device-model/<domid>`); at `2253`, passes POSIX `-1` from `rename()` directly as `rc` to `domcreate_complete`.
- Leads produced: `X44-0216-01`, `X44-0216-02`, `X44-0216-03`, `X44-0216-05`.

### g. Hypercall continuations, preemption, and unbounded work
- Checked all loops and asynchronous waits in `libxl_create.c:1467-2492`. No hypercall continuations (userspace toolstack).
- `domcreate_attach_devices` recursion (`2038`) is bounded by the 11 entries of `device_type_tbl` (`1972-1985`).
- `console_xswait` (`2052`) has bounded timeout `LIBXL_INIT_TIMEOUT * 1000`.
- Leads produced: none.

### h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `abort()`, `panic()`
- Checked all `assert()` and `abort()` calls in `libxl_create.c:1467-2492`:
  - `domcreate_rebuild_done:1746`, `domcreate_launch_dm:1937`, `domcreate_devmodel_started:2005`, `domcreate_attach_devices:2064`: `assert(ret)` only reachable when `ret != 0`.
  - `domcreate_launch_dm:1925`: `assert(!dcs->sdss.dm.guest_domid)` safe because `initiate_domain_create:1394` zeroes it and `1921` is in the opposite branch.
  - `domcreate_launch_dm:1934`: `abort()` unreachable (all switch branches return or jump to `error_out`).
- Indirect assertion reachable from this chunk: `domcreate_launch_dm:1886-1887` double-completion triggers `assert(!ao->complete)` in `STATE_AO_GC` (`libxl_event.c:2060`) or `libxl__ao_complete` (`libxl_event.c:2069`).
- Leads produced: `X44-0216-05`.

### i. Uninitialized data copied to a guest
- Checked all writes visible to guests or xenstore (`domcreate_stream_done:1648-1696`, `domcreate_rebuild_done:1736`, `domcreate_launch_dm:1828-1915`, `domain_soft_reset_cb:2242`). All xenstore values are explicitly formatted strings; no uninitialized stack/heap padding is copied to a guest.
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs
- Checked domain-type branching across `domcreate_bootloader_done` (`1526`), `domcreate_stream_done` (`1648-1709`), `domcreate_launch_dm` (`1864-1933`), `domain_soft_reset_cb` (`2249`), `libxl_domain_create_restore` (`2465`), and `libxl_domain_soft_reset` (`2480`).
- `libxl_domain_create_restore:2465` sets `d_config->b_info.u.hvm.pirq` unconditionally without checking `b_info.type == LIBXL_DOMAIN_TYPE_HVM`; verified in `libxl_types.idl:714-753` that `u.hvm.pirq` lies beyond the end of `u.pv` and `u.pvh` (in union padding) and `libxl_domain_create_restore` is unused under Qubes defaults.
- `libxl_domain_soft_reset:2480` restricts soft reset to `LIBXL_DOMAIN_TYPE_HVM`, which under Qubes defaults uses Linux stubdomains (`0610-libxl-Properly-suspend-stubdomains.patch`), causing `libxl__domain_suspend_device_model` to skip `libxl__qmp_suspend_save` and deterministically trigger `domain_soft_reset_cb:2253` `rename()` failure into `X44-0216-01` and `X44-0216-02`.
- Leads produced: `X44-0216-01`, `X44-0216-02`.

### k. XSM checks
- Checked `domcreate_complete:2104-2105`: `xc_flask_relabel_domain` runs only if `d_config->b_info.exec_ssidref != 0` (unused with XSM off under Qubes defaults).
- Checked `domcreate_launch_dm:1767-1824,1885` and `libxl__add_dtdevs:1953`: domctl calls made by trusted dom0 toolstack from dom0 `d_config`.
- Leads produced: none.

### l. Chunk XSA history (`xsa-history.tsv`)
- Inspected the six XSA entries for `tools/libs/light/libxl_create.c` from `xsa-history.tsv`:
  - `XSA-46` (`545607eb3cfe`): guest IRQ handling (`domcreate_launch_dm:1784-1796` checks `irq >= 0` and maps IRQs from dom0 `d_config`).
  - `XSA-160` (`40412e3c9972`): bootloader virtual memory leak on PV build failure (`domcreate_stream_done:1706-1709` and `domcreate_complete:2102` -> `libxl__domain_build_state_dispose:1019-1020` unmap `pv_kernel` and `pv_ramdisk`). Checked for analogous resource cleanup omissions in domain creation/soft-reset error paths -> found `guest_config_saved` leak (`X44-0216-03`) and uninitialized `dm_monitor_fd` `close(0)` (`X44-0216-01`).
  - `XSA-175` (`811b188addb9`): recording backend/frontend paths in `/libxl/$DOMID` (dom0-only `noperm` tree); checked xenstore paths in `libxl_create.c:1467-2492` (`console/tty`, `store/ring-ref`, `console/ring-ref` are `roperm`/`ro_front`; `device-model/<domid>/physmap` is stubdom-writable and reaches `do_domain_soft_reset:2347` -> `X44-0216-03`).
  - `XSA-368` (`b0d7739f10dc`, commit not present by that hash in `QubesOS/xen` dev-qubes history; XSA-368 addressed QEMU/libxl device-model cleanup/startup races): checked async DM spawn error cleanup in `domcreate_launch_dm:1875-1892` -> found `X44-0216-05`.
  - `XSA-409` (`156a239ea288`): per-arch extra default paging memory (earlier in `libxl_create.c`, outside lines 1467-2492).
  - `XSA-443` (`1f762642d2ca`): bootloader restricted mode (`domcreate_bootloader_done:1494` forwards `bl->cmdline`; Qubes defaults do not run a dom0 bootloader).
- Leads produced: `X44-0216-01`, `X44-0216-03`, `X44-0216-05`.
