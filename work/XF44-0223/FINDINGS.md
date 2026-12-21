# Findings: X44-0223 (`tools/libs/light/libxl_dm.c:2392-3838`)

## LEAD X44-0223-01 | tools/libs/light/libxl_dm.c:2412 | Compromised stubdomain can make qmp-proxy exit early, leaving stale qmp-proxy-pid signaled with SIGHUP as root on domain destroy

- **Path from the attacker to the line**:
  1. Dom0 creates any HVM qube with a Linux stubdomain: `domcreate_launch_dm` (`tools/libs/light/libxl_create.c:1876-1877`) -> `libxl__spawn_stub_dm` (`tools/libs/light/libxl_dm.c:2041`) -> `spawn_stub_launch_dm` (`tools/libs/light/libxl_dm.c:2380-2381`) -> `spawn_qmp_proxy` (`tools/libs/light/libxl_dm.c:2393-2464`).
  2. `spawn_qmp_proxy` records the dom0 `vchan-socket-proxy` PID in `/local/domain/<dm_domid>/image/qmp-proxy-pid` (`libxl_dm.c:2412,2416` via `libxl__spawn_record_pid` at `libxl_exec.c:140-158`) and execs `vchan-socket-proxy` as root in dom0 pointing at the stubdomain-owned vchan xenstore path `/local/domain/<dm_domid>/device-model/<guest_domid>/qmp-vchan` (`libxl_dm.c:2425-2428,2450`).
  3. After `qmp_proxy_confirm` (`libxl_dm.c:2466-2478`) detaches the spawn monitor and `stubdom_pvqemu_cb` (`libxl_dm.c:2572`) unpauses the stubdomain, dom0 opens the QMP UNIX socket (`/var/run/xen/qmp-libxl-<guest_domid>`) during startup (e.g., PCI device attach or domain unpause) or at runtime (e.g., hotplug/balloon/CD-ROM/shutdown). `vchan-socket-proxy` accepts the local connection and calls `connect_vchan(dm_domid, vchan_path)` (`tools/vchan/vchan-socket-proxy.c:546`) against the stubdomain's vchan server.
  4. When dom0 later destroys the HVM qube and its stubdomain, `dm_destroy_cb` (`tools/libs/light/libxl_domain.c:1328-1335`) reads `/local/domain/<dm_domid>/image/qmp-proxy-pid` and calls `libxl__kill_xs_path` (`tools/libs/light/libxl_aoutils.c:630-659`), which runs `kill(atoi(xs_pid), SIGHUP)` as root.

- **What the attacker controls and what goes wrong**:
  - The attacker controls the HVM stubdomain (`dm_domid`), including its XenStore directory `/local/domain/<dm_domid>/device-model/<guest_domid>/` (`libxl_dm.c:2207-2216`) and the shared vchan ring backing `qmp-vchan`.
  - In `spawn_qmp_proxy` (`tools/libs/light/libxl_dm.c:2412-2430,2445-2452`):
    ```c
    sdss->qmp_proxy_spawn.pidpath = GCSPRINTF("%s/image/qmp-proxy-pid", dom_path);
    ...
    sdss->qmp_proxy_spawn.midproc_cb = libxl__spawn_record_pid;
    ...
    args[nr++] = STUBDOM_QMP_PROXY_PATH;
    args[nr++] = GCSPRINTF("--state-path=%s", sdss->qmp_proxy_spawn.xspath);
    args[nr++] = "--reconnect-marker=1";
    args[nr++] = GCSPRINTF("%u", dm_domid);
    args[nr++] = GCSPRINTF("%s/device-model/%u/qmp-vchan", dom_path, guest_domid);
    args[nr++] = (char*)libxl__qemu_qmp_path(gc, guest_domid);
    ```
  - Unlike `device_model_launch` / `libxl__destroy_device_model` (whose comment at `libxl_dm.c:3486-3488` explicitly warns: *"If we have a uid, we shouldn't kill by pid. This is because a hostile QEMU might have exited, in which case the pid we have may be that of another process"*), `spawn_qmp_proxy` runs `vchan-socket-proxy` as root without a dedicated kill-UID or process identity check (start time / executable / pidfd), storing only a raw PID in `qmp-proxy-pid`.
  - When dom0 connects to the QMP socket, `vchan-socket-proxy` calls `libxenvchan_write` for the 1-byte reconnect marker (`tools/vchan/vchan-socket-proxy.c:552-559`) and later `vchan_wr` / `libxenvchan_read` (`vchan-socket-proxy.c:108-112,371-374`). If the stubdomain closes the vchan (`srv_live = 0` in the shared ring) right after client attach or during forwarding, `libxenvchan_write` / `libxenvchan_read` returns `-1` (`tools/libs/vchan/io.c:257-258`) and `vchan-socket-proxy` breaks out of its `for (;;)` loop or calls `exit(1)` while the stubdomain and HVM remain running.
  - Consequences:
    - `(shown)` A compromised stubdomain can cause its dom0 `vchan-socket-proxy` process to exit early while the stubdomain and HVM guest continue running, leaving a stale PID in `/local/domain/<dm_domid>/image/qmp-proxy-pid` that is never cleared until domain destruction.
    - `(shown)` On later stubdomain destruction, `dm_destroy_cb` (`libxl_domain.c:1330-1332`) passes that stale PID to `libxl__kill_xs_path` (`libxl_aoutils.c:642-644`), which unconditionally executes `kill(pid, SIGHUP)` as root without checking whether `pid` still refers to `vchan-socket-proxy`.
    - `(inferred)` If dom0's PID space wraps around during a long-lived HVM's uptime (e.g., `sys-net` or `sys-usb`) and another dom0 process reuses the stale PID, destroying the HVM sends `SIGHUP` as root to an unrelated dom0 process (causing it to terminate or reload depending on its signal handler). Note that on 64-bit Fedora dom0, `kernel.pid_max` defaults to `4194304`, making wraparound slow and the target process unchosen by the stubdomain.

