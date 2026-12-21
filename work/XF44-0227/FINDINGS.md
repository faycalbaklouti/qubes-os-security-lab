# Findings — X44-0227 (`tools/libs/light/libxl_domain.c:1-1461`)

## LEAD X44-0227-01 | tools/libs/light/libxl_domain.c:792 | Unbounded xenstore transaction retry loop over guest-writable control nodes while holding CTX_LOCK

- **Path from attacker to the line:**
  1. An untrusted guest (PVH AppVM or HVM qube with PV drivers) owns `/local/domain/<domid>/control/feature-{poweroff,reboot,suspend}` and `/local/domain/<domid>/control/shutdown` with full read/write permissions (`rwperm`, created in `libxl__domain_make`, `tools/libs/light/libxl_create.c:864-865,915-926`).
  2. When dom0 initiates a graceful shutdown, reboot, or suspend of the qube:
     - Shutdown: `qubesd` runs `xl shutdown -F <vm>` (`qubes-core-admin/qubes/vm/qubesvm.py:2062`) -> `shutdown_domain` (`tools/xl/xl_vmcontrol.c:177`) -> `libxl_domain_shutdown` (`tools/libs/light/libxl_domain.c:846`) -> `AO_CREATE` acquires `CTX_LOCK` (`tools/libs/light/libxl_internal.h:2460`) -> `libxl__domain_pvcontrol(..., "poweroff")` (`libxl_domain.c:856`).
     - Suspend (e.g., host sleep or `qvm-pause`/suspend): `qubesvm.py:2173` calls `libvirt_domain.pMSuspendForDuration()` -> `libvirtd` `libxlDomainPMSuspendForDuration` -> `libxl_domain_suspend_only` (`libxl_domain.c:551`) -> `AO_CREATE` acquires `CTX_LOCK` -> `libxl__domain_suspend` (`libxl_domain.c:572`) -> `domain_suspend_callback_common` (`tools/libs/light/libxl_dom_suspend.c:288`) -> `libxl__domain_pvcontrol(..., "suspend")`.
     - Reboot: `libxl_domain_reboot` (`libxl_domain.c:861`) -> `libxl__domain_pvcontrol(..., "reboot")` (`libxl_domain.c:871`).
  3. Inside `libxl__domain_pvcontrol` (`tools/libs/light/libxl_domain.c:792-822`), the code enters an unbounded `retry_transaction:` loop that starts a xenstore transaction `t`, reads guest-writable `control/feature-<cmd>`, writes and sets permissions on guest-writable `control/shutdown`, and retries unconditionally whenever `xs_transaction_end()` returns `EAGAIN`.

