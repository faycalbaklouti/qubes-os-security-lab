# Findings — Chunk X43-0064 (`r43`, `tools/libs/light/libxl_create.c:1489-2514`)

## LEAD X43-0064-01 | tools/libs/light/libxl_create.c:2286 | Uninitialized build_state.dm_monitor_fd causes close(0) in dom0 toolstack on domain_soft_reset_cb error

- **Attacker path:**
  1. An unprivileged HVM qube (such as `sys-net`, `sys-usb`, or any standalone HVM) executes hypercall `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`.
  2. In dom0, `virtxend` (`libvirt` libxl driver, `src/libxl/libxl_domain.c` `libxlDomainShutdownThread`) handles `LIBXL_SHUTDOWN_REASON_SOFT_RESET` unconditionally (ignoring `<on_reboot>preserve</on_reboot>`) and calls `libxl_domain_soft_reset()` (`tools/libs/light/libxl_create.c:2493`).
  3. `libxl_domain_soft_reset` verifies `info->type == LIBXL_DOMAIN_TYPE_HVM` (`:2502`) and calls `do_domain_soft_reset()` (`:2504`).
  4. `do_domain_soft_reset` allocates `srs` via `GCNEW(srs)` (`:2310`), zero-filling `srs->cdcs.dcs.build_state` so `dm_monitor_fd == 0`. It never calls `libxl__domain_build_state_init(&dcs->build_state)` (which sets `dm_monitor_fd = -1` at `:1034-1037` and is only called in `initiate_domain_create` at `:1401`).
  5. `do_domain_soft_reset` calls `libxl__domain_suspend_device_model()` (`:2383`) -> `soft_reset_dm_suspended()` (`:2391`) -> `libxl__domain_destroy(egc, &srs->dds)` (`:2414`) -> `domain_soft_reset_cb()` (`:2249`).
  6. Under Qubes OS 4.3 defaults, Qubes patches `0612-libxl-Properly-suspend-stubdomains.patch` (for `linux-stubdom=1`) and `1003`/`0618` (for `linux-stubdom=0`) suspend the stubdomain without writing `/var/lib/xen/qemu-save.<domid>`. In `domain_soft_reset_cb`, `rename(savefile, restorefile)` (`:2275`) fails with `-1` (`ENOENT`) and jumps to `error:` (`:2278` -> `:2286`) -> `domcreate_complete(egc, &cdcs->dcs, rc)` **before** `initiate_domain_create()` (`:2282`) ever runs. (Failure of `srs->dds` at `:2258` or `libxl__restore_emulator_xenstore_data` at `:2266` takes the same path.)
  7. `domcreate_complete` (`:2124`) calls `libxl__domain_build_state_dispose(&dcs->build_state)` (`:1039-1047`), which checks `state->dm_monitor_fd >= 0` (`0 >= 0`) and calls `close(0)`.

