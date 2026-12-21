# Findings — Chunk X44-0216 (`tools/libs/light/libxl_create.c:1467-2492`, tree `r44`)

## LEAD X44-0216-01 | tools/libs/light/libxl_create.c:2264 | HVM soft-reset error path calls domcreate_complete before build_state_init, closing fd 0 in libvirtd

- **Path from attacker to line:**
  1. Unprivileged HVM guest kernel (for example `sys-net`, `sys-usb`, or any HVM qube) invokes `HYPERVISOR_sched_op(SCHEDOP_shutdown, SHUTDOWN_soft_reset)` (`reason = 5`), or a compromised stubdomain invokes remote shutdown with reason `5`.
  2. Xen transitions the domain into `SHUTDOWN_soft_reset` and notifies dom0 via `@releaseDomain`.
  3. Dom0 `libvirtd` (`libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64`, `libxlDomainShutdownThread`, verified at offsets `0x1454b`, `0x14698`, `0x14708` of `/usr/lib64/libvirt/connection-driver/libvirt_driver_libxl.so`) matches `LIBXL_SHUTDOWN_REASON_SOFT_RESET` (5) and unconditionally calls `libxl_domain_soft_reset(ctx, &d_config, domid, NULL, NULL)` (`tools/libs/light/libxl_create.c:2471`).
  4. `libxl_domain_soft_reset` (`libxl_create.c:2480-2483`) confirms `info->type == LIBXL_DOMAIN_TYPE_HVM` and calls `do_domain_soft_reset` (`libxl_create.c:2270`).
  5. `do_domain_soft_reset` allocates `srs` zero-filled via `GCNEW(srs)` (`libxl_create.c:2288`) without calling `libxl__domain_build_state_init(&dcs->build_state)`, so `srs->cdcs.dcs.build_state.dm_monitor_fd` remains `0` (not `-1`). It calls `libxl__domain_suspend_init` (`libxl_create.c:2357`) and `libxl__domain_suspend_device_model` (`libxl_create.c:2361`).
  6. Under Qubes OS defaults, HVM qubes run a Linux stubdomain, so `libxl__domain_suspend_init` (`libxl_dom_suspend.c:84-113`, added by Qubes patch `0610-libxl-Properly-suspend-stubdomains.patch`) attaches `dsps->dm_dsps`, and `libxl__domain_suspend_device_model` (`libxl_dom_suspend.c:168-176`) suspends the stubdomain directly without calling `libxl__qmp_suspend_save` and without creating `/var/lib/xen/qemu-save.<domid>`.
  7. `domain_suspend_device_model_domain_callback` (`libxl_dom_suspend.c:138-155`) calls `soft_reset_dm_suspended` (`libxl_create.c:2369`), which ignores `rc` and calls `libxl__domain_destroy(egc, &srs->dds)` (`libxl_create.c:2392`) with callback `domain_soft_reset_cb` (`libxl_create.c:2227`).
  8. `domain_soft_reset_cb` (`libxl_create.c:2249-2258`) runs `rename("/var/lib/xen/qemu-save.<domid>", "/var/lib/xen/qemu-resume.<domid>")`, which fails (`-1`, `ENOENT`), jumps to `error:` (`libxl_create.c:2256`), and calls `domcreate_complete(egc, &cdcs->dcs, rc)` (`libxl_create.c:2264`) **before** `initiate_domain_create` (`libxl_create.c:2260`, which first calls `libxl__domain_build_state_init` at `libxl_create.c:1379`).
  9. `domcreate_complete` (`libxl_create.c:2102`) calls `libxl__domain_build_state_dispose(&dcs->build_state)` (`libxl_create.c:1017-1025`), which sees `state->dm_monitor_fd >= 0` (`0 >= 0`) and executes `close(0)`.