- **What the attacker controls and what goes wrong:**
  Quoted code (`tools/libs/light/libxl_domain.c:792-822`, added by Qubes patches `0613` and `0614`):
  ```c
   retry_transaction:
      t = xs_transaction_start(ctx->xsh);
      if (!t)
          return ERROR_FAIL;

      feature = libxl__xs_read(gc, t, GCSPRINTF("%s/control/feature-%s",
                                                libxl__xs_get_dompath(gc, domid),
                                                cmd));
      if (!feature || strcmp(feature, "1")) {
          LOGD(ERROR, domid, "PV control '%s' not supported by this domain", cmd);
          xs_transaction_end(ctx->xsh, t, 1);
          return ERROR_NOPARAVIRT;
      }

      rc = libxl__xs_printf(gc, t, shutdown_path, "%s", cmd);
      if (rc) {
          xs_transaction_end(ctx->xsh, t, 1);
          return rc;
      }

      if (!xs_set_permissions(ctx->xsh, t, shutdown_path, perms, ARRAY_SIZE(perms))) {
          xs_transaction_end(ctx->xsh, t, 1);
          return ERROR_FAIL;
      }

      if (!xs_transaction_end(ctx->xsh, t, 0)) {
          if (errno == EAGAIN)
              goto retry_transaction;
          else
              return ERROR_FAIL;
      }
  ```
  - **Attacker control:** The guest can continuously write `"1"` to `/local/domain/<domid>/control/feature-<cmd>` (and/or write/delete `/local/domain/<domid>/control/shutdown`). In `xenstored` (`tools/xenstored/core.c:745`, `transaction.c:285-287,367-376`), `read_node()` records `i->check_gen = true` and `i->generation` for `control/feature-<cmd>` (and `get_node()` inside `do_write()` / `do_set_perms()` does the same for `control/shutdown`). Any concurrent write by the guest between dom0's `xs_transaction_start()` and `xs_transaction_end()` increments `node->hdr.generation`, making `finalize_transaction()` return `EAGAIN`.
  - **Consequences:**
    1. `[shown]` **Unbounded retry loop while holding `CTX_LOCK`:** There is no retry counter, timeout, or sleep/backoff in `retry_transaction:`. Every `EAGAIN` immediately jumps back to line 792 while holding `libxl_ctx`'s mutex (`CTX_LOCK`, acquired by `AO_CREATE` at `libxl_domain.c:554,849,864`). When called from `libvirtd` (e.g., `pMSuspendForDuration` -> `libxl_domain_suspend_only`), holding `CTX_LOCK` stalls all concurrent `libxl` operations on the shared `libxl_ctx` for the duration of the retries.
    2. `[shown]` **Per-retry memory accumulation on `ao->gc`:** Each retry iteration performs 4 GC-tracked heap allocations that are never freed until the AO finishes (`libxl__xs_get_dompath` at 798, `GCSPRINTF` at 797, `libxl__xs_read` at 797, and `libxl__vsprintf` inside `libxl__xs_printf` at 806). Each pointer is appended via `libxl__ptr_add()` (`tools/libs/light/libxl_internal.c:45-74`), which scans `gc->alloc_ptrs[]` linearly (`O(n)` per allocation, so `O(k^2)` CPU over `k` retries) and grows the array until OOM (`libxl__alloc_failed` -> `abort()`) or `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` (`libxl_internal.c:63`).
    3. `[inferred]` **Mitigation / practical constraint under default C `xenstored` WRL:** Qubes ships C `xenstored` (`xen.spec.in:4` sets `build_ocaml 0`, `xen.spec.in:706` enables `xenstored.service`), which enforces Write Rate Limiting (`tools/xenstored/domain.c:182-184,333-384`): while `wrl_ntransactions > 0`, unprivileged guest writes debit `wrl_credit`, allowing a burst of `WRL_DBURST = 10` writes (plus shared reserve up to `WRL_GBURST = 1000` across domains) before throttling the guest to `WRL_RATE / wrl_ndomains` (200 / `ndomains` writes/sec) and pausing `domain_can_read()` whenever `wrl_credit < 0` (`domain.c:532-533`). Because dom0's Unix-socket xenstore transactions execute much faster than one guest write per `5 * ndomains` ms once the guest exhausts `wrl_credit` and the global reserve, a single guest's sustained livelock is throttled by WRL unless the guest wins repeated bursts (or multiple cooperating guests deplete/coordinate writes, or dom0/xenstored is under load, or WRL is disabled). When `wrl_credit < 0`, dom0's next retry will commit without conflict. Thus sustained infinite hang in default C `xenstored` is constrained by WRL, though the defect in `libxl__domain_pvcontrol` (no retry bound + GC accumulation + holding `CTX_LOCK` over a guest-writable transaction) is directly shown in the code.

- **Preconditions under Qubes defaults:**
  - Domain type: Any default PVH AppVM (reaches line 792 directly because `libxl__domain_pvcontrol_available` returns `1` for PVH at line 735) or any HVM qube (including `sys-net`/`sys-usb` or standalone HVM) that has set `HVM_PARAM_CALLBACK_IRQ` (enabled by default with PV drivers, or settable by the HVM guest itself).
  - Config / XSM: Qubes default config (XSM off; patches `0613` and `0614` are applied unconditionally in `qubes-vmm-xen`).
  - Trigger: dom0 initiates shutdown (`qvm-shutdown` -> `xl shutdown -F`), reboot (`xl reboot`), or suspend (`qubesvm.suspend()` -> `libvirt` `pMSuspendForDuration` -> `libxl_domain_suspend_only`).
  - What could not be established from source alone: Whether a malicious guest (or multiple cooperating guests) can win the timing race against dom0's Unix-socket transaction fast enough under C `xenstored`'s default WRL (`WRL_RATE=200`, `WRL_DBURST=10`, `WRL_GBURST=1000`) to hold `CTX_LOCK` for an extended period (seconds or indefinitely) or trigger noticeable `O(k^2)` GC overhead in `libvirtd` / `xl`.

