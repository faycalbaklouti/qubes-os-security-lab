# Findings: X43-0071 (`tools/libs/light/libxl_dm.c:2635-3883`)

## LEAD X43-0071-01 | tools/libs/light/libxl_dm.c:2655 | Compromised stubdom can induce early qmp-proxy exit, leaving stale qmp-proxy-pid signaled with SIGHUP as root at teardown

- **Path from attacker to line:**
  1. Dom0 starts an HVM qube with a Linux stubdom: `domcreate_launch_dm` (`tools/libs/light/libxl_create.c:1899`) -> `libxl__spawn_stub_dm` (`libxl_dm.c:2285`) -> `spawn_stub_launch_dm` (`libxl_dm.c:2624`) -> `spawn_qmp_proxy` (`libxl_dm.c:2636`).
  2. `spawn_qmp_proxy` records only the raw PID of dom0's `vchan-socket-proxy` at `/local/domain/<dm_domid>/image/qmp-proxy-pid` (`libxl_dm.c:2655,2659`, `libxl_exec.c:147`) and passes `<dom_path>/device-model/<guest_domid>/qmp-vchan` (`libxl_dm.c:2670`).
  3. After unpause (`libxl_dm.c:2815`), the untrusted stubdom owns `/local/domain/<dm_domid>/device-model/<guest_domid>` (`libxl_dm.c:2450-2459`) and acts as the vchan server for dom0's `vchan-socket-proxy`.
  4. On stubdom destruction, `destroy_domid_pci_done` (`libxl_domain.c:1304`) -> `dm_destroy_cb` (`libxl_domain.c:1326-1330`) -> `libxl__kill_xs_path` (`libxl_aoutils.c:630-644`) sends `kill(pid, SIGHUP)` as root in dom0 using the recorded PID.

- **What the attacker controls and what goes wrong:**
  `spawn_qmp_proxy` stores only a numeric PID with no UID reaper or exit-cleanup handler:
  ```c
  // tools/libs/light/libxl_dm.c:2655-2662
  sdss->qmp_proxy_spawn.pidpath = GCSPRINTF("%s/image/qmp-proxy-pid", dom_path);
  sdss->qmp_proxy_spawn.midproc_cb = libxl__spawn_record_pid;
  ```
  The stubdom controls the vchan server endpoint and can cause dom0's `vchan-socket-proxy` to exit early (`tools/vchan/vchan-socket-proxy.c:371-374` on `libxenvchan_read() < 0`, `546-550` on `connect_vchan()` failure, or `555-558` on reconnect-marker write failure) while `qmp-proxy-pid` remains in XenStore.
  - Consequences:
    - `shown`: `qmp-proxy-pid` stays populated after `vchan-socket-proxy` exits, and `dm_destroy_cb` unconditionally passes `atoi(xs_pid)` to `kill(pid, SIGHUP)` as root on domain teardown (`libxl_domain.c:1328-1330`, `libxl_aoutils.c:642-644`).
    - `inferred`: If dom0 recycles that PID before stubdom teardown, dom0 sends `SIGHUP` to an unrelated dom0 process (the same PID-reuse hazard noted for local QEMU in `libxl_dm.c:3530-3533`).

- **Preconditions under Qubes defaults:**
  - Any HVM qube with a PV64 Linux stubdom (Qubes default for `sys-net`, `sys-usb`, HVM AppVMs/StandaloneVMs); XSM is off.
  - Hitting another dom0 process requires dom0 PID wraparound (default Fedora `pid_max` is 4,194,304) between proxy exit and stubdom teardown; the stubdom cannot choose which dom0 process reuses the PID. Not established from source alone: how often Qubes dom0 triggers QMP reconnects that hit `connect_vchan()` failure.

- **Decisive observation for a lab test:**
  Start an HVM qube, record the `qmp-proxy-pid` value in XenStore, terminate the stubdom-side QMP vchan server and trigger a dom0 QMP access so `vchan-socket-proxy` exits early, verify `qmp-proxy-pid` remains unchanged in XenStore, and observe `dm_destroy_cb` calling `kill(pid, SIGHUP)` against that stale PID on qube shutdown.

- **Duplicate search:**
  - Newest upstream (`119f9b8f47`, `tools/libs/light/libxl_dm.c:2409`): unchanged (last touched by `41aea82de2`).
  - `xsa-history.tsv`: no XSA covers `spawn_qmp_proxy` PID teardown.
  - Tracker (`/srv/qubes-lab/tracker`): duplicate of r44 lead `X44-0223-01` (`work/XF44-0223/FINDINGS.md:3`, verified in `work/XV-023/VERIFY.md:147`).

