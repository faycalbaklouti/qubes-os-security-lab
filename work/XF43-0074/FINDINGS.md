## LEAD X43-0074-01 | tools/libs/light/libxl_domain.c:2201 | `domain_s3_resume` sends QMP `system_wakeup` without a timeout, letting an unresponsive stubdom hang the caller and hold `qmp-socket-lock` indefinitely

- **Path from attacker to line:**
  1. Dom0 calls `libxl_send_trigger(ctx, domid, LIBXL_TRIGGER_S3RESUME, vcpuid, ao_how)` (`tools/libs/light/libxl_domain.c:2232-2280`), e.g. via `xl trigger <dom> s3resume` (`tools/xl/xl_misc.c:109`) or a direct `libxl` caller.
  2. `libxl_send_trigger` (`libxl_domain.c:2260-2262`) dispatches `LIBXL_TRIGGER_S3RESUME` to `domain_s3_resume(ao, egc, domid)`.
  3. `domain_s3_resume` (`libxl_domain.c:2175-2216`) checks `libxl__domain_type(gc, domid) == LIBXL_DOMAIN_TYPE_HVM` (2189-2190) and `libxl__device_model_version_running(gc, domid) == LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` (2191, 2200), then calls `libxl__ev_qmp_send(egc, qmp, "system_wakeup", NULL)` (2201) without registering a `libxl__ev_time` timeout.
  4. `libxl__ev_qmp_send` (`tools/libs/light/libxl_qmp.c:1875-1915`) acquires the per-domain `qmp-socket-lock` slowlock (`libxl__ev_qmplock_init` at `libxl_internal.c:617-620`, `libxl_qmp.c:1871`), connects to the stubdom QMP proxy socket (`libxl_qmp.c:1322-1345`), and waits in `qmp_ev_fd_callback` (`libxl_qmp.c:1378-1798`) with no internal timeout.

- **Attacker control and failure mode:**
  ```c
  // tools/libs/light/libxl_domain.c:2175-2216 (r43)
  static void domain_s3_resume(libxl__ao *ao, libxl__egc *egc, int domid)
  {
      AO_GC;
      libxl__ev_qmp *qmp;
      ...
      qmp->callback = domain_s3_resume_done;

      switch (libxl__domain_type(gc, domid)) {
      case LIBXL_DOMAIN_TYPE_HVM:
          switch (libxl__device_model_version_running(gc, domid)) {
          ...
          case LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN:
              rc = libxl__ev_qmp_send(egc, qmp, "system_wakeup", NULL);
              if (rc) goto out;
              return;
  ```
  - A compromised HVM stubdom QEMU controls the QMP endpoint and can keep the socket open without completing the QMP greeting, `qmp_capabilities`, or `system_wakeup` reply (or emit `EVENT` messages, which `qmp_ev_handle_message` ignores at `libxl_qmp.c:1784-1786`).
  - Consequences:
    1. **`shown`:** `domain_s3_resume_done` (`libxl_domain.c:2218-2230`) is never invoked, so `libxl_send_trigger(..., LIBXL_TRIGGER_S3RESUME, ...)` hangs indefinitely (indefinitely blocking synchronous callers or leaking an unfinished async AO).
    2. **`shown`:** Because `libxl__ev_qmp_dispose` (`libxl_qmp.c:1917-1927`) is only called in `domain_s3_resume_done` or on socket/protocol error, the per-domain `qmp-socket-lock` remains held indefinitely, stalling subsequent QMP operations on that domain until their own timeouts fire (or forever if they also lack a timeout).

- **Preconditions under Qubes defaults & gaps:**
  - Target qube must be an HVM using `QEMU_XEN` (Qubes default for HVM qubes with a PV64 Linux stub domain; XSM off).
  - Dom0 must explicitly invoke `libxl_send_trigger(..., LIBXL_TRIGGER_S3RESUME, ...)` (for example `xl trigger <dom> s3resume`). Under standard Qubes defaults, `qubesd` calls `self.libvirt_domain.pMWakeup()` (`qubes-core-admin/qubes/vm/qubesvm.py:2209`); as recorded in prior `XF44-0228` inspection of Qubes' `libvirt_driver_libxl.so`, libvirt's `libxlDomainPMWakeup` calls `libxl_domain_resume` rather than `LIBXL_TRIGGER_S3RESUME`.
  - Not established: whether any custom admin script or external toolstack path on a Qubes host invokes `xl trigger ... s3resume` or `LIBXL_TRIGGER_S3RESUME`.