- **Decisive observation for a lab test:**
  - Inside a test PVH qube on Qubes OS 4.3/4.4 with default `xenstored`, continuously update `/local/domain/<domid>/control/feature-suspend` (writing `"1"`) and `/local/domain/<domid>/control/shutdown` while dom0 triggers `libvirt_domain.pMSuspendForDuration()` (or `xl shutdown -F`).
  - Measure: (1) number of `EAGAIN` transaction retries in `libxl__domain_pvcontrol`, (2) wall-clock time `CTX_LOCK` is held in `libvirtd` / `xl` (blocking unrelated `virsh list` / VM operations on the same `libxl_ctx`), and (3) peak `gc->alloc_maxsize` / RSS growth in the calling process before `xenstored` WRL throttles the guest and allows the transaction to commit (or whether it stalls indefinitely).

- **Duplicate search:**
  - Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, `dev-qubes` branch): `git log -L 765,830:tools/libs/light/libxl_domain.c` shows commits `603f65d7af` ("libxl: workaround for Windows PV drivers removing control/shutdown node") and `498696c3f8` ("libxl: check control/feature-* before issuing pvcontrol command") introduced this exact code (lines 792–822), and it is still unchanged at HEAD of `dev-qubes` (note: these are Qubes patches `0613` and `0614`, not in upstream Xen 4.22.0).
  - `xsa-history.tsv`: `-` (no XSAs for `libxl_domain.c`).
  - Tracker grep (`/srv/qubes-lab/tracker`): only patch copies in `work/N1-xen-fresh/` and `work/EXP-U16/evidence/r43-diffs.txt`; no existing advisory, finding, or proof for `libxl__domain_pvcontrol` transaction retry livelock / GC leak.

- **Comparison with r43 (`/srv/lanes/xenwave/trees/r43`):**
  - Identical code in r43 (`tools/libs/light/libxl_domain.c:766-830`, added by Qubes patches `0615` and `0616`).

- **Variants checked:**
  - `xenidx.py similar r44:tools/libs/light/libxl_domain.c:libxl__domain_pvcontrol`:
    - Rank 7 (`0.7652`): `tools/libs/light/libxl_dom_suspend.c:310-374` (`domain_suspend_common_pvcontrol_suspending`) — **same bug pattern (variant in upstream Xen)**: at lines 335–356, after a 60s `ERROR_TIMEDOUT`, it enters `for (;;)` calling `libxl__xs_transaction_start`, `libxl__xs_read_checked` on guest-writable `control/shutdown`, `libxl__xs_write_checked`, and `libxl__xs_transaction_commit`, retrying indefinitely on `EAGAIN` (`rc == +1`) with per-iteration GC allocations while holding `CTX_LOCK` inside the event callback.
  - `xenidx.py query --tree r44 "xenstore transaction retry EAGAIN loop reading guest-writable node"`:
    - Rank 1 (`0.6818`): `tools/libs/light/libxl_xshelp.c:259-274` (`libxl__xs_transaction_commit`) — helper returning `+1` on `EAGAIN`; callers determine whether loop is bounded.
    - Rank 8 (`0.6214`): `tools/libs/light/libxl_xshelp.c:83-106` (`libxl__xs_writev_atonce`) — unbounded `for (;;)` retry loop, writes caller-supplied `dir`/`kvs` (could be affected if called on guest-writable directory).
  - Also grepped all `retry_transaction:` labels in `r44/tools/libs/light/`:
    - `libxl_domain.c:52` (`libxl__domain_rename`), `libxl_domain.c:251` (`libxl_domain_preserve`), `libxl_domain.c:1796` (`libxl__set_vcpuonline_xenstore`), `libxl_mem.c:116,220`: all operate exclusively on dom0-owned `roperm` nodes (`/local/domain/<id>/name`, `/vm/<uuid>`, `/cpu/<n>/availability`, `/memory/target`), so a guest cannot trigger `EAGAIN`.
    - `libxl_create.c:867` (`libxl__domain_make`): runs before domain exists/runs, so guest cannot contend.
    - `libxl_dm.c:2211` (`libxl__spawn_stub_dm`): runs before stubdom starts.
    - `libxl_device.c:198` (`libxl__device_generic_add`): writes `frontend` (`rwperm` for guest) and `backend` (`rwperm` for driver domain) inside an unbounded `EAGAIN` retry loop; a running guest or driver domain could potentially contend on its own `/local/domain/<id>/device` subtree during hotplug if `xend_suspend_evtchn_compat` is set, or driver domain on `/local/domain/<be>/backend`.

