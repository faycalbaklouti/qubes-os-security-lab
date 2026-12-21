# Bug-Class Checklist: X44-0223 (`tools/libs/light/libxl_dm.c:2392-3838`)

Tree: `r44` (`tools/libs/light/libxl_dm.c`, 1,447 lines, 38 functions, all `built=yes`).

## Scope Note Check (`scope.tsv`)

`scope.tsv` describes `tools/libs/light/libxl_dm.c` as:
> libxl reads xenstore nodes a guest (its own `/local/domain/<id>/` tree), a stub domain (`device-model/<id>/`) or a driver-domain backend (`sys-net`, `sys-usb`) can write, or QMP replies

Checked against the actual code in lines 2392-3838:
- **Guest (`/local/domain/<id>/`)**: No function in X44-0223 reads a guest-writable xenstore node. All `/local/domain/<id>/image/*` and `/local/domain/<id>/hvmloader/*` nodes inherit `roperm` (`dom0` RW, `<id>` RO) from `libxl_create.c:859-871`, and `/local/domain/0/device-model/<id>/*` is dom0-only (`n0`).
- **Stub domain (`device-model/<id>/`)**: Confirmed reachable under Qubes OS defaults. `stubdom_xswait_cb` (2605-2628) watches and reads `/local/domain/<dm_domid>/device-model/<guest_domid>/state` (owned by `dm_domid`, permissions set at `libxl_dm.c:2207-2216`). In addition, `spawn_qmp_proxy` (2393-2464) spawns dom0 `vchan-socket-proxy` connected to stubdom-owned `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan` and stores its bare PID in `qmp-proxy-pid`.
- **Driver domain (`sys-net`, `sys-usb`)**: `stubdom_pvqemu_cb` (2555-2576) receives the completion error code `rc` from `libxl__add_nics` (whose backend can be `sys-net`). `libxl__query_qemu_backend` (3039-3057) reads `/local/domain/<backend_id>/device-model/<domid>/backends[/<type>]` (writable by a driver domain when `backend_id != 0` per `libxl_create.c:969`), but its only caller is `libxl_usb.c:255` (QUSB), which Qubes OS does not configure.
- **QMP replies**: All QMP callbacks in X44-0223 (`device_model_probe_cmdline` 2809, `device_model_probe_quit` 2872, `device_model_qmp_cb` 3088, `device_model_postconfig_chardev` 3178, `device_model_postconfig_vnc` 3258, `device_model_postconfig_vnc_passwd` 3322) are registered only on the local dom0 QEMU path (`libxl__spawn_local_dm` -> `device_model_launch` -> `device_model_spawn_outcome`), NOT on the stubdomain path (`libxl__spawn_stub_dm` finishes at `stubdom_xswait_cb:2627`). Under Qubes defaults (Linux stubdomains for HVM plus Qubes patches `0616` and `1003` suppressing dom0 pvqemu), this local dom0 QEMU path does not run, and even when enabled it executes before guest/stubdom unpause.

---

## Per-Class Review

### a. Sizes, counts, and indices from a guest
- Checked `spawn_qmp_proxy` (2421-2430): fixed `arraysize = 7`, `GCNEW_ARRAY(args, arraysize)`, `assert(nr == arraysize)`; all entries come from dom0 domids and constants.
- Checked `device_model_probe_cmdline` (2823-2861): loops over `libxl__json_array_get(response, i_option)` and `libxl__json_array_get(params, i)` (bounds-checked against `flexarray->count` in `libxl_json.c:837`); input is from dom0 `-machine none` QEMU probe before guest unpause.
- Checked `device_model_postconfig_chardev` (3206-3239): loops over `libxl__json_array_get(response, i)`; `port = strtol(label + seriall, &endptr, 10)` at 3214 does not validate `port >= 0` or `ERANGE` overflow before narrowing to `int`, but input comes only from local dom0 QEMU before guest unpause (unused on Qubes defaults).
- Checked `kill_device_model_uid_child` (3658): `uid_t dm_kill_uid = atoi(dm_kill_uid_str)` reads dom0-written `/local/domain/<domid>/image/device-model-kill-uid`; lacks `strtoul` range checking, guarded by `assert(dm_kill_uid)` at 3688, unreachable under Qubes defaults.
- Checked `kill_device_model_uid_cb` (3730): bounds `WEXITSTATUS(status) <= 125` before negating to `rc`.
- Checked `libxl__need_xenpv_qemu` (3757-3788): iterates `device_type_tbl[idx]` until NULL, `i < num`, and `i < d_config->num_channels`; all counts come from dom0 `d_config`.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array accesses in lines 2392-3838 (`args[nr++]` at 2423-2429, `arg[0]`/`arg[1]` at 2991, `vnc->passwd[0]` at 3302, `device_type_tbl[idx]` at 3763, `d_config->channels[i]` at 3781). This chunk is userspace dom0 C code (`libxl`) and contains no guest-controlled array indices.
- Leads produced: none.