- **What the attacker controls and what goes wrong:**
  The HVM guest controls the `SHUTDOWN_soft_reset` hypercall trigger (and any compromised stubdomain can also cause `libxl__domain_destroy` or suspend failure). `do_domain_soft_reset` never initializes `dcs->build_state.dm_monitor_fd` to `-1`, while `domain_soft_reset_cb` jumps to `domcreate_complete` on error before `initiate_domain_create` runs:

  ```c
  /* tools/libs/light/libxl_create.c:1012-1025 */
  void libxl__domain_build_state_init(libxl__domain_build_state *state)
  {
      state->dm_monitor_fd = -1;
  }

  void libxl__domain_build_state_dispose(libxl__domain_build_state *state)
  {
      libxl__file_reference_unmap(&state->pv_kernel);
      libxl__file_reference_unmap(&state->pv_ramdisk);
      if (state->dm_monitor_fd >= 0) {
          close(state->dm_monitor_fd);
          state->dm_monitor_fd = -1;
      }
  }
  ```

  ```c
  /* tools/libs/light/libxl_create.c:2236-2265 */
      if (rc) {
          LOGD(ERROR, dds->domid, "destruction of domain failed.");
          goto error;
      }

      cdcs->dcs.guest_domid = dds->domid;
      ...
      if (cdcs->dcs.guest_config->b_info.type == LIBXL_DOMAIN_TYPE_HVM) {
          savefile = GCSPRINTF(LIBXL_DEVICE_MODEL_SAVE_FILE".%d", dds->domid);
          restorefile = GCSPRINTF(LIBXL_DEVICE_MODEL_RESTORE_FILE".%d",
                                  dds->domid);
          rc = rename(savefile, restorefile);
          if (rc) {
              LOGD(ERROR, dds->domid, "failed to rename dm save file.");
              goto error;
          }
      }

      initiate_domain_create(egc, &cdcs->dcs);
      return;

  error:
      domcreate_complete(egc, &cdcs->dcs, rc);
  ```

  Consequences:
  - `shown`: `domcreate_complete` (`libxl_create.c:2102`) invokes `libxl__domain_build_state_dispose` with `state->dm_monitor_fd == 0`, calling `close(0)` in the dom0 toolstack (`libvirtd`).
  - `shown`: On the `rc != 0` branch at `libxl_create.c:2236-2239`, `cdcs->dcs.guest_domid` is still `0` when `domcreate_complete` runs, so `if (dcs->guest_domid > 0)` (`libxl_create.c:2131`) is false and `domcreate_complete` skips destroying the partially-reset domain in addition to calling `close(0)`.
  - `inferred`: The first HVM soft-reset closes daemon fd `0` (`/dev/null`) in `libvirtd`; Linux then allocates fd `0` to the next socket, pipe, eventfd, xenstore/libxc fd, or lockfile opened by `libvirtd`, and a subsequent HVM soft-reset closes that live fd `0` out from under another `libvirtd` thread, causing fd confusion, broken `qubesd`/client IPC, dropped locks, or dom0 `libvirtd` DoS.

- **Preconditions under Qubes defaults:**
  - Any HVM qube running with Qubes's default Linux stubdomain (including `sys-net`, `sys-usb`, and any HVM AppVM/StandaloneVM).
  - XSM is off (Qubes default); no extra permissions beyond ring-0 guest execution (or compromised stubdomain).
  - Could not establish without a live run which specific fd `libvirtd` opens next into slot `0` after the first `close(0)` under Qubes workload timing.

- **Decisive observation for a lab test:**
  Observe `/proc/$(pidof libvirtd)/fd/0` (or `strace -e trace=close` on `libvirtd`) in dom0 before and after an HVM qube triggers `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`. Expected pre-fix observation: `close(0) = 0` executes inside `libvirtd` when `domain_soft_reset_cb` logs `failed to rename dm save file`, leaving fd `0` closed (and later reused by a newly opened socket/file which a second soft-reset closes).

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): `tools/libs/light/libxl_create.c:2193-2333` has identical code (`GCNEW(srs)` at line 2254 without `libxl__domain_build_state_init`, `domcreate_complete` at line 2230); `git log -L` shows last change to `do_domain_soft_reset` was `1e454c2b5b` (`libxl: fix guest kexec - skip cpuid policy`), not fixed.
  - `xsa-history.tsv`: none of `XSA-46, XSA-160, XSA-175, XSA-368, XSA-409, XSA-443` touch soft-reset `dm_monitor_fd`.
  - Tracker grep (`/srv/qubes-lab/tracker`): earlier lanes (`DOCS-ADV-02-2-A2`, `XEN-QI-PLAN-20261221/FACTS-3.md`, `XF44-0002`) noted that Qubes HVM+stubdom guests reach `domain_soft_reset_cb` and fail `rename()` with `ENOENT` (preventing `xenstored` `XS_INTRODUCE`), but no entry in the tracker mentions `dm_monitor_fd`, uninitialized `build_state`, or `close(0)` in `libvirtd`.