- **Optional features / Qubes defaults:**
  - Qubes patches `0613`/`0614` (r44) and `0615`/`0616` (r43): enabled unconditionally in `qubes-vmm-xen` `xen.spec.in`. Guest cannot disable.
  - `xenstored` implementation: Qubes defaults to C `xenstored` (`xen.spec.in:4` `%define build_ocaml 0`, `xen.spec.in:706` enables `xenstored.service`), which has WRL enabled by default (`WRL_RATE=200`, `WRL_DBURST=10`, `WRL_GBURST=1000`). Guest cannot change WRL settings.
  - PVH mode / HVM PV drivers: PVH is default for AppVMs (`qubes-core-admin/templates/libvirt/xen.xml:51`); HVM is used for `sys-net`/`sys-usb` and HVM qubes, where an HVM guest can set `HVM_PARAM_CALLBACK_IRQ` itself via `HVMOP_set_param`.

- **Ratings:**
  - `defect: medium` — Writing an unbounded `EAGAIN` retry loop over guest-writable xenstore nodes while holding `CTX_LOCK` and leaking GC allocations per iteration is a clear design/code defect (especially in Qubes-added patches `0613`/`0614`, where upstream `libxl__domain_pvcontrol` previously did a single non-transactional `libxl__xs_printf` with `XBT_NULL`).
  - `trigger under Qubes defaults: low` — Although every PVH and HVM qube can reach the loop on shutdown or suspend, C `xenstored`'s Write Rate Limiting (`WRL_DBURST=10`, `WRL_RATE=200/ndoms`) throttles a single guest's conflicting writes once credit and reserve are spent, likely allowing dom0's fast Unix-socket retry to succeed after a brief burst rather than hanging `libvirtd` or exhausting memory permanently; lab testing is needed to confirm whether burst/multi-qube contention produces material delay or OOM.

---

## LEAD X44-0227-02 | tools/libs/light/libxl_domain.c:1332 | Linux stubdom teardown kills qmp-proxy by xenstore PID without process-identity check (PID-reuse signal hazard)

- **Path from attacker to the line:**
  1. Under Qubes OS defaults, every HVM qube (including `sys-net`, `sys-usb`, Windows HVMs, and standalone HVMs) runs with a Linux stubdomain (`<emulator type="stubdom-linux" .../>`, `qubes-core-admin/templates/libvirt/xen.xml:201-202`).
  2. When the HVM qube starts, `spawn_qmp_proxy()` (`tools/libs/light/libxl_dm.c:2393-2454`) spawns dom0 process `vchan-socket-proxy` (running as root in dom0, connecting to the stubdom over vchan at `<dm_dompath>/device-model/<guest_domid>/qmp-vchan`) and records its PID via `libxl__spawn_record_pid` (`tools/libs/light/libxl_exec.c:140-158`) into `/local/domain/<dm_domid>/image/qmp-proxy-pid` (`roperm`, readable by stubdom, writable only by dom0).
  3. While the stubdom runs, a compromised Linux stubdom controls the vchan server side (`domid = dm_domid`, path `device-model/<guest_domid>/qmp-vchan`). It can force dom0's `vchan-socket-proxy` to exit early (`exit(1)` or `return 1`) whenever any QMP client connects to `/var/run/xen/qmp-libxl-<guest_domid>`:
     - On client accept (`tools/vchan/vchan-socket-proxy.c:546-562`), `vchan-socket-proxy` calls `connect_vchan()` and then writes the 1-byte reconnect marker via `libxenvchan_write()` (`555-559`) and enters `data_loop()`.
     - Inside `data_loop()` (`vchan-socket-proxy.c:302-406`), if the stubdom corrupts/closes the vchan shared ring headers such that `libxenvchan_write()` (`vchan_wr`, line 108-111) or `libxenvchan_read()` (`discard_buffers`, line 287-289; `data_loop`, line 371-374) returns `-1`, `vchan-socket-proxy` immediately executes `exit(1)`. (And on line 555-559, if `libxenvchan_write` fails to write the 1-byte reconnect marker, `main()` breaks out of the `for (;;)` loop and exits cleanly.)
  4. Nobody clears `/local/domain/<dm_domid>/image/qmp-proxy-pid` when `vchan-socket-proxy` exits. Later, when the HVM qube is shut down or destroyed, `libxl_domain_destroy()` (`libxl_domain.c:1076`) -> `libxl__domain_destroy()` (`1149`) -> `libxl__destroy_domid()` (`1227`) -> `destroy_domid_pci_done()` (`1306`) -> `dm_destroy_cb()` (`1316-1342`) executes lines 1328–1335.