### c. Guest memory read twice (double fetch) / unchecked guest handles
- Userspace `libxl` performs no `copy_from_guest` / `guest_handle_okay` / shared-memory guest reads. Every xenstore read (`libxl__xs_read`, `libxl__xs_read_checked`, `libxl__xs_directory`) copies into fresh GC-owned memory.
- Checked xenstore read sequences for TOCTOU:
  - `stubdom_xswait_cb` (2605-2628): receives single private copy `p` from `xswait_xswatch_callback`, checks `!p` and `strcmp(p, "running")`.
  - `libxl__query_qemu_backend` (3046-3056): calls `libxl__xs_directory` on `backends` then `backends/<type>` without dereferencing returned names (returns `!!dir` only; unreachable in Qubes).
  - `libxl__destroy_device_model` (3522-3578) and `libxl__dm_active` (3798-3807): read dom0-owned `/image/*` nodes.
- Leads produced: none.

### d. Locking, RCU, teardown races, and use-after-free
- Checked `get_reaper_lock_and_uid` (3600-3643): acquires `flock(fd, LOCK_EX)` on `<XEN_RUN_DIR>/dm-reaper-lock` (mode `0644`) inside the forked reaper child and holds `fd` open until `_exit()`. Although `0644` is world-readable and Linux allows `flock` on `O_RDONLY` fds, `dm_restrict` chroots local QEMU into an empty `0000` directory (`libxl_dm.c:1507-1531`) and Qubes does not use `dm_restrict` local QEMU.
- Checked async callback/timer/QMP teardown lifecycles:
  - `stubdom_xswait_cb` (2623-2627): `libxl__xswait_stop` deregisters both watch and timeout before `sdss->callback`; `xswait_report_error` (`libxl_aoutils.c:96`) stops both before calling back.
  - `device_model_postconfig_done` (3363-3364): `dmss_dispose` disposes both `dmss->qmp` and `dmss->timeout` before `dmss->callback`, preventing timeout-vs-QMP double-callback or UAF.
  - `device_model_qmp_cb` (3098) and `device_model_probe_quit` (2878) / `device_model_probe_spawn_outcome` (2886): dispose `qmp` idempotently.
  - `libxl__spawn_qemu_xenpv_backend` (3416): allocates `dmss->build_state` on `ao->gc` (`STATE_AO_GC(dmss->spawn.ao)`), which stays valid until `qemu_xenpv_spawn_outcome` completes the nested `ao`.
- Checked PID-reuse race across `spawn_qmp_proxy` (2412, 2416), `vchan-socket-proxy.c` (108-112, 371-374, 555-559), `libxl_domain.c:1328-1335`, and `libxl_aoutils.c:630-655`: stubdom can cause `vchan-socket-proxy` to exit while the stubdom remains running, leaving a stale PID in `/local/domain/<dm_domid>/image/qmp-proxy-pid` that dom0 later signals with `kill(pid, SIGHUP)` as root on domain destroy.
- Checked domid-reuse XenStore watch race across `spawn_qmp_proxy` (2413-2414), `qmp_proxy_confirm` (2466-2478), `qmp_proxy_spawn_outcome` (2504, Qubes patch 0616), `libxl__dm_active` (3794-3808), and `libxl__destroy_device_model` (3512-3513): stale `/local/domain/0/device-model/<dm_domid>/qmp-proxy-state = "running"` is never removed on stubdom teardown and not cleared before `libxl__spawn_spawn` watches it.
- Leads produced: `X44-0223-01`, `X44-0223-02`.

### e. Reference counts and resource/fd leaks on error paths
- Checked fd handling in `spawn_qmp_proxy` (2432-2460), `libxl__spawn_local_dm` (2684-2784), `device_model_launch` (2913-3034), and `libxl__spawn_qemu_xenpv_backend` (3374-3444): all opened fds (`logfile_w`, `null`, `qmp_probe_fd`, `dm_state_fd`) are closed on every error and success path; `xs_get_domain_path` allocation at 2944 is freed at 2955.
- Checked XenStore node cleanup: `/local/domain/0/device-model/<dm_domid>/qmp-proxy-state` created via `spawn_qmp_proxy` (2413-2414) is leaked on every HVM stubdom creation/destruction cycle under Qubes patch `0616` (2504) because `libxl__dm_active(gc, dm_domid)` (3794-3808) returns 0 and `libxl__destroy_device_model` (3512-3513) is skipped.
- Leads produced: `X44-0223-02`.