- **Attacker control and defect:**
  The HVM guest controls the `SHUTDOWN_soft_reset` trigger (a compromised stubdom or driver domain can also force failure at `:2258`, `:2266`, or `:2276`). Relevant code in `r43`:
  ```c
  // tools/libs/light/libxl_create.c:1034-1047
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

  // tools/libs/light/libxl_create.c:2258-2287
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
  - `shown`: `libxl__domain_build_state_dispose` (`:1043-1046`) calls `close(0)` inside the dom0 toolstack (`virtxend`) on every `domain_soft_reset_cb` error.
  - `inferred`: In a long-lived daemon (`virtxend`), the first soft reset closes fd 0 (`/dev/null`), freeing fd 0 for reuse by the next `open()`/`socket()`/`accept()`/`pipe()`; a second soft reset then closes that live fd (xenstore/client socket, lockfile, or event fd), causing fd confusion, broken locking, or daemon disruption.
  - `shown`: On the `:2258-2260` destruction-error path, `cdcs->dcs.guest_domid` is still `0` (not yet set at `:2263`), so `domcreate_complete:2153` (`dcs->guest_domid > 0`) skips cleanup and sets `INVALID_DOMID`.

- **Preconditions under Qubes defaults:**
  - Any default HVM qube (`sys-net`, `sys-usb`, or standalone HVM); PVH AppVMs are rejected at `libxl_domain_soft_reset:2502` (`ERROR_INVAL`).
  - XSM is off (`dummy.h`), no special Xen config required; Qubes default `linux-stubdom=1` (and `linux-stubdom=0`) guarantees `rename()` fails with `ENOENT`.
  - Could not establish directly from local source alone whether `virtxend` keeps fd 0 open to `/dev/null` or already reuses fd 0, nor which exact subsystem claims fd 0 after the first `close(0)` (requires runtime observation).

- **Decisive observation for a lab test:**
  Trace `close(0)` syscalls on `virtxend` (e.g. `strace -e trace=close,openat,socket,accept4 -p $(pidof virtxend)`) and inspect `/proc/$(pidof virtxend)/fd/0` before and after triggering `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` from a throwaway HVM qube; observe `close(0) = 0` immediately following `domain_soft_reset_cb: failed to rename dm save file`, then fd 0 reassigned to a new socket/file and closed again on a subsequent soft reset.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical unfixed code (`git log -L :do_domain_soft_reset:tools/libs/light/libxl_create.c` shows last commit `1e454c2b5b`, *"libxl: fix guest kexec - skip cpuid policy"*).
  - `xsa-history.tsv`: `XSA-368` (`dae3c3e8b257`) fixed uninitialized `dsps` in `do_domain_soft_reset` and commit `d2ecf97f91` fixed uninitialized `console_xswait`, but neither initialized `build_state`.
  - Tracker (`/srv/qubes-lab/tracker`): **duplicate of `r44` lead `X44-0216-01`** (`work/XF44-0216/FINDINGS.md`, verified in `work/XV-023/VERIFY.md:35` and `SPOTCHECK.tsv:4`), which identified the exact same bug on `r44` and noted it is present in `r43`.

- **Other tree (`r44`):** Identical (`tools/libs/light/libxl_create.c:1467-2492` in `r44` has 0 diff lines against `r43:1489-2514`; `domain_soft_reset_cb` error line is `r44:2264`, `GCNEW(srs)` is `r44:2288`).

- **Variants:**
  - `xenidx.py similar r43:tools/libs/light/libxl_create.c:domain_soft_reset_cb` and `do_domain_soft_reset`: checked `do_domain_create` (`:2197-2247`, only reaches `domcreate_complete` via `initiate_domain_create:1401` which calls `libxl__domain_build_state_init` first — not affected) and `domcreate_complete` (`:2114-2163`).
  - `xenidx.py query --tree r43 "close uninitialized file descriptor zero on dispose error path"` plus grep of all `libxl__domain_build_state_init`/`dispose` sites: checked `libxl__spawn_stub_dm` (`libxl_dm.c:2304`, initializes `stubdom_state` immediately at entry before any error path — clean), `libxl__domid_history_dispose` (`libxl_domain.c:1385`, checks `FILE * != NULL`), `openpty_cleanup` (`libxl_aoutils.c:400`, uses `libxl__carefd_close`), and `libxl__pipe_close` (`libxl_event.c:1727`, guarded by `-1` sentinel initialized via `libxl__pipe_init`). No other caller passes uninitialized `dm_monitor_fd == 0` to `libxl__domain_build_state_dispose`.

- **Optional features / Qubes defaults:**
  - HVM domain (`c_info.type == LIBXL_DOMAIN_TYPE_HVM`): Qubes default for `sys-net`, `sys-usb`, and standalone HVMs (`qubes-core-admin/templates/libvirt/xen.xml:37-49`); guest cannot change domain type.
  - Linux stubdomain (`linux-stubdom=1`): Qubes default (`qubes-core-admin/templates/libvirt/xen.xml:199`); Qubes patches `0612` / `1003` / `0618` apply to both `linux-stubdom=1` and `0`; guest cannot change.
  - `virtxend` handling of `LIBXL_SHUTDOWN_REASON_SOFT_RESET`: enabled unconditionally in Qubes `libvirt` (`12.8.0`, verified in tracker `v-w2-xen-verdict.json` / `XV-023/VERIFY.md`); `<on_reboot>preserve</on_reboot>` in `xen.xml:114` does not block it; guest cannot change toolstack setting.

- **Ratings:**
  - `defect: high` — missing `libxl__domain_build_state_init` unconditionally closes fd 0 on any `domain_soft_reset_cb` error path in the dom0 daemon.
  - `trigger under Qubes defaults: high` — deterministically triggered on every `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` from any default HVM qube (`sys-net`, `sys-usb`).

---

## LEAD X43-0064-02 | tools/libs/light/libxl_create.c:2391 | soft_reset_dm_suspended ignores rc from libxl__domain_suspend_device_model

- **Attacker path:**
  1. An HVM qube triggers `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` -> `virtxend` -> `libxl_domain_soft_reset` (`:2493`) -> `do_domain_soft_reset` (`:2292`).
  2. `do_domain_soft_reset` registers `dss->dsps.callback_device_model_done = soft_reset_dm_suspended` (`:2382`) and starts `libxl__domain_suspend_device_model(egc, &dss->dsps)` (`:2383`).
  3. If the stubdomain fails or refuses suspend (e.g., compromised stubdom ignoring suspend/QMP or timing out), `domain_suspend_device_model_domain_callback` (`libxl_dom_suspend.c:138-155`) or the QEMU suspend path invokes `soft_reset_dm_suspended(egc, dsps, rc)` (`:2391`) with non-zero `rc`.
  4. `soft_reset_dm_suspended` never checks `rc`, calls `xs_release_domain(CTX->xsh, cdcs->dcs.domid)` (`:2408`), and proceeds with `libxl__domain_destroy(egc, &srs->dds)` (`:2414`) -> `domain_soft_reset_cb` (`:2249`).

- **Attacker control and defect:**
  A compromised stubdomain controls whether DM suspend succeeds or fails (and an HVM guest triggers the soft reset). Quoted code (`r43`):
  ```c
  // tools/libs/light/libxl_create.c:2391-2415
  static void soft_reset_dm_suspended(libxl__egc *egc,
                                      libxl__domain_suspend_state *dsps,
                                      int rc)
  {
      STATE_AO_GC(dsps->ao);
      libxl__domain_soft_reset_state *srs =
          CONTAINER_OF(dsps, *srs, dss.dsps);
      libxl__app_domain_create_state *cdcs = &srs->cdcs;

      libxl__domain_suspend_dispose(gc, dsps);

      xs_release_domain(CTX->xsh, cdcs->dcs.domid);

      srs->dds.ao = ao;
      srs->dds.domid = cdcs->dcs.domid;
      srs->dds.callback = domain_soft_reset_cb;
      srs->dds.soft_reset = true;
      libxl__domain_destroy(egc, &srs->dds);
  }
  ```
  Consequences:
  - `shown`: Non-zero `rc` from `libxl__domain_suspend_device_model` is silently discarded; soft-reset teardown (`xs_release_domain` and `libxl__domain_destroy` with `soft_reset = true`) runs despite failed DM suspend.
  - `shown`: On HVM domains without a valid savefile (always under Qubes; also on upstream when DM suspend fails), execution still enters `domain_soft_reset_cb:2275`, failing `rename()` and triggering `LEAD X43-0064-01` (`close(0)`).
  - `inferred`: If a stale `/var/lib/xen/qemu-save.<domid>` file exists on disk (upstream/non-Qubes), ignoring `rc` silently renames and restores stale emulator state.

- **Preconditions under Qubes defaults:**
  - Default HVM qube (`sys-net`, `sys-usb`, standalone HVM) issuing `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`, with or without a compromised stubdom refusing suspend. XSM off (`dummy.h`).

- **Decisive observation for a lab test:**
  Trigger `SHUTDOWN_soft_reset` on an HVM qube whose stubdom refuses suspend (so `domain_suspend_device_model_domain_callback` logs `failed to suspend device model ... rc=...`), and observe libxl still issuing `xs_release_domain`, executing `libxl__domain_destroy(soft_reset=true)` (`XEN_DOMCTL_soft_reset`), and logging `domain_soft_reset_cb: failed to rename dm save file`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical unfixed code (`git log -L :soft_reset_dm_suspended:tools/libs/light/libxl_create.c` shows `dae3c3e8b257` only added `libxl__domain_suspend_dispose`).
  - `xsa-history.tsv`: `XSA-368` (`dae3c3e8b257`) touched `soft_reset_dm_suspended` without adding an `rc` check.
  - Tracker (`/srv/qubes-lab/tracker`): noted in `v-w1-m1m2-verdict.json:70`, `v-w2-xen-verdict.json:95`, and `work/XF44-0216` (`r44`).

- **Other tree (`r44`):** Identical (`r44` `libxl_create.c:2369-2393`).

- **Variants:**
  - `xenidx.py similar r43:tools/libs/light/libxl_create.c:soft_reset_dm_suspended` and `xenidx.py query --tree r43 "callback ignores error return code rc from async device model suspend"`: checked `domain_suspend_device_model_domain_callback` (`libxl_dom_suspend.c:138-155`, forwards `rc`), `domain_suspend_cb` (`libxl_domain.c:491-503`, preserves `rc`), and `dm_resume_done` (`libxl_dom_suspend.c:761-774`, logs and forwards `rc`). None of those discard `rc`.

- **Optional features / Qubes defaults:**
  - HVM qube with `linux-stubdom=1` (`qubes-core-admin/templates/libvirt/xen.xml:37-49,199`) and `virtxend` unconditional `SHUTDOWN_soft_reset` handling; guest cannot change config.

- **Ratings:**
  - `defect: medium` — discarded error code in async callback violates libxl error handling and continues teardown/restore on failed DM suspend.
  - `trigger under Qubes defaults: high` — reached on every HVM `SHUTDOWN_soft_reset` (and with non-zero `rc` whenever a compromised stubdom blocks suspend).

---

## LEAD X43-0064-03 | tools/libs/light/libxl_create.c:2388 | do_domain_soft_reset leaks heap-allocated guest_config_saved on early error paths

- **Attacker path:**
  1. An HVM qube with a compromised stubdomain creates an incomplete directory `/local/domain/<dm_domid>/device-model/<domid>/physmap/<x>` (missing `start_addr`, `size`, or `name`; the stubdom owns `device-model/<domid>/` per `libxl_dm.c:2450-2459`).
  2. The HVM qube executes `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` -> `virtxend` -> `libxl_domain_soft_reset` (`:2493`) -> `do_domain_soft_reset` (`:2292`).
  3. `do_domain_soft_reset` allocates a heap deep copy of `d_config` into `srs->cdcs.dcs.guest_config_saved` via `libxl_domain_config_copy(ctx, ...)` (`:2318-2320`).
  4. `do_domain_soft_reset` calls `libxl__save_emulator_xenstore_data(dss, &srs->toolstack_buf, &srs->toolstack_len)` (`:2369`), which reads the incomplete `physmap` entry and returns `ERROR_FAIL` (`libxl_dom_save.c:358`).
  5. `do_domain_soft_reset` jumps to `out:` (`:2373` -> `:2387`) and returns `AO_CREATE_FAIL(rc)` (`:2388`) without calling `libxl_domain_config_dispose(&srs->cdcs.dcs.guest_config_saved)`. (The same missing dispose applies to all six `goto out` paths at `:2336,:2344,:2353,:2362,:2373,:2381`, including `libxl__domain_suspend_init` failure at `:2380`.)

- **Attacker control and defect:**
  The compromised stubdomain controls `/local/domain/<dm_domid>/device-model/<domid>/physmap` and can deterministically fail `:2369` (or fail `libxl__domain_suspend_init` at `:2380` via `/local/domain/<dm_domid>/device/suspend/event-channel`). Quoted code (`r43`):
  ```c
  // tools/libs/light/libxl_create.c:2318-2320, 2369-2389
      libxl_domain_config_init(&srs->cdcs.dcs.guest_config_saved);
      libxl_domain_config_copy(ctx, &srs->cdcs.dcs.guest_config_saved,
                               d_config);
  ...
      rc = libxl__save_emulator_xenstore_data(dss, &srs->toolstack_buf,
                                              &srs->toolstack_len);
      if (rc) {
          LOGD(ERROR, domid, "failed to save toolstack record.");
          goto out;
      }

      dss->dsps.ao = ao;
      dss->dsps.domid = domid;
      dss->dsps.live = false;
      rc = libxl__domain_suspend_init(egc, &dss->dsps, d_config->b_info.type);
      if (rc)
          goto out;
      dss->dsps.callback_device_model_done = soft_reset_dm_suspended;
      libxl__domain_suspend_device_model(egc, &dss->dsps); /* must be last */

      return AO_INPROGRESS;

   out:
      return AO_CREATE_FAIL(rc);
  ```
  Consequences:
  - `shown`: `AO_CREATE_FAIL(rc)` frees the `ao` and `gc` memory (including `srs`), while `libxl_domain_config_copy` allocates all member strings and arrays outside the `gc` (`NOGC`/`malloc`); because `domcreate_complete:2150` is never reached, every copied field of `guest_config_saved` is permanently leaked in `virtxend`.
  - `inferred`: Repeating soft-reset attempts (or restarting the HVM qube) leaks heap memory inside long-lived dom0 `virtxend` on each failed `do_domain_soft_reset` call.

- **Preconditions under Qubes defaults:**
  - Default HVM qube (`sys-net`, `sys-usb`, or standalone HVM) with a compromised stubdomain (which owns `device-model/<domid>/`). XSM off (`dummy.h`). Note: whether `virtxend` destroys the guest after `libxl_domain_soft_reset` returns an error limits per-boot repetition to once per HVM restart.

- **Decisive observation for a lab test:**
  In a stubdom-backed HVM qube, create `/local/domain/<dm_domid>/device-model/<domid>/physmap/bad` without subkeys, trigger `SHUTDOWN_soft_reset`, and observe `do_domain_soft_reset: failed to save toolstack record` paired with leaked `libxl_domain_config_copy` allocations under LeakSanitizer / Valgrind in a `libxl` test harness or `virtxend` heap growth.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical unfixed code.
  - `xsa-history.tsv`: `XSA-160` fixed PV bootloader mmap leaks; none of the listed XSAs cover `guest_config_saved`.
  - Tracker (`/srv/qubes-lab/tracker`): **duplicate of `r44` lead `X44-0216-03`** (`work/XF44-0216/FINDINGS.md`, verified in `work/XV-023/VERIFY.md:53`; `do_domain_create` variant logged as `V-023-02` in `work/XV-023/VARIANTS.md:25`).

- **Other tree (`r44`):** Identical (`r44` `libxl_create.c:2366`).

- **Variants:**
  - `xenidx.py similar r43:tools/libs/light/libxl_create.c:do_domain_soft_reset`, `xenidx.py query --tree r43 "error path returns AO_CREATE_FAIL without disposing copied domain config"`, and grep of all `libxl_domain_config_copy` call sites in `r43`: found one identical variant at `do_domain_create:2211,2219,2245` (if `libxl__fd_flags_modify_save` fails on `restore_fd >= 0`, `out_err` returns `AO_CREATE_FAIL(rc)` without disposing `cdcs->dcs.guest_config_saved`; dom0-only restore path, unreachable under Qubes defaults). No other `libxl_domain_config_copy` callers exist in `tools/libs/light/`.

- **Optional features / Qubes defaults:**
  - HVM qube (`qubes-core-admin/templates/libvirt/xen.xml:37-49`) with default stubdomain (`linux-stubdom=1`, `:199`) and `virtxend` soft-reset handling; guest cannot change config.

- **Ratings:**
  - `defect: medium` — deterministic heap memory leak of a full `libxl_domain_config` copy on every early error exit.
  - `trigger under Qubes defaults: medium` — deterministically triggered on default HVM qubes by a compromised stubdomain + guest soft reset, though bounded to one leak per HVM boot if `virtxend` destroys the domain on error.

---

## LEAD X43-0064-04 | tools/libs/light/libxl_create.c:2328 | do_domain_soft_reset stores stack-local &domid_out causing stack use-after-return write in domain_create_cb

- **Attacker path:**
  1. A caller invokes the public API `libxl_domain_soft_reset(ctx, d_config, domid, ao_how, aop_console_how)` (`:2493`) with a non-NULL `ao_how` (asynchronous mode), triggered by an HVM guest's `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`.
  2. `do_domain_soft_reset` declares local `uint32_t domid_out;` on its stack frame (`:2307`), assigns `cdcs->domid_out = &domid_out;` (`:2328`), sets `cdcs->dcs.callback = domain_create_cb;` (`:2324`), starts async `libxl__domain_suspend_device_model` (`:2383`), and returns `AO_INPROGRESS` (`:2385`).
  3. Because `ao_how != NULL`, `AO_INPROGRESS` returns immediately to the caller, invalidating `do_domain_soft_reset`'s stack frame.
  4. When the async soft reset completes (on success or error), `domcreate_complete` (`:2162`) or `domcreate_destruction_cb` (`:2175`) invokes `domain_create_cb` (`:2417`), which executes `*cdcs->domid_out = domid;` (`:2425`), writing 4 bytes into the reclaimed stack frame.

- **Attacker control and defect:**
  In an async toolstack caller, the HVM guest triggers the soft reset and controls the timing of completion (via stubdom/guest response), causing a 4-byte stack memory corruption in dom0. Quoted code (`r43`):
  ```c
  // tools/libs/light/libxl_create.c:2307, 2324, 2328, 2385
      uint32_t domid_out;
  ...
      cdcs->dcs.callback = domain_create_cb;
  ...
      cdcs->domid_out = &domid_out;
  ...
      return AO_INPROGRESS;

  // tools/libs/light/libxl_create.c:2417-2425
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
  - `shown`: Unconditional 4-byte stack use-after-return write at `domain_create_cb:2425` whenever `libxl_domain_soft_reset` is called asynchronously (`ao_how != NULL`).
  - `inferred`: Corrupts 4 bytes of whatever stack frame subsequently occupies that stack address in the toolstack process.