- **Other tree (`r43`):**
  Present identically in `r43` at `tools/libs/light/libxl_create.c:2249-2287` (`domain_soft_reset_cb`, `domcreate_complete` at `2286`) and `2292-2389` (`do_domain_soft_reset`). Chunk `r43:1489-2514` is byte-for-byte identical to `r44:1467-2492`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_create.c:domain_soft_reset_cb` and `do_domain_soft_reset`: top libxl hits are `do_domain_soft_reset`, `libxl_domain_soft_reset`, `domain_soft_reset_cb`, `soft_reset_dm_suspended`, `domain_create_cb`, `do_domain_create`, `domcreate_complete`. Checked `do_domain_create`: only enters `domcreate_complete` after `initiate_domain_create:1379` runs `libxl__domain_build_state_init`, so not affected.
  - `xenidx.py query --tree r44 "dispose closes file descriptor zero when state was zero-allocated without init"` plus grep of all `libxl__domain_build_state_init` / `libxl__domain_build_state_dispose` / `dm_monitor_fd` sites: checked `libxl_dm.c:2060,2623` (`libxl__spawn_stub_dm` calls `libxl__domain_build_state_init(stubdom_state)` at entry before any error path), `libxl_domain.c:1387` (`libxl__domid_history_dispose` checks `FILE *` non-NULL), `libxl_qmp.c:1970` (`libxl__ev_qmp_dispose` uses `libxl__carefd_close`), and `libxl_aoutils.c:400` (`openpty_cleanup` uses `libxl__carefd_close`). None share the raw-fd-zero bug.

- **Optional features / modes / parameters:**
  - HVM virtualization mode: Qubes default for PCI-passthrough qubes (`sys-net`, `sys-usb`) and HVM templates/standalones (set in `qubes-core-admin`, guest cannot change).
  - `device_model_stubdomain` + Linux stubdomain: Qubes default for all HVM qubes (`qubes-core-libvirt` patches `0003`/`0008`, `qubes-core-admin` `templates/libvirt/xen.xml`, guest cannot change).
  - `on_reboot`: Qubes default is `<on_reboot>preserve</on_reboot>` (`qubes-core-admin/templates/libvirt/xen.xml:114`), which `libvirtd` ignores for `LIBXL_SHUTDOWN_REASON_SOFT_RESET` (verified in `libvirt_driver_libxl.so:0x1454b-0x14708`; guest triggers reason `5` directly).

- **Ratings:**
  - `defect: high` — missing `libxl__domain_build_state_init` before `domcreate_complete` deterministically calls `close(0)` on an arbitrary live file descriptor in the dom0 daemon process.
  - `trigger under Qubes defaults: high` — any unprivileged HVM qube kernel (including default `sys-net` and `sys-usb`) reaches the exact failing `rename()` -> `domcreate_complete` -> `close(0)` path with a single `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` hypercall.

---

## LEAD X44-0216-02 | tools/libs/light/libxl_create.c:2369 | soft_reset_dm_suspended ignores device-model suspend rc and continues destructive soft-reset

- **Path from attacker to line:**
  1. Unprivileged HVM guest kernel triggers `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` (reason 5), causing Qubes's `libvirtd` (`libvirt_driver_libxl.so:0x1454b,0x14708`) to call `libxl_domain_soft_reset` (`libxl_create.c:2471`) -> `do_domain_soft_reset` (`libxl_create.c:2270`).
  2. `do_domain_soft_reset` (`libxl_create.c:2360-2361`) registers `soft_reset_dm_suspended` as `dss->dsps.callback_device_model_done` and calls `libxl__domain_suspend_device_model` (`libxl_dom_suspend.c:160`).
  3. On a Qubes HVM qube, `libxl__domain_suspend_device_model` (`libxl_dom_suspend.c:170-176`) invokes `domain_suspend_callback_common(egc, dm_dsps)` to suspend the Linux stubdomain; on completion or failure/timeout, `domain_suspend_device_model_domain_callback` (`libxl_dom_suspend.c:138-155`) calls `soft_reset_dm_suspended(egc, dsps, rc)` (`libxl_create.c:2369`).

- **What the attacker controls and what goes wrong:**
  A compromised stubdomain controls whether `domain_suspend_callback_common` succeeds, fails, or times out (setting `rc != 0`). `soft_reset_dm_suspended` never checks `rc`:

  ```c
  /* tools/libs/light/libxl_create.c:2369-2393 */
  static void soft_reset_dm_suspended(libxl__egc *egc,
                                      libxl__domain_suspend_state *dsps,
                                      int rc)
  {
      STATE_AO_GC(dsps->ao);
      libxl__domain_soft_reset_state *srs =
          CONTAINER_OF(dsps, *srs, dss.dsps);
      libxl__app_domain_create_state *cdcs = &srs->cdcs;

      libxl__domain_suspend_dispose(gc, dsps);
      ...
      xs_release_domain(CTX->xsh, cdcs->dcs.domid);

      srs->dds.ao = ao;
      srs->dds.domid = cdcs->dcs.domid;
      srs->dds.callback = domain_soft_reset_cb;
      srs->dds.soft_reset = true;
      libxl__domain_destroy(egc, &srs->dds);
  }
  ```

  Consequences:
  - `shown`: Even when device-model/stubdomain suspend fails (`rc != 0`), `soft_reset_dm_suspended` proceeds to `xs_release_domain` (`2386`) and `libxl__domain_destroy(soft_reset=true)` (`2392`), invoking `domain_soft_reset_cb` (`2227`) instead of aborting.
  - `shown`: Inside `domain_soft_reset_cb`, line `2242` calls `libxl__restore_emulator_xenstore_data(&cdcs->dcs, srs->toolstack_buf, srs->toolstack_len)` after `srs->dds` has destroyed the stubdomain, so `libxl_get_stubdom_id` (`libxl_dom_save.c:373`) returns `0` and writes stubdomain-controlled `physmap/*` nodes into `/local/domain/0/device-model/<domid>/physmap/...` before line `2253` `rename()` fails (into `X44-0216-01`'s `close(0)`).
  - `inferred`: In a non-stubdom HVM setup where a stale `/var/lib/xen/qemu-save.<domid>` file exists from an earlier aborted save, ignoring a failed DM suspend `rc` causes `domain_soft_reset_cb:2253` to rename and restore the stale device-model state file.

- **Preconditions under Qubes defaults:**
  - Any HVM qube (with default Linux stubdomain); a compromised stubdomain can force non-zero `rc` by ignoring/rejecting suspend, and even an uncompromised Qubes Linux stubdomain produces no `qemu-save.<domid>`.
  - XSM is off (Qubes default).

- **Decisive observation for a lab test:**
  Have an HVM stubdomain refuse/fail suspend while its HVM guest issues `SHUTDOWN_soft_reset`; observe libxl logging `failed to suspend device model (stubdom id ...), rc=...` from `libxl_dom_suspend.c:148-149`, followed immediately by `soft_reset_dm_suspended` calling `xs_release_domain`, `libxl__domain_destroy(soft_reset=true)`, and `domain_soft_reset_cb` (`failed to rename dm save file`) instead of aborting soft-reset cleanly.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical at `tools/libs/light/libxl_create.c:2335-2359` (`rc` unused).
  - `xsa-history.tsv`: no XSA covers `soft_reset_dm_suspended`.
  - Tracker grep (`/srv/qubes-lab/tracker`): `soft_reset_dm_suspended` is cited only as the caller of `xs_release_domain` in the C `xenstored` soft-reset investigation (`H1-xenstored`, `DOCS-ADV-02-2-A2`, `XV-006`); the ignored `rc` parameter defect is not reported.

- **Other tree (`r43`):**
  Present identically in `r43` at `tools/libs/light/libxl_create.c:2391-2415`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_create.c:soft_reset_dm_suspended`: top hits are `do_domain_soft_reset`, `domain_soft_reset_cb`, `libxl_domain_soft_reset`, `libxl__domain_suspend`, `libxl__domain_resume`, `libxl__domain_suspend_init`, `domain_suspend_cb`. Checked `libxl_domain.c:493` (`domain_suspend_cb` propagates `rc` to `libxl__ao_complete`), no ignored `rc`.
  - `xenidx.py query --tree r44 "callback ignores error return code and destroys or continues operation"`: checked `libxl_device.c:804` (`libxl__multidev_one_callback` records `rc`), `libxl_device.c:1463` (`devices_remove_callback` checks `rc`), `libxl_qmp.c:1414` (`lock_error_callback` checks `rc`). No equivalent bug in checked hits.

- **Optional features / modes / parameters:**
  - HVM mode and Linux stubdomain: Qubes defaults for HVM qubes (`qubes-core-admin`, `qubes-core-libvirt`); guest cannot change.
  - `LIBXL_SHUTDOWN_REASON_SOFT_RESET` dispatch: unconditional in Qubes's `libvirt_driver_libxl.so` (`0x1454b-0x14708`); guest triggers directly.

- **Ratings:**
  - `defect: medium` — error code from device-model/stubdom suspend is silently discarded, allowing destructive teardown and `domain_soft_reset_cb` to run after suspend failure.
  - `trigger under Qubes defaults: high` — directly reached by any HVM qube triggering `SHUTDOWN_soft_reset`, with `rc` controlled by the stubdomain.

---

## LEAD X44-0216-03 | tools/libs/light/libxl_create.c:2365 | do_domain_soft_reset leaks guest_config_saved on error paths including stubdom-controlled xenstore failure

- **Path from attacker to line:**
  1. Compromised HVM stubdomain (`dm_domid`) owns `/local/domain/<dm_domid>/device-model/<domid>` (`libxl_dm.c:2207-2216`, `XS_PERM_NONE` = owner rw) and creates a child directory `physmap/<entry>` lacking one of `start_addr`, `size`, or `name`.
  2. HVM guest kernel invokes `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` (reason 5), or stubdomain triggers remote shutdown with reason 5.
  3. Dom0 `libvirtd` (`libvirt_driver_libxl.so:0x1454b,0x14708`) calls `libxl_domain_soft_reset` (`libxl_create.c:2471`) -> `do_domain_soft_reset` (`libxl_create.c:2270`).
  4. `do_domain_soft_reset` deep-copies `d_config` onto the process heap via `libxl_domain_config_copy(ctx, &srs->cdcs.dcs.guest_config_saved, d_config)` (`libxl_create.c:2296-2298`).
  5. At `libxl_create.c:2347-2352`, `libxl__save_emulator_xenstore_data(dss, &srs->toolstack_buf, &srs->toolstack_len)` (`libxl_dom_save.c:186-234`) reads `physmap/<entry>/{start_addr,size,name}`, encounters `!val` (`libxl_dom_save.c:218`), and returns `ERROR_FAIL`.
  6. `do_domain_soft_reset` jumps to `out:` (`libxl_create.c:2351 -> 2365`) and executes `return AO_CREATE_FAIL(rc);` (`libxl_create.c:2366`) without calling `libxl_domain_config_dispose(&srs->cdcs.dcs.guest_config_saved)`.

- **What the attacker controls and what goes wrong:**
  The stubdomain controls the contents of `/local/domain/<dm_domid>/device-model/<domid>/physmap`, allowing it to deterministically force `libxl__save_emulator_xenstore_data` to return `ERROR_FAIL`:

  ```c
  /* tools/libs/light/libxl_create.c:2296-2298 */
      libxl_domain_config_init(&srs->cdcs.dcs.guest_config_saved);
      libxl_domain_config_copy(ctx, &srs->cdcs.dcs.guest_config_saved,
                               d_config);
  ...
  /* tools/libs/light/libxl_create.c:2347-2367 */
      rc = libxl__save_emulator_xenstore_data(dss, &srs->toolstack_buf,
                                              &srs->toolstack_len);
      if (rc) {
          LOGD(ERROR, domid, "failed to save toolstack record.");
          goto out;
      }
  ...
   out:
      return AO_CREATE_FAIL(rc);
  }
  ```

  Consequences:
  - `shown`: `AO_CREATE_FAIL(rc)` frees the `ao` and its `gc` allocations (including `srs` itself), but never invokes `libxl_domain_config_dispose(&srs->cdcs.dcs.guest_config_saved)`, permanently leaking every heap-allocated member of `guest_config_saved` (copied with `ctx` / `malloc`, not `gc`) inside `libvirtd` on any of the six `goto out` paths (`2314, 2322, 2331, 2340, 2351, 2359`).
  - `inferred`: Repeated restart + soft-reset cycles by a compromised HVM stubdomain accumulate unfreed `libxl_domain_config` heap allocations in long-running dom0 `libvirtd` (small per-cycle leak; `libvirtd` destroys the domain after each failed soft-reset at `0x148c7`, so accumulation requires domain restarts).

- **Preconditions under Qubes defaults:**
  - HVM qube with a compromised Linux stubdomain (such as `sys-net`, `sys-usb`, or any HVM qube).
  - XSM is off (Qubes default).

- **Decisive observation for a lab test:**
  Under a leak checker (ASan/LSan or Valgrind) on `libvirtd`/`xl`, create an incomplete `/local/domain/<dm_domid>/device-model/<domid>/physmap/x` node from the stubdomain and trigger `SHUTDOWN_soft_reset`; observe `do_domain_soft_reset` logging `failed to save toolstack record.` and leaking the heap blocks allocated by `libxl_domain_config_copy` at `libxl_create.c:2297`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical at `tools/libs/light/libxl_create.c:2262-2333`.
  - `xsa-history.tsv`: `XSA-160` fixed PV bootloader memory leak, not `guest_config_saved` in `do_domain_soft_reset`.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing report mentions `guest_config_saved` or this leak in `do_domain_soft_reset`.

- **Other tree (`r43`):**
  Present identically in `r43` at `tools/libs/light/libxl_create.c:2318-2389`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_create.c:do_domain_soft_reset` plus grep of all `libxl_domain_config_copy` call sites: found one identical variant in the same chunk at `do_domain_create` (`tools/libs/light/libxl_create.c:2189, 2197, 2222-2223`), where `goto out_err` after `libxl__fd_flags_modify_save` failure returns `AO_CREATE_FAIL(rc)` without disposing `cdcs->dcs.guest_config_saved` (dom0-only restore path, unused under Qubes defaults). No other `libxl_domain_config_copy` callers exist in `tools/libs/light/`.