### f. Error paths that leave state half-updated
- Checked all `goto out` / `goto out_close` / `goto failed` / `goto protocol_error` targets across lines 2392-3838.
- Checked `spawn_qmp_proxy` -> `qmp_proxy_spawn_outcome` -> `spawn_stubdom_pvqemu_cb` -> `stubdom_pvqemu_cb` -> `stubdom_pvqemu_unpaused` -> `stubdom_xswait_cb`: error `rc` propagates cleanly to `stubdom_xswait_cb:2622-2627` which disposes `dm_state`, `xswait`, `dm`, and `pvqemu` without dereferencing uninitialized `sdss->pvqemu.guest_config` (`spawn_stubdom_pvqemu_cb:2541`).
- Checked `kill_device_model_uid_child` (3676-3715): line 3714 (`rc = 0;`) unconditionally overwrites a non-zero `rc` returned by `get_reaper_lock_and_uid` at 3676, contradicting the comment at 3672-3674 ("report an error even if the kill succeeds"). Noted as a non-security defect in an unreachable-under-Qubes dom0 `dm_restrict` error-reporting path.
- Checked `libxl__xs_get_dompath` / `xs_get_domain_path` NULL checks: unchecked at 2399, 2747, 2944, 2974, 3047, 3053 (dom0-to-xenstored queries only; checked at 3231, 3288, 3333).
- Checked `device_model_launch` (2958-2959): `xs_mkdir("/local/domain/0/device-model/<domid>")` runs before spawn; if spawn fails before `device-model-pid` is written, the empty dir is not removed (dom0-only local DM path, unreachable in Qubes defaults).
- Checked `libxl__destroy_device_model` (3522-3538, 3547-3557): refuses PID fallback on reaper fork failure (3556); falls back to PID kill on xenstored read failure for `device-model-kill-uid` while accumulating `ddms->rc` (3529-3538).
- Leads produced: `X44-0223-02`.

### g. Hypercall continuations and preemption
- Userspace `libxl` has no hypercall continuations.
- Checked event-loop timeouts on all async operations in this chunk:
  - `spawn_qmp_proxy:2415`, `libxl__spawn_local_dm:2751`, `device_model_launch:2997`, `libxl__spawn_qemu_xenpv_backend:3421`: `LIBXL_DEVICE_MODEL_START_TIMEOUT * 1000` (60s, `libxl_internal.h:99`).
  - `stubdom_pvqemu_unpaused:2594`: `LIBXL_STUBDOM_START_TIMEOUT * 1000` (30s, `libxl_internal.h:103`), non-resetting relative timer in `libxl__xswait_start` (`libxl_aoutils.c:49-50`).
  - `device_model_spawn_outcome:3163`: `LIBXL_QMP_CMD_TIMEOUT * 1000` (10s, `libxl_internal.h:102`).
- Checked `get_reaper_lock_and_uid:3626-3637`: `flock` retry loop only retries on `EINTR` (bounded unless lock holder hangs; dom0-only `dm_restrict` subprocess).
- Leads produced: none.

### h. `ASSERT()`, `assert()`, `BUG()`, `abort()`, or crash paths a guest can reach
- Checked every `assert` / `abort` in lines 2392-3838:
  - `libxl_dm.c:2430`: `assert(nr == arraysize)` (constant 7 == 7).
  - `libxl_dm.c:2527`: `assert(rc)` (reachable only via `if (rc)` at 2506 or `if (need_pvqemu < 0)` at 2508).
  - `libxl_dm.c:2691`: `abort()` (dom0 caller invariant: `libxl__spawn_local_dm` must not be called for `device_model_stubdomain=true`).
  - `libxl_dm.c:3561`: `assert(rc <= 0 && rc >= -125)` (`kill_device_model_uid_child` returns 0 or `libxl_error` in `[-32, -1]`).
  - `libxl_dm.c:3687-3688`: `assert(reaper_uid); assert(dm_kill_uid);` (guards `setresuid` + `kill(-1, 9)` against UID 0; exists only as `assert()`, though `dm_kill_uid` is dom0-written, Qubes builds `libxl` without `-DNDEBUG`, and `dm_restrict` is unreachable under Qubes defaults).