- **Preconditions under Qubes defaults:**
  - Requires a caller passing `ao_how != NULL` to `libxl_domain_soft_reset`.
  - Under Qubes OS defaults, neither `libvirt` (`12.8.0`, verified in `XV-023/VERIFY.md:61` to pass `ao_how = NULL`) nor `xl` (`tools/xl/xl_vmcontrol.c:943`, passes `0`) uses asynchronous `ao_how`; with `ao_how == NULL`, `libxl__ao_inprogress` runs synchronously inside `AO_INPROGRESS` before `do_domain_soft_reset` returns, so the stack slot remains live. A guest cannot select sync vs async mode.

- **Decisive observation for a lab test:**
  Compile a minimal `libxl` harness under `-fsanitize=address` (`detect_stack_use_after_return=1`) invoking `libxl_domain_soft_reset()` with a non-NULL `libxl_asyncop_how` and observe an ASan `stack-use-after-return` write of size 4 at `libxl_create.c:2425` (`domain_create_cb`) to stack variable `domid_out` from `do_domain_soft_reset:2307`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical unfixed code.
  - `xsa-history.tsv`: none of the listed XSAs touch `cdcs->domid_out`.
  - Tracker (`/srv/qubes-lab/tracker`): **duplicate of `r44` lead `X44-0216-04`** (`work/XF44-0216/FINDINGS.md`, verified in `work/XV-023/VERIFY.md:61`).

