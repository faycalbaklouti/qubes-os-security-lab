# Bug-Class Checklist: X43-0071 (`tools/libs/light/libxl_dm.c:2635-3883`)

## Scope Note Check (`scope.tsv`)
- `scope.tsv` classifies `tools/libs/light/libxl_dm.c` as class `G` because libxl reads XenStore nodes writable by a stub domain or driver domain (`device-model/<id>/`) or QMP replies.
- Within lines 2635-3883, the reachability note is accurate in general but overstates Qubes default reachability for local QEMU paths:
  - Stubdom/driver-domain reachable under Qubes defaults: `spawn_qmp_proxy` (2636-2707, spawns dom0 `vchan-socket-proxy` paired with stubdom vchan), `stubdom_pvqemu_cb` (2798-2819, receives driver-domain NIC add `rc`), `stubdom_xswait_cb` (2848-2871, reads stubdom-owned `device-model/<guest_domid>/state`), and `libxl__query_qemu_backend` (3083-3101, reads backend-owned `device-model/<domid>/backends`).
  - Local dom0 QEMU paths (`libxl__spawn_local_dm`, `device_model_qmp_cb`, `device_model_postconfig_*`, `kill_device_model_uid_*`): HVM qubes use Linux stubdomains (`device_model_stubdomain=true`, `qubes-core-admin/templates/libvirt/xen.xml:195-200`) and Qubes GUI (`<graphics type="qubes">`, `xen.xml:235-246`), not local `dm_restrict` QEMU or VNC.

## Bug-Class Pass (a-l)

- **a. Sizes, counts, and indices from a guest:**
  - Checked `spawn_qmp_proxy` `args` array (2664-2673, fixed size 7, `assert(nr == arraysize)`), `device_model_postconfig_chardev` array loop and `strtol` port parsing (3250-3264), `kill_device_model_uid_child` `atoi(dm_kill_uid_str)` (3703, dom0 `roperm`), and `libxl__need_xenpv_qemu` loops over `device_type_tbl`, `num`, and `num_channels` (3807-3833, dom0 config).
  - `device_model_postconfig_chardev:3258` parses `port = strtol(label + seriall, &endptr, 10)` into signed `int` without rejecting negative values, leading whitespace, or `ERANGE`/`int` truncation, and writes `filename + ptyl` unvalidated to `/serial/%d/tty`. Leads: `X43-0071-02`.
  - `device_model_postconfig_vnc:3324-3343` writes QMP `host` and `service` unvalidated to `console/vnc-listen` and `console/vnc-port`. Leads: `X43-0071-03`.

- **b. Guest-controlled array indices without speculation barriers (`array_index_nospec` / `evaluate_nospec`):**
  - Userspace dom0 library (`libxl`); hypervisor speculation-barrier macros are not used in `tools/libs/light/`. Checked array accesses at `spawn_qmp_proxy:2666-2672`, `libxl__spawn_local_dm:3019-3021,3030-3035`, `device_model_postconfig_chardev:3250`, and `libxl__need_xenpv_qemu:3808-3826`; none index arrays with guest-controlled values. Leads: none.

- **c. Double fetch / guest memory copies (`copy_from_guest`, `guest_handle_okay`):**
  - Userspace dom0 toolstack (`libxl`); no hypervisor guest-memory copy helpers exist here. Checked XenStore reads (`stubdom_xswait_cb:2861-2863`, `libxl__query_qemu_backend:3092-3098`, `libxl__destroy_device_model:3568,3623`, `libxl__dm_active:3844,3850`) and QMP JSON reads (`device_model_qmp_cb:3147-3160`, `device_model_postconfig_chardev:3250-3272`, `device_model_postconfig_vnc:3318-3329`); each value is copied into `gc`-owned memory once before use. Leads: none.