- Leads produced: none.

### i. Uninitialised data copied to a guest
- No binary structs are copied to guests in lines 2392-3838; only NUL-terminated ASCII strings are written to xenstore via `libxl__xs_printf`.
- Checked `device_model_postconfig_vnc_passwd` (3337-3339): writes `vnc->passwd` to `/local/domain/<domid>/console/vnc-pass` (which inherits `/local/domain/<domid>`'s `roperm`, readable by the guest); unreachable under Qubes OS defaults because Qubes uses `<graphics type="qubes"/>` in stubdomains and never configures dom0 VNC (`qubes-core-admin/templates/libvirt/xen.xml:235-240`).
- Leads produced: none.

### j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- No 32-bit hypercall compat code (64-bit dom0 userspace library).
- Checked PV / HVM / PVH paths:
  - Qubes HVM uses Linux PV stubdomain (`libxl__spawn_stub_dm` -> `spawn_qmp_proxy` -> `qmp_proxy_spawn_outcome` -> `stubdom_pvqemu_*` -> `stubdom_xswait_cb`) with Qubes patch `0616` suppressing dom0 pvqemu (`need_pvqemu = 0`).
  - Qubes PVH/PV AppVMs check `libxl__need_xenpv_qemu` (returns 0) and bypass `libxl__spawn_local_dm`.
  - The PV-stubdom teardown path (`libxl_domain.c:1287-1308`) relies on `libxl__dm_active(gc, dm_domid)` (3794-3808) to decide whether to call `libxl__destroy_device_model` (3500), which breaks cleanup of `qmp-proxy-state` when patch `0616` disables dom0 pvqemu for stubdomains.
- Leads produced: `X44-0223-02`.

### k. XSM / privilege boundaries
- Userspace toolstack (`libxl`) has no hypervisor `xsm_*` calls; the equivalent boundary is XenStore ACLs and dom0 process privilege separation.
- Checked XenStore permissions for every node touched in lines 2392-3838:
  - `/local/domain/<domid>/image/*` and `/hvmloader/*`: `roperm` (`libxl_create.c:859-871`, dom0 RW, `<domid>` RO; stubdom via `xs_set_target` gets same RO on guest).
  - `/local/domain/0/device-model/*`: `n0` (dom0 only).
  - `/local/domain/<dm_domid>/device-model/<guest_domid>/*`: `dm_domid` RW, `guest_domid` RO (`libxl_dm.c:2207-2216`).
  - `/local/domain/<driver_domid>/device-model/*`: `driver_domid` RW (`libxl_create.c:969`, only touched by unreachable `libxl__query_qemu_backend`).
- Checked dom0 process privilege isolation in `spawn_qmp_proxy` (2393-2464): spawns `vchan-socket-proxy` as root in dom0 (no `dm_restrict` UID isolation) and relies on bare `qmp-proxy-pid` for later `kill(pid, SIGHUP)` in `dm_destroy_cb`.
- Leads produced: `X44-0223-01`.

### l. XSA history (`XSA-119`, `XSA-142`, `XSA-180`, `XSA-258`, `XSA-266`, `XSA-443`)
- Checked all 6 XSA commits from `xsa-history.tsv` against `/srv/qubes-lab/repos/xen`:
  - `XSA-119` (`91b0ae9db33f`, default graphics disable), `XSA-142` (`fa30003c1357`, read-only drives), `XSA-258` (`d8f65e68a7c1`, CD-ROM QMP format), `XSA-266` (`724e5aa31b58`, SCSI drive config), `XSA-443` (`1f762642d2ca`, bootloader restrict UID helpers): all touched functions earlier in `libxl_dm.c` (chunks X44-0221 / X44-0222); none recur in lines 2392-3838.
  - `XSA-180` (`b0d409d9c494`, `XEN_QEMU_CONSOLE_LIMIT` stderr cap): touched `libxl__spawn_qdisk_backend` (now `libxl__spawn_qemu_xenpv_backend` at 3367) and was later removed upstream in `15bbbecad5` (Jan 2025) after QEMU >= 4.18 dropped the env var. Checked `spawn_qmp_proxy` (2432, 2450) for the same log-flooding class (`logfile_w` on dom0 `/var/log/xen/qmp-proxy-*.log`): `spawn_qmp_proxy` does not pass `-v`, and every non-verbose `stderr` log in `tools/vchan/vchan-socket-proxy.c` immediately exits the process, so a compromised stubdom cannot flood the dom0 log file.
- Leads produced: none.