- **Other tree (`r44`):** Identical (`r44` `libxl_create.c:2285,2306,2403`).

- **Variants:**
  - `xenidx.py similar r43:tools/libs/light/libxl_create.c:domain_create_cb`, `xenidx.py query --tree r43 "pointer to local stack variable stored in async callback state"`, and grep of all `domid_out` occurrences in `r43`: checked `do_domain_create:2238` (stores caller-provided `uint32_t *domid` parameter, not a stack local — clean) and `libxl__backendpath_parse_domid` (`libxl_device.c:441`, synchronous helper — clean).

- **Optional features / Qubes defaults:**
  - Async `ao_how != NULL` caller of `libxl_domain_soft_reset`: Qubes `virtxend` (`libvirt` 12.8.0) and `xl` (`tools/xl/xl_vmcontrol.c:943`) both pass `ao_how = NULL`; guest cannot change this.

- **Ratings:**
  - `defect: high` — clear stack use-after-return write bug in a public async `libxl` API function.
  - `trigger under Qubes defaults: low` — Qubes `virtxend` and `xl` invoke `libxl_domain_soft_reset` synchronously (`ao_how = NULL`), keeping `domid_out` alive until completion.

---

## LEAD X43-0064-05 | tools/libs/light/libxl_create.c:2400 | soft_reset_dm_suspended never releases suspend event channel and lockfile FD opened by libxl__domain_suspend_init