- **Optional features / modes / parameters:**
  - HVM mode with stubdomain: Qubes default for HVM qubes (`qubes-core-admin`, `qubes-core-libvirt`); guest cannot change.
  - `LIBXL_SHUTDOWN_REASON_SOFT_RESET`: handled unconditionally in Qubes's `libvirt_driver_libxl.so` (`0x1454b-0x14708`); guest/stubdom triggers directly.

- **Ratings:**
  - `defect: medium` — deterministic heap memory leak of a deep-copied `libxl_domain_config` on every error exit of `do_domain_soft_reset` (and `do_domain_create` restore error path).
  - `trigger under Qubes defaults: high` — a compromised HVM stubdomain can deterministically trigger line `2351` on soft-reset (note: per-trigger impact is low because `libvirtd` destroys the VM afterward, limiting leak rate to domain restart frequency).

---

## LEAD X44-0216-04 | tools/libs/light/libxl_create.c:2306 | do_domain_soft_reset stores stack-local &domid_out in async cdcs->domid_out (stack use-after-return)

- **Path from attacker to line:**
  1. Caller invokes public API `libxl_domain_soft_reset(ctx, d_config, domid, ao_how, aop_console_how)` (`libxl_create.c:2471`) with non-NULL `ao_how` (asynchronous mode), typically in response to guest `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`.
  2. `do_domain_soft_reset` (`libxl_create.c:2270`) declares stack-local `uint32_t domid_out;` (`2285`) and stores `cdcs->domid_out = &domid_out;` (`2306`) inside the `gc`-allocated `libxl__domain_soft_reset_state *srs`.
  3. `do_domain_soft_reset` starts async `libxl__domain_suspend_device_model` (`2361`) and returns `AO_INPROGRESS` (`2363`). For `ao_how != NULL`, `libxl__ao_inprogress` returns `0` immediately and `do_domain_soft_reset`'s stack frame is unwound.
  4. When the async soft-reset finishes (or fails via `domain_soft_reset_cb` -> `domcreate_complete`), `domain_create_cb` (`libxl_create.c:2395`) executes `*cdcs->domid_out = domid;` (`libxl_create.c:2403`), writing 4 bytes through the dangling stack pointer.