- **Decisive lab observation (description only):**
  - With an HVM stubdom QMP endpoint held open and silent (no reply to `system_wakeup`), invoking `xl trigger <dom> s3resume` in dom0 fails to return past `LIBXL_QMP_CMD_TIMEOUT` (10 s) while holding the domain's `qmp-socket-lock`; a concurrent QMP operation (such as `libxl_retrieve_domain_configuration` or `libxl_set_vcpuonline`) then stalls waiting for the QMP lock and times out instead of completing.

- **Duplicate search:**
  - **Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes`):** `git log -L :domain_s3_resume:tools/libs/light/libxl_domain.c` shows `domain_s3_resume` was converted to `libxl__ev_qmp` in commit `a7cd57fe8d` ("libxl: Use ev_qmp for libxl_send_trigger") and remains unfixed.
  - **`xsa-history.tsv`:** No XSAs listed for `tools/libs/light/libxl_domain.c`.
  - **Tracker (`/srv/qubes-lab/tracker`):** No advisory or proof exists yet; however, the corresponding `r44` review lane already filed the identical finding as `X44-0228-01` (`work/XF44-0228/FINDINGS.md:3`).

- **Comparison with `r44`:**
  - `r44/tools/libs/light/libxl_domain.c:2175-2207` has the exact same `QEMU_XEN` code without a timeout (only the `QEMU_XEN_TRADITIONAL` case was removed in `r44`).

- **Variants checked:**
  - `xenidx.py similar r43:tools/libs/light/libxl_domain.c:domain_s3_resume -k 15`: checked `libxl__dm_resume` (`libxl_dom_suspend.c:616-720`, registers `LIBXL_DEVICE_MODEL_START_TIMEOUT` at line 631).
  - `xenidx.py query --tree r43 "async QMP send without timeout" -k 15` and grep of all `libxl__ev_qmp_send` callers in `r43/tools/libs/light/`:
    - Protected by `libxl__ev_time_register_rel`: `libxl_set_vcpuonline` (`libxl_domain.c:1944`), `retrieve_domain_configuration_lock_acquired` (`libxl_domain.c:2415`), `libxl_usb.c:490,647,1797,1979`, `libxl_dm.c:3207`, `libxl_pci.c:1174,2091`, `libxl_disk.c:952`, `libxl_dom_save.c:220`, `libxl_dom_suspend.c:631`.
    - Variant outside this chunk also lacking a `libxl__ev_time` timeout: `libxl_qemu_monitor_command` (`libxl_qmp.c:906-933`, sends `human-monitor-command` with no timeout).

- **Optional features / modes and Qubes defaults:**
  - HVM domain with `QEMU_XEN` stubdom: default for HVM qubes in Qubes OS (`qubes-core-admin` / `libvirt` libxl driver); guest cannot change its own domain type or DM version.
  - `LIBXL_TRIGGER_S3RESUME`: not invoked by default `qubesd` / `libvirt` (guest cannot trigger it directly); requires manual `xl trigger <dom> s3resume` or a direct `libxl` API caller.

- **Ratings:**
  - `defect: medium` — Missing `libxl__ev_time` timeout around async `libxl__ev_qmp_send` (inconsistent with sibling callers `libxl_set_vcpuonline` and `retrieve_domain_configuration`), causing an indefinite hang and indefinite `qmp-socket-lock` retention on a silent stubdom.
  - `trigger under Qubes defaults: low` — Requires a compromised HVM stubdom plus manual/non-default dom0 invocation of `LIBXL_TRIGGER_S3RESUME`, and impact is limited to hanging that dom0 caller and that domain's QMP lock.