- **What the attacker controls and what goes wrong:**
  Quoted code (`tools/libs/light/libxl_domain.c:1328-1335`):
  ```c
      if (libxl_is_stubdom(CTX, domid, &target_domid) &&
          libxl__stubdomain_is_linux_running(gc, target_domid)) {
          char *path = GCSPRINTF("/local/domain/%d/image/qmp-proxy-pid", domid);

          libxl__kill_xs_path(gc, path, "QMP Proxy");
          /* qmp-proxy for stubdom registers target_domid's QMP sockets. */
          libxl__qmp_cleanup(gc, target_domid);
      }
  ```
  And `libxl__kill_xs_path()` (`tools/libs/light/libxl_aoutils.c:630-659`):
  ```c
      ret = libxl__xs_read_checked(gc, XBT_NULL, xs_path_pid, &xs_pid);
      ...
      pid = atoi(xs_pid);

      ret = kill(pid, SIGHUP);
  ```
  - **Attacker control:** The compromised stubdom (1) can read its own `/local/domain/<dm_domid>/image/qmp-proxy-pid` (since `/local/domain/<dm_domid>` has `roperm` granting `XS_PERM_READ` to `dm_domid`, confirmed in live tracker xenstore dumps `EXP-U29/raw-u29/xs-dump-1.txt:1140`: `(n0,r6)`), and (2) can trigger `vchan-socket-proxy` in dom0 to terminate early (releasing its PID back to the dom0 Linux kernel). Note: the stubdom **cannot** directly overwrite `qmp-proxy-pid` in xenstore because that node is dom0-owned `roperm`.
  - **What goes wrong:**
    1. `[shown]` Unlike `libxl__destroy_device_model()` (`tools/libs/light/libxl_dm.c:3485-3570`), which explicitly warns *"a hostile QEMU might have exited, in which case the pid we have may be that of another process"* and kills by dedicated UID instead of PID, `dm_destroy_cb()` kills the dom0 `vchan-socket-proxy` solely by stored PID via `libxl__kill_xs_path()` with `SIGHUP`, without checking `/proc/<pid>/cmdline`, process start time, a dedicated UID, or a `pidfd`.
    2. `[inferred]` If dom0's PID space wraps around between the early exit of `vchan-socket-proxy` and the later destruction of the stubdom (e.g., on a long-running system or if PID wrap occurs), `kill(pid, SIGHUP)` running as root in dom0 sends `SIGHUP` to an unrelated dom0 process that reused that PID (potentially killing or reloading a dom0 daemon or user process).
    3. `[shown]` Additionally, note a secondary race in the same block (`dm_destroy_cb:1328-1335`): `libxl__domain_destroy` (`1149,1158`) destroys the stubdom and guest domain **in parallel**. If the guest domain finishes `devices_destroy_cb` (`1601`, `xs_rm(..., libxl__xs_libxl_path(gc, target_domid))`) before the stubdom reaches `dm_destroy_cb` (`1329`), then `libxl__stubdomain_is_linux_running(gc, target_domid)` reads the deleted `/libxl/<target_domid>/dm-version` node, returns `false`, and skips both `libxl__kill_xs_path` and `libxl__qmp_cleanup`—leaving an orphaned dom0 `vchan-socket-proxy` process and stale QMP Unix sockets behind.

- **Preconditions under Qubes defaults:**
  - Domain type: Compromised Linux stubdom of any HVM qube (`sys-net`, `sys-usb`, Windows HVM, standalone HVM).
  - Config / XSM: Qubes default (`linux-stubdom` is `True` by default in `qubes-core-admin/templates/libvirt/xen.xml:201`).
  - Additional precondition for wrong-process `SIGHUP`: Dom0 must wrap `kernel.pid_max` (4,194,304 on default 64-bit Fedora dom0) between `vchan-socket-proxy` exiting and the stubdom being destroyed, AND the recycled PID must land on a sensitive dom0 process. A stubdom cannot directly fork processes in dom0 to accelerate PID wrap (though long-lived HVMs like `sys-net` run for weeks/months across thousands of dispVM starts/qrexec calls, and a stubdom might indirectly trigger limited dom0 process spawns if qrexec/audio/logging paths exist).
  - What could not be established: Exact rate of dom0 PID consumption under typical Qubes workloads and whether Qubes configures `kernel.pid_max` to 4194304 or 32768 in dom0 (`sysctl kernel.pid_max`).