- **d. Locking, races, lifecycle, and use-after-free:**
  - Checked `spawn_qmp_proxy:2655-2695` PID lifecycle with `dm_destroy_cb` (`libxl_domain.c:1326-1330`), `libxl__spawn_local_dm` QMP + xswait interaction (`3048-3060` with `libxl_exec.c:352-465`), `device_model_postconfig_*` vs `devise_model_postconfig_timeout` cancellation via `dmss_dispose` (`3407`), `get_reaper_lock_and_uid` `flock(LOCK_EX)` (`3671-3682`), and `kill_device_model_uid_child` `setresuid`/`kill(-1, 9)` (`3721-3757`).
  - `spawn_qmp_proxy:2655` records a bare PID in `/local/domain/<dm_domid>/image/qmp-proxy-pid` with no UID reaper or exit-cleared PID tracking, allowing stubdom-induced `vchan-socket-proxy` early exit to leave a stale PID signaled with `SIGHUP` on teardown. Leads: `X43-0071-01`.
  - Dom0-only note: `spawn_qmp_proxy:2656` + `libxl__dm_active:3839` leaves `/local/domain/0/device-model/<dm_domid>/qmp-proxy-state = "running"` uncleaned when `need_pvqemu == 0` (Qubes patches 618/1003), causing premature detach on domid reuse.

- **e. Reference counts and resource leaks:**
  - Checked file descriptors in `spawn_qmp_proxy:2675-2703`, `libxl__spawn_local_dm:2986-3078`, `libxl__spawn_qemu_xenpv_backend:3445-3489`, and `get_reaper_lock_and_uid:3662` (child-process lock fd intentionally held until `_exit`); checked `dmss_dispose`/`libxl__domain_build_state_dispose`/`libxl__xswait_stop` in `stubdom_xswait_cb:2866-2869` and `device_model_postconfig_done:3407`.
  - Dom0-only note: `libxl__spawn_local_dm:3015-3026` leaks XenStore transaction `t` if `vnc && vnc->passwd` and `vm_path` is NULL. Leads: none.

- **f. Error paths leaving state half-updated:**
  - Checked all `goto out` / `goto out_close` / `goto failed` paths across all 31 functions: `spawn_qmp_proxy:2699-2706`, `qmp_proxy_spawn_outcome:2769-2771`, `spawn_stubdom_pvqemu_cb:2784-2795`, `stubdom_pvqemu_cb:2806-2818`, `stubdom_pvqemu_unpaused:2830-2845`, `stubdom_xswait_cb:2854-2870`, `libxl__spawn_local_dm:3074-3080`, `device_model_qmp_cb:3169-3171`, `device_model_spawn_outcome:3184-3220`, `device_model_postconfig_*:3293-3387`, `libxl__spawn_qemu_xenpv_backend:3486-3491`, `libxl__destroy_device_model:3558-3638`, `kill_device_model_uid_child:3721-3762`.
  - Dom0-only notes: `kill_device_model_uid_child:3759` overwrites non-zero `rc` from `get_reaper_lock_and_uid` with `0` contrary to lines 3717-3720 (hostile-kill `SIGKILL` is still caught in `kill_device_model_uid_cb:3772-3778`); `libxl__destroy_device_model:3574-3624` falls back to kill-by-PID if reading `device-model-kill-uid` fails with a non-ENOENT XenStore error; `stubdom_xswait_cb:2855-2857` logs `NULL` `xswait->what` if `ERROR_TIMEDOUT` arrives before `stubdom_pvqemu_unpaused:2833`. Leads: none.

- **g. Hypercall continuations, preemption, and unbounded work:**
  - No hypercall continuations in userspace `libxl`. Checked async waits and timeouts: `spawn_qmp_proxy:2658` (`LIBXL_DEVICE_MODEL_START_TIMEOUT`), `stubdom_pvqemu_unpaused:2837` (`LIBXL_STUBDOM_START_TIMEOUT`), `libxl__spawn_local_dm:3041`, `device_model_spawn_outcome:3207` (`LIBXL_QMP_CMD_TIMEOUT`), `libxl__spawn_qemu_xenpv_backend:3466`. Checked `device_model_postconfig_chardev:3250` loop (bounded by QMP response array and `LIBXL_QMP_CMD_TIMEOUT`) and `get_reaper_lock_and_uid:3671` `flock` `EINTR` loop (dom0 lock). Leads: none.