- **Preconditions under Qubes defaults**:
  - Domain type: Any HVM qube using the default Linux stubdomain (`sys-net`, `sys-usb`, or any HVM AppVM/StandaloneVM).
  - Config: Default Qubes HVM configuration (`linux-stubdom` enabled by default, Qubes patch `0608` enables `--reconnect-marker=1`).
  - XSM: Off (Qubes default); no XSM privilege required beyond controlling the stubdomain's own vchan server.
  - Could not establish from source alone: exact `kernel.pid_max` configured in a live Qubes OS 4.3/4.4 dom0 and how quickly PID wraparound occurs in typical Qubes usage (`unknown`).

- **Decisive observation for a lab test**:
  - Start a default Qubes HVM qube, record the PID in `/local/domain/<dm_domid>/image/qmp-proxy-pid`, confirm `/proc/<pid>/comm` is `vchan-socket-proxy`, trigger a vchan disconnect from the stubdomain during a QMP connection so `vchan-socket-proxy` exits while the HVM and stubdomain stay up, confirm `/local/domain/<dm_domid>/image/qmp-proxy-pid` still holds the exited PID, and observe during `xl`/`qvm-shutdown` teardown whether `dm_destroy_cb` logs `QMP Proxy already exited` (or delivers `SIGHUP` if a benign test process holds the same PID in a controlled namespace/low `pid_max` test).

- **Duplicate search**:
  - `git log -L 2393,2464:tools/libs/light/libxl_dm.c` in `/srv/qubes-lab/repos/xen` (Qubes `dev-qubes`): only commits `83c845033d` (*use vchan for QMP access with Linux stubdomain*), `d62a34423a` (*Re-scope qmp_proxy_spawn.ao usage*), and `aa32ada29f` (Qubes patch `0608`, *enable in-band reconnect marker*). Not fixed upstream.
  - `xsa-history.tsv`: none of `XSA-119`, `XSA-142`, `XSA-180`, `XSA-258`, `XSA-266`, `XSA-443` address `qmp-proxy-pid` reuse.
  - Tracker grep (`/srv/qubes-lab/tracker`): prior `vchan-socket-proxy` findings (`audit/phase2/stubdom-virt.md` F3, `work/XK-e2e2/kits/xen-vchan-socket-proxy-eagain`) cover the `read() == -1` EAGAIN `insiz` underflow bug in `vchan-socket-proxy.c:345-366`, not stale `qmp-proxy-pid` signaling. No matches for `spawn_qmp_proxy`, `qmp-proxy-pid`, or `libxl__kill_xs_path`.

- **Comparison with `r43`**:
  - `r43` has the exact same code at `tools/libs/light/libxl_dm.c:2636-2707` (`spawn_qmp_proxy`, including `pidpath`, `libxl__spawn_record_pid`, and `--reconnect-marker=1`).