- **Decisive observation for a lab test:**
  - Start an HVM qube with Linux stubdom; read `/local/domain/<dm_domid>/image/qmp-proxy-pid` (`P`).
  - Cause `vchan-socket-proxy` to exit via a malformed/closed vchan ring from the stubdom while the HVM and stubdom remain running; confirm `qmp-proxy-pid` in xenstore still contains `P` and PID `P` is gone.
  - Advance dom0 PID allocation (or lower `kernel.pid_max` in a test VM) until an unrelated harmless sentinel process occupies PID `P`, then destroy the HVM qube (`qvm-kill` / `xl destroy`) and observe that `dm_destroy_cb` delivers `SIGHUP` to the sentinel process.
  - Also test the parallel-destroy race where guest `devices_destroy_cb` deletes `/libxl/<target_domid>` before stubdom `dm_destroy_cb` runs, verifying whether `vchan-socket-proxy` is left running.

- **Duplicate search:**
  - Newest upstream tree (`ssh aws /srv/qubes-lab/repos/xen`, `dev-qubes` branch): `git log -L 1290,1325:tools/libs/light/libxl_domain.c` shows commit `83c845033d` ("libxl: use vchan for QMP access with Linux stubdomain") introduced lines 1328–1335 (at lines 1304–1311 in `dev-qubes`), unchanged at HEAD.
  - `xsa-history.tsv`: `-` (no XSAs for `libxl_domain.c`).
  - Tracker grep (`/srv/qubes-lab/tracker`): `qmp-proxy-pid` appears only in raw xenstore dumps (`work/EXP-U29`, `proofs/xen__xenstored__release-stubdom-uaf/raw/`); no existing finding or advisory covers PID-reuse kill or the parallel-destroy skip in `dm_destroy_cb`.

- **Comparison with r43 (`/srv/lanes/xenwave/trees/r43`):**
  - Identical code in r43 (`tools/libs/light/libxl_domain.c:1314-1340`).

- **Variants checked:**
  - `xenidx.py similar r44:tools/libs/light/libxl_domain.c:dm_destroy_cb` and `xenidx.py query --tree r44 "kill process by pid from xenstore without uid or process identity check"`:
    - `tools/libs/light/libxl_aoutils.c:630-659` (`libxl__kill_xs_path`): the shared helper that blindly calls `kill(atoi(xs_pid), SIGHUP)` (also does not guard against `pid <= 0` if `xs_pid` were empty/invalid, though `qmp-proxy-pid` is dom0-written `roperm`).
    - `tools/libs/light/libxl_dm.c:3500-3594` (`libxl__destroy_device_model`): uses dedicated UID killing when `device-model-kill-uid` (`dm_restrict`) is set, and falls back to `kill_device_model` -> `libxl__kill_xs_path` only when `dm_restrict` is off (not used for Linux stubdoms in Qubes).
    - `tools/libs/light/libxl_dm.c:3457-3474` (`libxl__destroy_qemu_xenpv_backend`): kills `libxl/<domid>/qdisk-backend-pid` via `libxl__kill_xs_path` (Qubes uses `phy` + `qubes-block` script, not QEMU qdisk backend).
    - `tools/libs/light/libxl_dm.c:2889` (`device_model_probe_cmdline`): kills short-lived probe QEMU by PID via `libxl__kill_xs_path` (dom0-only startup probe, not stubdom).

- **Optional features / Qubes defaults:**
  - `linux-stubdom`: defaults to `True` for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:201` (`vm.features.check_with_template('linux-stubdom', True)`), mapped by `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch` to `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` + `device_model_stubdomain=true`. Guest cannot change this setting.
  - `STUBDOM_QMP_PROXY_PATH`: defaults to `$bindir/vchan-socket-proxy` (`tools/configure.ac:216`). Guest cannot change.
  - Dom0 `kernel.pid_max`: `unknown` from source alone (Fedora 41 default is typically 4,194,304 on 64-bit, which strongly limits PID-wrap practicality).

- **Ratings:**
  - `defect: medium` — Killing a dom0 process as root purely by a stale xenstore PID after an untrusted peer (`dm_domid`) can trigger its early exit is a textbook PID-reuse signal hazard (the same class of bug `libxl_dm.c:3486` explicitly documents for QEMU), compounded by the parallel-destroy race skipping cleanup.
  - `trigger under Qubes defaults: low` — Triggering early exit of `vchan-socket-proxy` from a compromised Linux stubdom is straightforward, but hitting an arbitrary unrelated dom0 process with `SIGHUP` requires dom0 PID wraparound (4M PIDs on default 64-bit Fedora dom0) between exit and stubdom destruction without the stubdom directly controlling dom0 fork rate.
