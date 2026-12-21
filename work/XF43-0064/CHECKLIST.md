# Bug-Class Checklist — Chunk X43-0064 (`r43`, `tools/libs/light/libxl_create.c:1489-2514`)

## Reachability Note Check (`scope.tsv`)

`scope.tsv` assigns `tools/libs/light/libxl_create.c` class `G` with the note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies."*

- **Confirmed accurate:** Class `G` is right for this chunk. Under Qubes OS 4.3 defaults, any HVM qube (`sys-net`, `sys-usb`, standalone HVMs) reaches `libxl_domain_soft_reset` (`:2493`) -> `do_domain_soft_reset` (`:2292`) -> `soft_reset_dm_suspended` (`:2391`) -> `domain_soft_reset_cb` (`:2249`) -> `domcreate_complete` (`:2114`) -> `domain_create_cb` (`:2417`) by issuing `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` (handled unconditionally by `virtxend`). A compromised stub domain controls `/local/domain/<dm_domid>/device-model/<domid>/physmap` read by `do_domain_soft_reset:2369` (`libxl__save_emulator_xenstore_data`) and influences DM start/suspend/destroy callbacks (`:2009`, `:2391`, `:2249`). Driver-domain backends (`sys-net`, `sys-usb`) influence async `multidev` and destroy callbacks (`:1772`, `:2031`, `:2165`).
- **Imprecise for lines 1489-2514:** The xenstore paths directly read or watched in this chunk under `/local/domain/<domid>/` (`store/ring-ref` at `:2340`, `console/ring-ref` at `:2349`, `console/tty` at `:2064,:2073,:2358`) are **not** guest-writable: `/local/domain/<domid>` has `roperm` (`libxl_create.c:881-893`) and `console/{tty,ring-ref}` are created in `ro_front` (`libxl_console.c:337-347`). Guest-writable `/local/domain/<domid>/device/suspend/event-channel` (`rwperm`, `libxl_create.c:920-922`) is read only indirectly via `do_domain_soft_reset:2379` -> `libxl__domain_suspend_init`. No QMP replies are parsed directly in this chunk. Five restore/COLO functions (`libxl__colo_restore_setup_done`, `libxl__srm_callout_callback_static_data_done`, `libxl__srm_callout_callback_restore_results`, `set_disk_colo_restore`, `libxl_domain_create_restore`) are dom0-only migration/restore paths unused under Qubes defaults.

## Per-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `vments` allocations in `domcreate_stream_done` (`:1672-1704`: HVM 7 slots / 6 entries + NULL; PV 11 slots / max 10 entries + NULL; PVH 3 slots / 2 entries + NULL). All exact.
- Checked device iteration loops in `domcreate_launch_dm` (`:1789` `num_ioports`, `:1806` `num_irqs`, `:1820` `num_iomem`, `:1850` `num_channels`, `:1863` `num_pvcallsifs`, `:1867` `num_virtios`, `:1871` `num_vkbs`, `:1922` `num_vfbs`), `libxl__add_dtdevs` (`:1971` `num_dtdevs`, always 0 on x86), `set_disk_colo_restore` (`:2445`), and `unset_disk_colo_restore` (`:2453`). All bounds come from dom0 `d_config`. `io->first + io->number - 1` (`:1793,:1800`) and `io->start + io->number - 1` (`:1824,:1831,:1842`) only format debug/error logs from dom0 config.
- Checked `device_type_tbl[dcs->device_type_idx]` in `domcreate_attach_devices` (`:2044,:2049`): `device_type_idx` starts at `-1` (`:2022`) with `ret == 0`, increments before indexing, and stops at the NULL sentinel (`:2006`).
- Checked `atol()` conversions in `do_domain_soft_reset` (`:2346` `store_mfn`, `:2355` `console_mfn`): both nodes are dom0-owned `roperm`.
- Checked `int guest_domid` vs `uint32_t domid` at `domcreate_complete:2153` (`dcs->guest_domid > 0`): `INVALID_DOMID` (`~0U`, `-1` as `int`) and `0` both evaluate false; valid guest domids (`1..0x7fef`) evaluate true.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Userspace dom0 toolstack (`libxl`); hypervisor speculation helpers do not apply. Checked all array indexing (`device_type_tbl` at `:2044,:2049`, `vments` at `:1672-1704`, `d_config` device arrays at `:1789-1925`, `:1971`, `:2445`, `:2453`): no guest-controlled array indices.
- Leads produced: none.

### c. Guest memory read twice (double fetch), `copy_from_guest` / `copy_to_guest`, unchecked handles
- Hypervisor guest-handle copy macros do not apply in userspace `libxl`.
- Checked xenstore reads for TOCTOU / double reads: `console_xswait_callback` (`:2102`) tests `p && p[0] != '\0'` once on dom0-owned `ro_front` `console/tty`; `do_domain_soft_reset` (`:2339-2364`) reads `roperm` `store/ring-ref`, `console/ring-ref`, and `console/tty` once. `do_domain_soft_reset:2369` calls `libxl__save_emulator_xenstore_data` (`libxl_dom_save.c:341-363`), which lists and reads stubdom-writable `physmap` entries without a transaction; a missing subkey returns `ERROR_FAIL` and enters the leaked error path in `do_domain_soft_reset:2371-2373,2388`.
- Leads produced: `X43-0064-03` (indirect via `physmap` read failure path).