- **Attacker path:**
  1. An HVM qube (`sys-net`, `sys-usb`, or standalone HVM) or its Linux stubdom has a suspend event-channel port registered in its guest-writable xenstore node `/local/domain/<domid>/device/suspend/event-channel` (`rwperm`, `libxl_create.c:920-922`; populated by default Linux kernels).
  2. The HVM qube executes `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` -> `virtxend` -> `libxl_domain_soft_reset` (`:2493`) -> `do_domain_soft_reset` (`:2292`).
  3. `do_domain_soft_reset` calls `libxl__domain_suspend_init(egc, &dss->dsps, d_config->b_info.type)` (`:2379`). Inside `libxl__domain_suspend_init_inner` (`libxl_dom_suspend.c:48-63`), `xc_suspend_evtchn_init_exclusive()` binds a local Xen event-channel port (`dsps->guest_evtchn.port`) and opens an exclusive lockfile FD (`dsps->guest_evtchn_lockfd`), and Qubes patch `0612-libxl-Properly-suspend-stubdomains.patch` repeats this for `dsps->dm_dsps` (the Linux stubdomain, `libxl_dom_suspend.c:90-114`).
  4. When DM suspend finishes, `soft_reset_dm_suspended` (`:2391-2415`) calls `libxl__domain_suspend_dispose(gc, dsps)` (`:2400`), which cancels libxl event watchers (`libxl_dom_suspend.c:118-134`) but **never** calls `xc_suspend_evtchn_release(CTX->xch, CTX->xce, ...)` (contrast `libxl_dom_save.c:464-466`).