- **Variants**:
  - `xenidx.py similar r44:tools/libs/light/libxl_dm.c:spawn_qmp_proxy -k 10`: checked `libxl__spawn_local_dm` (2671, uses `device-model-kill-uid` reaper when `dm_restrict=true`; local probe kill at 2889 runs before guest unpause), `libxl__spawn_qemu_xenpv_backend` (3367, `xl devd` only, unused in Qubes).
  - `xenidx.py query --tree r44 "kill a spawned process by pid stored in xenstore" -k 10`: checked all callers of `libxl__kill_xs_path` (`libxl_aoutils.c:630`):
    - `libxl_domain.c:1332` (`dm_destroy_cb` killing `qmp-proxy-pid`) — this exact sink.
    - `libxl_dm.c:2889` (`device_model_probe_spawn_outcome`) — runs before guest unpause, not attacker-triggered.
    - `libxl_dm.c:3453` (`kill_device_model`, called from `libxl__destroy_qemu_xenpv_backend:3464` and `libxl__destroy_device_model:3578`) — `libxl__destroy_device_model` uses UID-based reaping when `dm_restrict` is enabled (`device-model-kill-uid`), and neither path is used for default Qubes stubdom HVM qubes.
    - Checked `libxl_9pfs.c:137` (`libxl__spawn_record_pid` for `xen-9pfsd`): persistent backend daemon never killed via `libxl__kill_xs_path`, and 9pfs is unused in Qubes.