- **h. `ASSERT()`, `abort()`, `BUG()`, `panic()` paths reachable by a guest:**
  - Checked every `assert`/`abort`: `spawn_qmp_proxy:2673` (`nr == arraysize`), `qmp_proxy_spawn_outcome:2770` (`assert(rc)`), `libxl__spawn_local_dm:2927` (`abort()` if `device_model_stubdomain`), `libxl__destroy_device_model:3606` (`rc <= 0 && rc >= -125`), `kill_device_model_uid_child:3732-3733` (`assert(reaper_uid)`, `assert(dm_kill_uid)`). All enforce dom0/internal invariants; none are reachable from untrusted inputs. Leads: none.

- **i. Uninitialised data copied to a guest:**
  - Checked all XenStore writes and QMP sends (`libxl__spawn_local_dm:2963-3022`, `device_model_postconfig_chardev:3279`, `device_model_postconfig_vnc:3336-3350`, `device_model_postconfig_vnc_passwd:3381`); all write formatted NUL-terminated strings or `libxl__zalloc`/`GCNEW`-initialized state. Leads: none.

- **j. 32-bit compat translation; PV / HVM / PVH differences:**
  - Userspace x86_64 dom0 `libxl`; no 32-bit compat hypercall layer. Checked PV vs HVM vs PVH differences in `libxl__spawn_local_dm:2961,2980`, `libxl__need_xenpv_qemu:3790-3837`, `libxl__dm_active:3839-3853` (coupled with `libxl_domain.c:1278-1294`), and `qmp_proxy_spawn_outcome:2747-2765` (Qubes patches 618/1003 skip dom0 pvqemu for Linux stubdoms). Leads: none.

- **k. XSM / XenStore access-control boundaries:**
  - Verified XenStore node ownership across `libxl_create.c:878-993` and `libxl_dm.c:2450-2459`: `/local/domain/<id>` and `/local/domain/<id>/image` are dom0-owned `roperm`; `/local/domain/0/device-model/<id>` is dom0-owned; `/local/domain/<dm_domid>/device-model/<guest_domid>` is owned by `dm_domid`; driver-domain `/local/domain/<backend_id>/device-model` is owned by `backend_id`. Checked every read/write against those boundaries. Leads: `X43-0071-01`, `X43-0071-02`, `X43-0071-03`.

- **l. Chunk XSA history (`xsa-history.tsv`):**
  - Checked all 6 XSAs recorded for `tools/libs/light/libxl_dm.c`:
    - `XSA-119` (`91b0ae9db33f`): explicit `-nographic` — verified present in `libxl__spawn_qemu_xenpv_backend:3434`.
    - `XSA-142` (`fa30003c1357`), `XSA-258` (`d8f65e68a7c1`), `XSA-266` (`724e5aa31b58`): disk/CDROM/SCSI arg generation earlier in file (outside chunk lines 2635-3883).
    - `XSA-180` (`b0d409d9c494`): `XEN_QEMU_CONSOLE_LIMIT` — verified called in `libxl__spawn_qemu_xenpv_backend:3442` and via `libxl__build_device_model_args` in `libxl__spawn_local_dm:2955`.
    - `XSA-443` (`1f762642d2ca`): restricted-mode UID helpers — verified `kill_device_model_uid_child` and `get_reaper_lock_and_uid` in this chunk (`3645-3787`), and checked the same restricted-DM trust boundary on `spawn_qmp_proxy` (`X43-0071-01`), `device_model_postconfig_chardev` (`X43-0071-02`), and `device_model_postconfig_vnc` (`X43-0071-03`).