- **Attacker control and defect:**
  The HVM guest controls both `device/suspend/event-channel` and the `SHUTDOWN_soft_reset` trigger (and Linux stubdomains register their own suspend event channel by default). Quoted code (`r43`):
  ```c
  // tools/libs/light/libxl_create.c:2376-2383
      dss->dsps.ao = ao;
      dss->dsps.domid = domid;
      dss->dsps.live = false;
      rc = libxl__domain_suspend_init(egc, &dss->dsps, d_config->b_info.type);
      if (rc)
          goto out;
      dss->dsps.callback_device_model_done = soft_reset_dm_suspended;
      libxl__domain_suspend_device_model(egc, &dss->dsps); /* must be last */

  // tools/libs/light/libxl_create.c:2391-2401
  static void soft_reset_dm_suspended(libxl__egc *egc,
                                      libxl__domain_suspend_state *dsps,
                                      int rc)
  {
      STATE_AO_GC(dsps->ao);
      libxl__domain_soft_reset_state *srs =
          CONTAINER_OF(dsps, *srs, dss.dsps);
      libxl__app_domain_create_state *cdcs = &srs->cdcs;

      libxl__domain_suspend_dispose(gc, dsps);
  ```
  Consequences:
  - `shown`: `soft_reset_dm_suspended:2400` never calls `xc_suspend_evtchn_release` for `dsps` or `dsps->dm_dsps`, leaking up to 2 lockfile FDs (`guest_evtchn_lockfd`, holding locks on `/var/lib/xen/suspend-evtchn-lock-*`) and up to 2 bound Xen event-channel ports in `virtxend` on every HVM soft reset.
  - `inferred`: Repeated soft resets accumulate leaked FDs and bound Xen event channels inside long-lived `virtxend` (and interact with `LEAD X43-0064-01`: if fd 0 was freed by an earlier `close(0)`, a subsequent leaked `guest_evtchn_lockfd` can land on fd 0).