- **Optional features, modes, or parameters**:
  - `linux-stubdom`: enabled by default for all HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:196` (`vm.features.check_with_template('linux-stubdom', True)` -> `<emulator type="stubdom-linux"/>` -> `device_model_stubdomain=true`, `device_model_version=QEMU_XEN`, `libxl__stubdomain_is_linux` at `libxl_internal.h:2291-2292`). Guest/stubdom cannot change this setting.
  - `--reconnect-marker=1`: hardcoded unconditionally by Qubes patch `0608` at `libxl_dm.c:2425`. Guest/stubdom cannot change it.
  - `kernel.pid_max`: dom0 Linux sysctl; guest/stubdom cannot change it (value on live Qubes 4.3/4.4 dom0: `unknown`, Fedora 41 systemd default is `4194304`).

- **Ratings**:
  - `defect: medium` — Directly contradicts libxl's own documented PID-reuse hazard (`libxl_dm.c:3486-3488`) by storing only a bare PID for a root dom0 proxy whose lifetime an untrusted stubdomain can terminate early, then signaling it blindly with `kill(pid, SIGHUP)` on teardown (cross-file defect spanning `spawn_qmp_proxy`, `vchan-socket-proxy.c`, and `dm_destroy_cb`/`libxl__kill_xs_path`).
  - `trigger under Qubes defaults: low` — Although a compromised stubdomain can deterministically force `vchan-socket-proxy` to exit early on every default Qubes HVM, causing `SIGHUP` to hit another dom0 process requires dom0 PID wraparound (slow under 64-bit Fedora's default `pid_max=4194304`), gives the stubdomain no control over which process reuses the PID, and sends only `SIGHUP`.

---

## LEAD X44-0223-02 | tools/libs/light/libxl_dm.c:2413 | Qubes patch 0616 leaves /local/domain/0/device-model/<dm_domid>/qmp-proxy-state uncleaned in XenStore, leaking nodes and racing qmp_proxy_confirm on domid reuse

- **Path from the attacker to the line**:
  - Note: **dom0-only bug** (not attacker-triggered under the threat model; documented because it is a clear bug in Qubes-patched code within this chunk).
  1. Dom0 starts any HVM qube with a Linux stubdomain: `domcreate_launch_dm` (`libxl_create.c:1877`) -> `libxl__spawn_stub_dm` (`libxl_dm.c:2041`) -> `spawn_stub_launch_dm` (`libxl_dm.c:2381`) -> `spawn_qmp_proxy` (`libxl_dm.c:2393-2464`).
  2. `spawn_qmp_proxy` sets `sdss->qmp_proxy_spawn.xspath = "/local/domain/0/device-model/<dm_domid>/qmp-proxy-state"` (`libxl_dm.c:2413-2414`) and starts `vchan-socket-proxy --state-path=<xspath>` (`libxl_dm.c:2424,2445-2450`). `vchan-socket-proxy` writes `"running"` to that node (`tools/vchan/vchan-socket-proxy.c:503`) and never removes it.
  3. Next, `qmp_proxy_spawn_outcome` (`libxl_dm.c:2495-2529`), patched by Qubes patch `0616` (`libxl_dm.c:2504`), computes `need_pvqemu = libxl__need_xenpv_qemu(gc, &sdss->dm_config)` (which returns `0` for default Qubes HVM stubdomains), so no dom0 pvqemu is launched and neither `/local/domain/<dm_domid>/image/device-model-pid` nor `device-model-domid` is created.
  4. When dom0 later destroys the stubdomain (`dm_domid`), `destroy_domid_pci_done` (`libxl_domain.c:1287-1308`) calls `libxl__dm_active(gc, dm_domid)` (`libxl_dm.c:3794-3808`), which returns `0`, skipping `libxl__destroy_device_model` (`libxl_dm.c:3500-3517`). Neither `dm_destroy_cb` (`libxl_domain.c:1328-1335`) nor `devices_destroy_cb` (`libxl_domain.c:1598-1602`) removes `/local/domain/0/device-model/<dm_domid>`.

- **What the attacker controls and what goes wrong**:
  - No untrusted domain controls domain creation/destruction; only dom0 triggers this path over repeated HVM/disposable-HVM lifecycles.
  - Quoted code (`tools/libs/light/libxl_dm.c:2413-2414`, `:2504`, `:3512-3517`, `:3794-3808`):
    ```c
    /* spawn_qmp_proxy (2413-2414): */
    sdss->qmp_proxy_spawn.xspath = DEVICE_MODEL_XS_PATH(gc, LIBXL_TOOLSTACK_DOMID,
                                                        dm_domid, "/qmp-proxy-state");

    /* qmp_proxy_spawn_outcome (2504, Qubes patch 0616 dropped "1 ||"): */
    int need_pvqemu = libxl__need_xenpv_qemu(gc, &sdss->dm_config);

    /* libxl__destroy_device_model (3512-3513, sole xs_rm of dom0 device-model/<domid>): */
    path = DEVICE_MODEL_XS_PATH(gc, LIBXL_TOOLSTACK_DOMID, domid, "");
    rc = libxl__xs_rm_checked(gc, XBT_NULL, path);

    /* libxl__dm_active (3794-3808): */
    path = GCSPRINTF("/local/domain/%d/image/device-model-pid", domid);
    pid = libxl__xs_read(gc, XBT_NULL, path);
    if (pid)
        return true;
    path = GCSPRINTF("/local/domain/%d/image/device-model-domid", domid);
    dm_domid = libxl__xs_read(gc, XBT_NULL, path);
    return dm_domid != NULL;
    ```
  - Upstream Xen cleaned `/local/domain/0/device-model/<dm_domid>` only because `qmp_proxy_spawn_outcome` previously forced `need_pvqemu = 1 || ...`, which set `device-model-pid` for `dm_domid` and caused `libxl__dm_active(gc, dm_domid)` to return `true`. Qubes patch `0616` removed `1 ||` without adding cleanup of `/local/domain/0/device-model/<dm_domid>` to `dm_destroy_cb` (or clearing `xspath` in `spawn_qmp_proxy` before calling `libxl__spawn_spawn`).
  - Furthermore, `libxl__spawn_spawn` (`libxl_exec.c:214-217`) does not remove `ss->xspath` before registering the watch via `libxl__xswait_start`.
  - Consequences:
    - `(shown)` Permanent dom0 XenStore leak: every HVM qube created and destroyed under Qubes OS permanently leaves `/local/domain/0/device-model/<dm_domid>` and `/local/domain/0/device-model/<dm_domid>/qmp-proxy-state = "running"` in XenStore until host reboot.
    - `(shown)` Premature `qmp_proxy_confirm` detach race on domid wraparound: once `dm_domid` is reused for a later Linux stubdomain, the initial watch callback reads the stale `"running"` value and `qmp_proxy_confirm` (`libxl_dm.c:2474-2477`) immediately detaches `qmp_proxy_spawn` before the new `vchan-socket-proxy` has called `bind()`/`listen()` on `/var/run/xen/qmp-libxl-<guest_domid>`.
    - `(inferred)` On that domid-reuse race, subsequent QMP connections during HVM startup (PCI attach / unpause) can fail with `ENOENT`/`ECONNREFUSED` and abort domain creation.

- **Preconditions under Qubes defaults**:
  - Domain type: Any default Qubes HVM qube with Linux stubdomain (dom0-only trigger; not reachable from an untrusted guest, stubdom, or driver domain).
  - Config: Default Qubes `qubes-vmm-xen` build with patch `0616` (`0616-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch`) and `1003` (`1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch`), where `libxl__need_xenpv_qemu(gc, &sdss->dm_config)` returns `0`.
  - XSM: Off (Qubes default); `/local/domain/0/device-model/<dm_domid>` is dom0-only (`n0`).
  - Could not establish from source alone: whether any external Qubes dom0 script outside `xen` removes `/local/domain/0/device-model/*` (`unknown`).

- **Decisive observation for a lab test**:
  - On a live Qubes OS 4.3/4.4 host, start and shut down a default HVM qube (noting its stubdomain ID `<dm_domid>`), then run `xenstore-read /local/domain/0/device-model/<dm_domid>/qmp-proxy-state` in dom0 after the HVM and stubdomain are completely destroyed. Seeing `"running"` still present confirms the XenStore leak and the stale-watch precondition for domid reuse.

- **Duplicate search**:
  - `git log -L 2495,2529:tools/libs/light/libxl_dm.c` in `/srv/qubes-lab/repos/xen`: most recent commit is `a8881b7741` (Qubes patch `0616`, *libxl: do not start qemu in dom0 just for extra consoles*); no later fix in `libxl_dm.c` or `libxl_domain.c`.
  - `xsa-history.tsv`: none of the listed XSAs touch `qmp-proxy-state` or stubdom teardown cleanup.
  - Tracker grep (`/srv/qubes-lab/tracker`): no matches for `qmp-proxy-state`, `qmp_proxy_spawn_outcome`, or `qmp_proxy_confirm`.

- **Comparison with `r43`**:
  - `r43` has the exact same code at `tools/libs/light/libxl_dm.c:2656-2657` (`spawn_qmp_proxy`), `2747` (`qmp_proxy_spawn_outcome`, patched by R4.3 patch `0618`), `3557-3558` (`libxl__destroy_device_model`), and `3839-3853` (`libxl__dm_active`).

- **Variants**:
  - `xenidx.py similar r44:tools/libs/light/libxl_dm.c:qmp_proxy_spawn_outcome -k 10`: checked `device_model_spawn_outcome` (3130, local dom0 DM always writes `device-model-pid` so `libxl__dm_active` is true and `libxl__destroy_device_model` removes `/local/domain/0/device-model/<domid>`), `device_model_probe_spawn_outcome` (2882, watches dummy `/dev/null` path, creates no state node).
  - `xenidx.py query --tree r44 "remove device-model xenstore state path when destroying domain" -k 10`: checked `libxl__destroy_device_model` (`libxl_dm.c:3500`, sole remover of `/local/domain/0/device-model/<domid>`), `dm_destroy_cb` (`libxl_domain.c:1316`, kills `qmp-proxy-pid` and cleans QMP sockets, omits `xs_rm` of `qmp-proxy-state`), `devices_destroy_cb` (`libxl_domain.c:1568`, removes `/local/domain/<domid>`, `/vm/<uuid>`, `/libxl/<domid>`, `/hvmloader`, omits `/local/domain/0/device-model/<domid>`), `libxl__destroy_qemu_xenpv_backend` (`libxl_dm.c:3457`, removes `device-model/<domid>` properly on `xl devd`).

- **Optional features, modes, or parameters**:
  - `linux-stubdom`: enabled by default for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:196`. Guest/stubdom cannot change it.
  - Qubes patch `0616` (`0616-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch`, `libxl_dm.c:2504`) and `1003` (`1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch`): applied unconditionally in Qubes `qubes-vmm-xen` packages on both R4.3 and R4.4. Guest/stubdom cannot change them.

- **Ratings**:
  - `defect: medium` — Confirmed XenStore node leak on every Qubes HVM lifecycle plus a premature-confirm startup race on domid wraparound, caused directly by Qubes patch `0616` skipping `libxl__destroy_device_model` without relocating or removing `qmp-proxy-state`.
  - `trigger under Qubes defaults: low` — Not triggerable by an attacker in the threat model (dom0-only domain lifecycle bug; not a security vulnerability).