- **What the attacker controls and what goes wrong:**
  `do_domain_soft_reset` takes the address of a stack variable and stores it in a heap-allocated AO state structure that outlives the function whenever `ao_how != NULL`:

  ```c
  /* tools/libs/light/libxl_create.c:2285, 2306 */
      uint32_t domid_out;
  ...
      cdcs->domid_out = &domid_out;

  /* tools/libs/light/libxl_create.c:2395-2404 */
  static void domain_create_cb(libxl__egc *egc,
                               libxl__domain_create_state *dcs,
                               int rc, uint32_t domid)
  {
      libxl__app_domain_create_state *cdcs = CONTAINER_OF(dcs, *cdcs, dcs);
      int flrc;
      STATE_AO_GC(cdcs->dcs.ao);

      *cdcs->domid_out = domid;
  ```

  Consequences:
  - `shown`: When `libxl_domain_soft_reset` is called asynchronously (`ao_how != NULL`), `domain_create_cb:2403` writes 4 bytes (`domid` or `INVALID_DOMID`) to the freed/reused stack frame of `do_domain_soft_reset` (stack use-after-return / stack corruption in the toolstack process).
  - `inferred`: Overwriting 4 bytes of an active caller's stack frame can corrupt local variables, pointers, or saved state in a daemon using libxl asynchronously.