- **Preconditions under Qubes defaults:**
  - Any default HVM qube (`sys-net`, `sys-usb`, standalone HVM) with Linux kernel / Linux stubdom (`linux-stubdom=1`) writing `device/suspend/event-channel` (enabled by default). XSM off (`dummy.h`).

- **Decisive observation for a lab test:**
  Inspect `/proc/$(pidof virtxend)/fd` (specifically open lockfile FDs and `/dev/xen/evtchn` port count) before and after triggering `SCHEDOP_shutdown(SHUTDOWN_soft_reset)` from a default HVM qube; observe newly leaked suspend-evtchn lockfile FD(s) remaining open in `virtxend` after `libxl_domain_soft_reset` completes.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, `dev-qubes`): identical unfixed code (`xc_suspend_evtchn_release` is still called only in `libxl_dom_save.c:465`).
  - `xsa-history.tsv`: `XSA-368` (`dae3c3e8b257`) added `libxl__domain_suspend_init` / `libxl__domain_suspend_dispose` to `do_domain_soft_reset` / `soft_reset_dm_suspended` without releasing `xc_suspend_evtchn_init_exclusive`.
  - Tracker (`/srv/qubes-lab/tracker`): **duplicate of `r44` lead in `work/XF44-0226/FINDINGS.md`** (`libxl_dom_suspend.c` suspend-evtchn release leak, which explicitly cited `do_domain_soft_reset` / `soft_reset_dm_suspended` as affected callers).