### d. Locking, RCU, races with domain teardown, and use after free
- Checked userdata file lock in `domcreate_complete` (`:2137-2147`): `libxl__lock_domain_userdata` is NULL-checked (`:2138`) and paired with `libxl__unlock_file(lock)` (`:2146`) on every success branch; CTX lock is held across `AO` / `EGC` callbacks.
- Checked stack/heap object lifetimes across async boundaries:
  - `do_domain_soft_reset:2307,2328` stores the address of stack-local `uint32_t domid_out` in `cdcs->domid_out` before returning `AO_INPROGRESS` (`:2385`), and `domain_create_cb:2425` dereferences `*cdcs->domid_out = domid` asynchronously (`X43-0064-04`).
  - Dom0-only async overlap bug noted (not guest/stubdom/driver-domain triggerable): in `domcreate_launch_dm:1898-1909`, `libxl__spawn_stub_dm` / `libxl__spawn_local_dm` starts async DM spawn before `libxl__grant_vga_iomem_permission`; if the latter fails (`gfx_passthru` enabled with VGA/IGD passthrough), `goto error_out` calls `domcreate_complete` while `dcs->sdss` is still active (or a second time if `libxl__spawn_stub_dm` already failed synchronously).
  - Checked `soft_reset_dm_suspended:2408` calling `xs_release_domain` before `libxl__domain_destroy` destroys the stubdom (known `xenstored` talloc-reference ordering interaction tracked outside this file, compounded by `X43-0064-02` ignoring `rc`).
- Leads produced: `X43-0064-04`.

### e. Reference counts, FD/memory/resource leaks on error paths
- Checked every allocation, file mapping, FD, and event channel across all 23 functions:
  - `do_domain_soft_reset:2310` zero-allocates `srs` without calling `libxl__domain_build_state_init`, leaving `build_state.dm_monitor_fd == 0`. Every error in `domain_soft_reset_cb` (`:2258,:2266,:2276` -> `:2286`) enters `domcreate_complete:2124` -> `libxl__domain_build_state_dispose:1043-1046` and executes `close(0)` (`X43-0064-01`).
  - `do_domain_soft_reset:2318-2320` deep-copies `d_config` into `srs->cdcs.dcs.guest_config_saved` (`NOGC` heap allocations), but all six early `goto out` exits (`:2336,:2344,:2353,:2362,:2373,:2381` -> `:2388`) return `AO_CREATE_FAIL(rc)` without calling `libxl_domain_config_dispose` (`X43-0064-03`). Same missing dispose noted on dom0-only unused restore path `do_domain_create:2211,2219,2245`.
  - `do_domain_soft_reset:2379` calls `libxl__domain_suspend_init` (opening `guest_evtchn.port` and `guest_evtchn_lockfd` for guest and Linux stubdom `dm_dsps`), but `soft_reset_dm_suspended:2400` calls only `libxl__domain_suspend_dispose` without calling `xc_suspend_evtchn_release`, leaking the lockfile FD and Xen event-channel binding on every HVM soft reset (`X43-0064-05`).
  - Checked `libxl__file_reference_unmap` calls (`domcreate_stream_done:1729-1730`, `domcreate_complete:2124`) and stack device structs in `domcreate_launch_dm` (`:1851-1860,:1881-1883,:1892-1895,:1928-1937`): all properly disposed.
- Leads produced: `X43-0064-01`, `X43-0064-03`, `X43-0064-05`.

### f. Error paths that leave state half-updated
- `soft_reset_dm_suspended:2391-2415` ignores `int rc` from `libxl__domain_suspend_device_model`, proceeding to `xs_release_domain` (`:2408`) and `libxl__domain_destroy` (`:2414`) even when DM suspend failed (`X43-0064-02`).
- `domain_soft_reset_cb:2258-2261` jumps to `error:` (`:2286`) before assigning `cdcs->dcs.guest_domid = dds->domid` (`:2263`), leaving `guest_domid == 0` in `domcreate_complete:2153` (recorded alongside `X43-0064-01`).
- Dom0-only issues noted (not attacker-triggerable):
  - `domcreate_launch_dm:1898-1909` calls `goto error_out` after spawning async DM if `libxl__grant_vga_iomem_permission` fails (`gfx_passthru` only); also unchecked returns at `:1758`, `:1859`, `:1864`, `:1868`, `:1882`, `:1894`, `:1923`, `:1930`, `:1936`.
  - `domcreate_complete:2129-2161` does not recompute `retain_domain` if userdata lock or `libxl__set_domain_configuration` fails (`:2139,:2145`), returning non-zero `rc` without destroying the domain.
  - `domcreate_bootloader_done:1566-1582` has no `default:` branch in `switch (checkpointed_stream)` on dom0 restore.
  - `libxl__add_dtdevs:1975-1983` and `domain_soft_reset_cb:2275-2286` propagate raw `-1` as libxl `rc` (still non-zero).