- **Other tree (`r44`):**
  Same code at `r44:tools/libs/light/libxl_dm.c:2412`.

- **Variants (`xenidx.py`):**
  - `similar r43:tools/libs/light/libxl_dm.c:spawn_qmp_proxy` and `query "record process pid in xenstore and kill by pid later"`: checked `libxl__spawn_local_dm` (`libxl_dm.c:3005-3008,3042`, mitigated by `device-model-kill-uid` + `kill_device_model_uid_child` under `dm_restrict`), `libxl__spawn_qemu_xenpv_backend` (`3472`, `xl devd` backend-internal PID), `libxl__spawn_record_pid` (`libxl_exec.c:140`), and `libxl__kill_xs_path` (`libxl_aoutils.c:630`, shared caller). No additional stubdom-exposed PID-only spawner found in this chunk.

- **Optional features / Qubes defaults:**
  - Linux stubdomain (`device_model_stubdomain=true`, `device_model_version=QEMU_XEN`): enabled by default for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:195-200` and `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch:86`. Not changeable by guest.

- **Ratings:**
  - `defect: medium` — PID-only teardown of a root dom0 helper exposed to an untrusted stubdom matches the exact PID-reuse flaw Xen mitigates with UID reapers for restricted local QEMU.
  - `trigger under Qubes defaults: low` — Stubdom can induce early proxy exit by default, but striking an unrelated dom0 process requires unguided PID wraparound across `pid_max` before domain destroy.

---

## LEAD X43-0071-02 | tools/libs/light/libxl_dm.c:3258 | device_model_postconfig_chardev writes unvalidated QMP pty path and unchecked strtol port to /serial/<port>/tty opened as root by xenconsole

- **Path from attacker to line:**
  1. Local dom0 `qemu-xen` launch: `domcreate_launch_dm` (`libxl_create.c:1901`) -> `libxl__spawn_local_dm` (`libxl_dm.c:2900`) -> `device_model_detached` (`libxl_dm.c:3125`) -> `device_model_spawn_outcome` (`libxl_dm.c:3213`, sends QMP `query-chardev`) -> `device_model_postconfig_chardev` (`libxl_dm.c:3222`).
  2. When a dom0 admin attaches to the serial console (`xl console`), `xenconsole` (`tools/console/client/main.c:458,497` -> `get_pty_fd` at `main.c:123-128`) reads `/local/domain/<domid>/serial/<port>/tty` and opens it as root.

- **What the attacker controls and what goes wrong:**
  Under Xen's `dm_restrict=1` model (e.g., compromised local QEMU after loading untrusted saved state on restore), QEMU controls the `label` and `filename` strings in the QMP `query-chardev` JSON reply:
  ```c
  // tools/libs/light/libxl_dm.c:3258-3282
  port = strtol(label + seriall, &endptr, 10);
  if (*(label + seriall) == '\0' || *endptr != '\0') {
      ...
  }
  ...
  if (!filename || strncmp(filename, pty, ptyl))
      continue;
  ...
  rc = libxl__xs_printf(gc, XBT_NULL,
                        GCSPRINTF("%s/serial/%d/tty", dompath, port),
                        "%s", filename + ptyl);
  ```
  - Consequences:
    - `shown`: `filename + ptyl` is written verbatim to dom0-trusted `/local/domain/<domid>/serial/<port>/tty` with no check that it refers to a `/dev/pts/<N>` PTY owned by QEMU; `xenconsole` (`tools/console/client/main.c:125`) then calls `open(pty_path, O_RDWR | O_NOCTTY)` as root in dom0 and proxies I/O to/from it.
    - `shown`: `port = strtol(...)` omits sign (`port < 0`), leading-whitespace, and `ERANGE`/`int`-overflow checks, allowing negative or truncated port numbers in the XenStore path.
    - `inferred`: A compromised restricted local QEMU can redirect a root `xl console` session in dom0 to an arbitrary dom0 device, FIFO, or another PTY.

- **Preconditions under Qubes defaults:**
  - Requires non-stubdom local `qemu-xen` (`device_model_stubdomain=false`), a compromised QEMU before `query-chardev` completes (e.g., `dm_restrict=1` with domain restore `saved_state != NULL`), and a dom0 administrator running `xl console`.
  - Under Qubes OS defaults, HVM qubes use Linux stubdomains (`libxl__spawn_stub_dm`), not `libxl__spawn_local_dm`, and do not use `dm_restrict` or `xl restore`. Not established: whether any custom Qubes user workflow runs non-stubdom HVM with `dm_restrict=1`.

- **Decisive observation for a lab test:**
  With a local `qemu-xen` domain whose QMP `query-chardev` returns a `pty:` path outside `/dev/pts/` (or a negative `serial` index), observe libxl writing that arbitrary path directly into `/local/domain/<domid>/serial/<port>/tty` without error, and `xenconsole` attempting `open(..., O_RDWR | O_NOCTTY)` on that path as root.

- **Duplicate search:**
  - Newest upstream (`119f9b8f47`, `tools/libs/light/libxl_dm.c:3211-3233`): unchanged (last logic edit `1b810a9d5a` / `93dcc22fe7`).
  - `xsa-history.tsv`: not covered by XSA-119/142/180/258/266/443.
  - Tracker (`/srv/qubes-lab/tracker`): no existing report or lead found.

- **Other tree (`r44`):**
  Same code at `r44:tools/libs/light/libxl_dm.c:3219-3243`.

- **Variants (`xenidx.py`):**
  - `similar r43:tools/libs/light/libxl_dm.c:device_model_postconfig_chardev` and `query "write QMP JSON string response to xenstore without path or format validation"`: checked `device_model_postconfig_vnc` (same unvalidated QMP-to-XenStore pattern -> `X43-0071-03`), `device_model_qmp_cb` (`3160`, exact `strcmp` only, clean), `libxl__device_channel_from_xenstore` (`libxl_console.c:496`, reads dom0-only `/libxl` tree, clean).

- **Optional features / Qubes defaults:**
  - `device_model_stubdomain`: `true` for HVM in Qubes (`qubes-core-admin/templates/libvirt/xen.xml:195-200`, `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch:86`); guest cannot change it.
  - `dm_restrict`: defaults to `false` (`tools/libs/light/libxl_create.c:327`); guest cannot change it.

- **Ratings:**
  - `defect: medium` — Missing validation on QMP-supplied PTY path and `strtol` port index breaks `dm_restrict` isolation when dom0 opens `/serial/<port>/tty` as root.
  - `trigger under Qubes defaults: low` — Not reached by HVM stubdomains under Qubes defaults (`libxl__spawn_stub_dm` bypasses `device_model_postconfig_chardev`, and Qubes does not use `dm_restrict` or `xl restore`).

---

## LEAD X43-0071-03 | tools/libs/light/libxl_dm.c:3324 | device_model_postconfig_vnc writes unvalidated QMP host/service to console/vnc-listen and vnc-port enabling vncviewer argument injection

- **Path from attacker to line:**
  1. Local dom0 `qemu-xen` with VNC enabled: `libxl__spawn_local_dm` (`libxl_dm.c:2900`) -> `device_model_spawn_outcome` (`libxl_dm.c:3213`) -> `device_model_postconfig_chardev` (`libxl_dm.c:3289`, sends QMP `query-vnc`) -> `device_model_postconfig_vnc` (`libxl_dm.c:3302`).
  2. When a dom0 admin launches VNC (`xl vncviewer`), `libxl_vncviewer_exec` (`tools/libs/light/libxl_console.c:211-264`) reads `console/vnc-listen` and `console/vnc-port` and executes `vncviewer` with `args[1] = "<vnc_listen>:<port>"`.

- **What the attacker controls and what goes wrong:**
  A compromised local `qemu-xen` controls the `host` and `service` JSON strings in the `query-vnc` reply:
  ```c
  // tools/libs/light/libxl_dm.c:3324-3343
  o = libxl__json_map_get("host", response, JSON_STRING);
  if (!o) goto protocol_error;
  addr = libxl__json_object_get_string(o);
  o = libxl__json_map_get("service", response, JSON_STRING);
  if (!o) goto protocol_error;
  port = libxl__json_object_get_string(o);
  ...
  rc = libxl__xs_printf(gc, XBT_NULL,
                        GCSPRINTF("%s/console/vnc-listen", dompath),
                        "%s", addr);
  rc = libxl__xs_printf(gc, XBT_NULL,
                        GCSPRINTF("%s/console/vnc-port", dompath),
                        "%s", port);
  ```
  - Consequences:
    - `shown`: `addr` and `port` are written to XenStore without validating address syntax, rejecting leading `'-'`, or verifying that `service` is numeric. `libxl_vncviewer_exec` (`libxl_console.c:236,264`) passes `GCSPRINTF("%s:%d", vnc_listen, port)` directly as `args[1]` to `libxl__exec` without a `--` terminator.
    - `inferred`: If a compromised restricted local QEMU returns a `host` starting with `'-'`, `vncviewer` in dom0 parses `args[1]` as a command-line option rather than a host target.

- **Preconditions under Qubes defaults:**
  - Requires non-stubdom local `qemu-xen` with VNC enabled, a compromised QEMU before `query-vnc` completes (e.g., `dm_restrict=1` on restore), and dom0 running `xl vncviewer`.
  - Under Qubes OS defaults, HVM qubes use Linux stubdomains and Qubes GUI (`<graphics type="qubes">`, `xen.xml:235-246`), not local QEMU or VNC.

- **Decisive observation for a lab test:**
  With a local VNC-enabled `qemu-xen` whose `query-vnc` response sets `host` to a dash-prefixed string, observe libxl storing it verbatim in `/local/domain/<domid>/console/vnc-listen` and `libxl_vncviewer_exec` passing it as `argv[1]` to `vncviewer` without `--`.

- **Duplicate search:**
  - Newest upstream (`119f9b8f47`, `tools/libs/light/libxl_dm.c:3277-3296`): unchanged (last moved by `41aea82de2`).
  - `xsa-history.tsv`: not covered by XSA-119/142/180/258/266/443.
  - Tracker (`/srv/qubes-lab/tracker`): no existing report or lead found.

- **Other tree (`r44`):**
  Same code at `r44:tools/libs/light/libxl_dm.c:3285-3304`.

- **Variants (`xenidx.py`):**
  - `similar r43:tools/libs/light/libxl_dm.c:device_model_postconfig_vnc`: checked `device_model_postconfig_chardev` (`X43-0071-02`), `device_model_postconfig_vnc_passwd` (`3366`, writes dom0 `vnc->passwd` only, clean), `libxl_vncviewer_exec` (`libxl_console.c:198-269`, consumer of this bug), and `libxl__set_xenstore_vfb` (`libxl_console.c:720-745`, dom0 config only, clean).

- **Optional features / Qubes defaults:**
  - `device_model_stubdomain`: `true` for HVM (`qubes-core-admin/templates/libvirt/xen.xml:195-200`); guest cannot change it.
  - VNC (`vnc.enable`): disabled under Qubes defaults, which configure `<graphics type="qubes">` (`xen.xml:235-246`); guest cannot change it.
  - `dm_restrict`: defaults to `false` (`libxl_create.c:327`); guest cannot change it.

- **Ratings:**
  - `defect: medium` — Missing validation of QMP `host`/`service` strings combined with missing `--` in `libxl_vncviewer_exec` allows option injection into dom0 `vncviewer` under `dm_restrict`.
  - `trigger under Qubes defaults: low` — Neither local HVM QEMU nor VNC / `xl vncviewer` is enabled under Qubes OS defaults.

---

## Dom0-Only Functional Bug Notes (Not Security Leads)
- `spawn_qmp_proxy:2656-2657` + `libxl__dm_active:3839-3853` (`libxl_domain.c:1287,1326-1333`): With Qubes patches 618 and 1003 (`need_pvqemu == 0`), `/local/domain/0/device-model/<dm_domid>/qmp-proxy-state` (`"running"`) is never removed on stubdom destroy, leaking one XenStore node per stubdom and racing `qmp_proxy_confirm` upon domid reuse (also recorded on r44 as `X44-0223-02` / `XV-023/VERIFY.md:151`). Dom0-only lifecycle bug.
- `kill_device_model_uid_child:3759`: Unconditionally sets `rc = 0;` after `kill(-1, 9)` succeeds, discarding non-zero `rc` from `get_reaper_lock_and_uid` at line 3721 contrary to lines 3717-3720. Dom0 misconfiguration reporting bug (lost-race `SIGKILL` is still caught in `kill_device_model_uid_cb:3772-3778`).
- `libxl__spawn_local_dm:3015-3026`: Leaks XenStore transaction `t` if `vnc && vnc->passwd` and `vm_path` is NULL (removed in `r44` with `qemu-xen-traditional`). Dom0-only error path.