- **Other tree (`r44`):** Identical (`r44` `libxl_create.c:2357,2378` and `libxl_dom_suspend.c:118-134`).

- **Variants:**
  - `xenidx.py similar r43:tools/libs/light/libxl_create.c:soft_reset_dm_suspended` and grep of all `xc_suspend_evtchn_release` / `libxl__domain_suspend_init` callers in `r43`: `libxl_dom_save.c:465` (`domain_save_done`) releases `dsps` only (omitting `dsps->dm_dsps`), while `libxl_domain.c` (`libxl_domain_suspend_only` / `domain_suspend_empty_cb`) and `libxl_create.c:2400` (`soft_reset_dm_suspended`) omit `xc_suspend_evtchn_release` completely (same pattern as tracked in `XF44-0226`).

- **Optional features / Qubes defaults:**
  - HVM qube (`qubes-core-admin/templates/libvirt/xen.xml:37-49`), default Linux stubdom (`linux-stubdom=1`, `:199`, Qubes patch `0612`), and guest-writable `device/suspend/event-channel` (`libxl_create.c:920-922`, guest/stubdom can write any valid port).

- **Ratings:**
  - `defect: high` — deterministic FD, lockfile, and Xen event-channel leak on every soft-reset invocation where a suspend event channel is registered.
  - `trigger under Qubes defaults: high` — deterministically triggered by any default HVM qube (`sys-net`, `sys-usb`) issuing `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`.