- Leads produced: `X43-0064-01`, `X43-0064-02`.

### g. Hypercall continuations and preemption
- Userspace `libxl` (no hypercall continuations). Checked event-loop boundedness: `console_xswait` has timeout `LIBXL_INIT_TIMEOUT * 1000` (`:2074`), `domcreate_attach_devices` recursion is capped at 11 `device_type_tbl` entries (`:1994-2007`), and `libxl__multidev` / `libxl__spawn_*` use bounded async timeouts.
- Leads produced: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all `assert()` and `abort()` statements in the chunk: `domcreate_rebuild_done:1768` (`assert(ret)` after `if (ret)` setting `ERROR_FAIL`), `domcreate_launch_dm:1947` (`assert(!dcs->sdss.dm.guest_domid)`), `domcreate_launch_dm:1956` (`abort()` unreachable after exhaustive `switch` with `default`), `domcreate_launch_dm:1959` (`assert(ret)`), `domcreate_devmodel_started:2027` (`assert(ret)`), `domcreate_attach_devices:2086` (`assert(ret)`). None are guest-triggerable.
- Leads produced: none.

### i. Data copied to a guest that wasn't fully initialised
- Checked all xenstore writes initiated in this chunk (`domcreate_stream_done:1670-1718`, `domcreate_rebuild_done:1758`, `domain_soft_reset_cb:2264`): only initialized strings are written; no uninitialized struct padding or stack bytes are exposed.
- Leads produced: none.

### j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- No 32-bit compat translation in this chunk.
- Checked domain-type divergence across `domcreate_bootloader_done:1548`, `domcreate_stream_done:1670-1708`, `domcreate_launch_dm:1877,1886-1955`, `domain_soft_reset_cb:2271`, and `libxl_domain_soft_reset:2502`: soft reset is explicitly restricted to `LIBXL_DOMAIN_TYPE_HVM` (`:2502`), so Qubes PVH AppVMs are excluded while Qubes HVM qubes (`sys-net`, `sys-usb`, standalone HVMs) enter the buggy soft-reset path (`X43-0064-01..05`).
- Leads produced: `X43-0064-01`, `X43-0064-02`, `X43-0064-03`, `X43-0064-04`, `X43-0064-05` (HVM-only path).

### k. XSM
- XSM is disabled under Qubes defaults (`dummy.h`), and this chunk runs in dom0 (`virtxend`/`xl`). Checked `domcreate_complete:2126-2127` (`xc_flask_relabel_domain` gated on dom0 `exec_ssidref`). No missing XSM checks.
- Leads produced: none.

### l. Chunk's own XSA history (`xsa-history.tsv`)
- `XSA-46` (`545607eb3cfe`): IRQ permission/mapping in `domcreate_launch_dm:1806-1818` (`irq >= 0`, `libxl__arch_domain_map_irq` error check) — intact.
- `XSA-160` (`40412e3c9972`): `pv_kernel`/`pv_ramdisk` mmap leak on PV build failure — handled via `libxl__domain_build_state_dispose` in `domcreate_complete:2124` and `domcreate_stream_done:1729-1730`; checking the same cleanup pattern surfaced `X43-0064-01` (uninitialized `dm_monitor_fd` passed into `libxl__domain_build_state_dispose`) and `X43-0064-03` (`guest_config_saved` leaked on `do_domain_soft_reset` error exits).
- `XSA-175` (`811b188addb9`): `/libxl/$DOMID` trusted metadata vs guest-writable frontend paths — no function in this chunk trusts guest-writable `/local/domain/$DOMID/device` pointers.
- `XSA-368` (`b0d7739f10dc` / upstream `dae3c3e8b257`, *"libxl: Fix domain soft reset state handling"*): fixed uninitialized `dsps` in `do_domain_soft_reset` and added `libxl__domain_suspend_dispose` in `soft_reset_dm_suspended`, **but left the same class of incomplete soft-reset state initialization/disposal bugs behind**: missing `libxl__domain_build_state_init` (`X43-0064-01`), missing `xc_suspend_evtchn_release` (`X43-0064-05`), ignored `rc` in `soft_reset_dm_suspended` (`X43-0064-02`), leaked `guest_config_saved` (`X43-0064-03`), and stack-local `&domid_out` (`X43-0064-04`).
- `XSA-409` (`156a239ea288`, ARM paging memory) and `XSA-443` (`1f762642d2ca`, restricted bootloader): outside this chunk's line range; `domcreate_bootloader_done` only forwards bootloader outputs and Qubes does not use dom0 `pygrub`.
- Leads produced: `X43-0064-01`, `X43-0064-02`, `X43-0064-03`, `X43-0064-04`, `X43-0064-05`.