- **Preconditions under Qubes defaults:**
  - Requires a toolstack caller passing `ao_how != NULL` to `libxl_domain_soft_reset`.
  - Verified in Qubes's shipped `libvirt-daemon-driver-libxl-10.5.0-3.fc41.x86_64` (`libvirt_driver_libxl.so` at `0x146f2-0x14708`) and in `tools/xl/xl_vmcontrol.c:981` that both pass `ao_how = NULL` (synchronous), which keeps `do_domain_soft_reset`'s stack frame live inside `AO_INPROGRESS` until `domain_create_cb` completes. Therefore **not triggered under Qubes OS defaults**.

- **Decisive observation for a lab test:**
  Compile a minimal libxl test caller invoking `libxl_domain_soft_reset(..., &ao_how, NULL)` asynchronously under `-fsanitize=address` with `ASAN_OPTIONS=detect_stack_use_after_return=1`; ASan reports a 4-byte stack-use-after-return write at `libxl_create.c:2403` (`domain_create_cb`) referencing `domid_out` from `do_domain_soft_reset:2285`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical at `tools/libs/light/libxl_create.c:2251, 2272, 2369`.
  - `xsa-history.tsv`: no XSA covers this.
  - Tracker grep (`/srv/qubes-lab/tracker`): no existing report mentions `domid_out` stack UAR.

- **Other tree (`r43`):**
  Present identically in `r43` at `tools/libs/light/libxl_create.c:2307, 2328, 2425`.

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_create.c:do_domain_soft_reset`: checked `do_domain_create` (`2175-2225`), which uses the caller-supplied `uint32_t *domid` parameter (contractually kept alive by async libxl callers), not a stack local.
  - `xenidx.py query --tree r44 "pointer to local stack variable stored in asynchronous operation state"`: checked top libxl hits (`libxl_aoutils.c:614` `libxl__async_exec_inuse`, `libxl_aoutils.c:549` `async_exec_done`); neither stores stack-local addresses in async state.

- **Optional features / modes / parameters:**
  - Asynchronous libxl AO (`ao_how != NULL`): off in Qubes (`libvirt_driver_libxl.so` passes `NULL` at `0x146f5`; guest cannot change).

- **Ratings:**
  - `defect: high` — unambiguous 4-byte stack use-after-return write in libxl's public async API (`libxl_domain_soft_reset`).
  - `trigger under Qubes defaults: low` — Qubes's `libvirtd` passes `ao_how = NULL` (synchronous), keeping the stack frame alive until completion.

---

## LEAD X44-0216-05 | tools/libs/light/libxl_create.c:1885 | domcreate_launch_dm calls domcreate_complete on VGA grant failure after starting async device-model spawn

- **Path from attacker to line:**
  1. Dom0 toolstack (`libvirtd` / `xl`) creates an HVM domain with `gfx_passthru` enabled (`d_config->b_info.u.hvm.gfx_passthru == true`, enabled automatically by Qubes patch `0603` when dom0 assigns Intel IGD `00:02.0` to an HVM qube) via `libxl_domain_create_new` (`libxl_create.c:2435`) -> `do_domain_create` (`2175`) -> `initiate_domain_create` (`1367`) -> `domcreate_bootloader_done` (`1468`) -> `domcreate_rebuild_done` (`1720`) -> `domcreate_launch_dm` (`1750`).
  2. In `domcreate_launch_dm` (`libxl_create.c:1875-1887`), `libxl__spawn_stub_dm(egc, &dcs->sdss)` (`1877`) or `libxl__spawn_local_dm(egc, &dcs->sdss.dm)` (`1879`) is called first, initiating asynchronous device-model/stubdomain spawning whose completion callback is `domcreate_devmodel_started` (or invoking `domcreate_devmodel_started` -> `domcreate_complete` synchronously on immediate failure).
  3. Immediately afterward, `domcreate_launch_dm` calls `ret = libxl__grant_vga_iomem_permission(gc, domid, d_config);` (`1885`). If it returns non-zero (for example `xc_domain_memory_mapping` failing for a PV64 stubdomain at `libxl_pci.c:2476`, or IGD config space access failure at `libxl_pci.c:2519`), line `1887` jumps to `error_out:` -> `domcreate_complete(egc, dcs, ret);` (`1938`).

- **What the attacker controls and what goes wrong:**
  This is a **dom0-only** async-lifecycle defect (not guest-triggerable; neither the guest nor its stubdomain has executed yet, and `gfx_passthru` is dom0-configured). Noted because it is a clear libxl state-machine/UAF bug per the audit threat-model guidelines:

  ```c
  /* tools/libs/light/libxl_create.c:1875-1892 */
          dcs->sdss.dm.guest_domid = domid;
          if (libxl_defbool_val(d_config->b_info.device_model_stubdomain))
              libxl__spawn_stub_dm(egc, &dcs->sdss);
          else
              libxl__spawn_local_dm(egc, &dcs->sdss.dm);

          /*
           * Handle the domain's (and the related stubdomain's) access to
           * the VGA framebuffer.
           */
          ret = libxl__grant_vga_iomem_permission(gc, domid, d_config);
          if ( ret )
              goto error_out;

          if (d_config->b_info.u.hvm.vga.kind == LIBXL_VGA_INTERFACE_TYPE_XENGT)
              domcreate_vgt_instance(gc, domid, &d_config->b_info);

          return;
  ```

  Consequences:
  - `shown`: Violates `libxl_create.c:1029-1033`'s single-outstanding-callback invariant: when `libxl__grant_vga_iomem_permission` fails, `error_out` calls `domcreate_complete` (`1938`) while `dcs->sdss` still has live async `multidev`/xenstore-watch/child-spawn callbacks referencing `dcs`, `dcs->build_state`, and `dcs->ao` (or calls `domcreate_complete` a second time if `libxl__spawn_*_dm` already failed synchronously).
  - `shown`: `domcreate_complete` disposes `dcs->build_state` (`2102`), destroys `domid` (`2135`), and completes/frees `ao` (`domain_create_cb:2415`). When `sdss`'s callback (`domcreate_devmodel_started`) later runs, `STATE_AO_GC` (`libxl_event.c:2060`) or `libxl__ao_complete` (`libxl_event.c:2069`) hits `assert(!ao->complete)` or accesses freed `dcs`/`ao` memory, aborting `libvirtd`.

- **Preconditions under Qubes defaults:**
  - Requires dom0 to configure an HVM domain with VGA/IGD PCI passthrough (`gfx_passthru = true`, auto-set for IGD `00:02.0` by Qubes patch `0603`) and `libxl__grant_vga_iomem_permission` to fail.
  - Not triggerable by an untrusted guest, stubdomain, or driver domain (dom0-only configuration/error path; not a security issue under the Qubes threat model).

- **Decisive observation for a lab test:**
  Start an HVM domain with `gfx_passthru=1` and a PV64 stubdomain (or force `libxl__grant_vga_iomem_permission` to return an error) under `xl` or `libvirtd`; observe `domcreate_complete` running from `domcreate_launch_dm:1938` while `sdss` async operations remain pending, followed by an `assert(!ao->complete)` abort or ASan heap-use-after-free when `sdss` finishes.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical at `tools/libs/light/libxl_create.c:1844-1858`.
  - `xsa-history.tsv`: no XSA covers this VGA grant ordering bug.
  - Tracker grep (`/srv/qubes-lab/tracker`): `libxl__grant_vga_iomem_permission` appears only in diff dumps (`EXP-U16/evidence/r43-diffs.txt`); no report of this async double-complete/UAF bug exists.

- **Other tree (`r43`):**
  Present identically in `r43` at `tools/libs/light/libxl_create.c:1897-1914` (`libxl__grant_vga_iomem_permission` at line `1907`).

- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:tools/libs/light/libxl_create.c:domcreate_launch_dm`: checked `initiate_domain_create`, `domcreate_devmodel_started`, `domcreate_attach_devices`, `spawn_stub_launch_dm`, `libxl__spawn_stub_dm`, `spawn_stub_pcis_dm`. All return immediately after starting their async sub-operation.
  - `xenidx.py query --tree r44 "error path calls completion callback after asynchronous spawn already started"`: checked `libxl_dm.c:2495` (`qmp_proxy_spawn_outcome`), `libxl_exec.c:202` (`libxl__spawn_spawn`), `libxl_device.c:1556` (`qemu_xenpv_spawn_outcome`); none perform fallible work after starting an async spawn.

- **Optional features / modes / parameters:**
  - `gfx_passthru`: off by default in Qubes unless dom0 passes through a VGA/IGD PCI device (Qubes patch `0603` enables it automatically for Intel IGD `00:02.0`; guest cannot change).

- **Ratings:**
  - `defect: high` — clear async-lifecycle violation causing double `domcreate_complete` / use-after-free / `assert(!ao->complete)` abort in the toolstack on `gfx_passthru` grant failure.
  - `trigger under Qubes defaults: low` — dom0-only error path requiring VGA/IGD passthrough; no untrusted domain can trigger it.
