# Findings: X44-0228 (`tools/libs/light/libxl_domain.c:1462-2704`)

## LEAD X44-0228-01 | tools/libs/light/libxl_domain.c:2192 | `domain_s3_resume` sends QMP `system_wakeup` without a timeout, letting a compromised stubdom hang the caller and hold `qmp-socket-lock` indefinitely

### Path from attacker to the line
1. **Attacker position:** Compromised Linux stubdomain (`stubdom-linux`, QEMU `qemu-xen`) of an HVM qube (e.g., `sys-net`, `sys-usb`, or any HVM AppVM/StandaloneVM). In Qubes OS, dom0 connects to the stubdomain's QEMU QMP socket over Xen vchan via `spawn_qmp_proxy` (`tools/libs/light/libxl_dm.c:2393-2464`) -> `vchan-socket-proxy` inside the stubdomain (`qubes-vmm-xen-stubdom-linux/rootfs/init:212`) -> `/tmp/qemu.qmp`. The compromised stubdomain controls all bytes and timing on that QMP socket.
2. **Entry point and call chain:**
   - Dom0 caller invokes `libxl_send_trigger(ctx, domid, LIBXL_TRIGGER_S3RESUME, vcpuid, ao_how)` (`tools/libs/light/libxl_domain.c:2223-2271`), e.g. `xl trigger <domain> s3resume` (`tools/xl/xl_misc.c:109`) or any direct `libxl` API user.
   - `libxl_send_trigger` (`tools/libs/light/libxl_domain.c:2251-2253`) switches on `LIBXL_TRIGGER_S3RESUME` and calls `domain_s3_resume(ao, egc, domid)`.
   - `domain_s3_resume` (`tools/libs/light/libxl_domain.c:2175-2207`) checks `libxl__domain_type(gc, domid) == LIBXL_DOMAIN_TYPE_HVM` (`2188-2189`) and `libxl__device_model_version_running(gc, domid) == LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` (`2190-2191`), then calls `libxl__ev_qmp_send(egc, qmp, "system_wakeup", NULL)` (`2192`) without registering any `libxl__ev_time` timeout.
   - `libxl__ev_qmp_send` (`tools/libs/light/libxl_qmp.c:1928-1968`) calls `qmp_ev_connect` (`1324-1360`), which acquires the per-domain `qmp-socket-lock` slowlock (`libxl__ev_qmplock_init` at `libxl_internal.c:615-618`, `libxl__ev_slowlock_lock` at `libxl_qmp.c:1354`), connects to the QMP proxy Unix socket (`1384`), and registers `qmp_ev_fd_callback` (`1393`) waiting for QMP greeting, `qmp_capabilities` reply, and `"system_wakeup"` reply (`1699-1851`).

### What the attacker controls and what goes wrong
`tools/libs/light/libxl_domain.c:2175-2207`:
```c
static void domain_s3_resume(libxl__ao *ao, libxl__egc *egc, int domid)
{
    AO_GC;
    libxl__ev_qmp *qmp;
    int rc = 0;

    GCNEW(qmp);
    libxl__ev_qmp_init(qmp);
    qmp->ao = ao;
    qmp->domid = domid;
    qmp->payload_fd = -1;
    qmp->callback = domain_s3_resume_done;

    switch (libxl__domain_type(gc, domid)) {
    case LIBXL_DOMAIN_TYPE_HVM:
        switch (libxl__device_model_version_running(gc, domid)) {
        case LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN:
            rc = libxl__ev_qmp_send(egc, qmp, "system_wakeup", NULL);
            if (rc) goto out;
            return;
        default:
            rc = ERROR_INVAL;
            break;
        }
        break;
    default:
        rc = ERROR_INVAL;
        break;
    }

out:
    domain_s3_resume_done(egc, qmp, NULL, rc);
}
```

- `libxl__ev_qmp` (`tools/libs/light/libxl_qmp.c:1324-1980`) implements **no internal timeout** (unlike the legacy synchronous QMP path `qmp_synchronous_send` at `libxl_qmp.c:409-417` which timed out after `qmp->timeout = 5` s). Callers of `libxl__ev_qmp_send` are responsible for registering a `libxl__ev_time` timeout (compare `libxl_set_vcpuonline` at `libxl_domain.c:1944-1946` and `retrieve_domain_configuration_lock_acquired` at `libxl_domain.c:2406-2408`, both using `LIBXL_QMP_CMD_TIMEOUT * 1000`, i.e., 10 s).
- The compromised stubdomain controls the QMP endpoint over `qmp-proxy` and can simply keep the socket open while withholding the QMP greeting, `qmp_capabilities` reply, or `system_wakeup` reply (or sending endless QMP `EVENT` messages which `qmp_ev_handle_message` ignores at `libxl_qmp.c:1837-1839`).
- Consequences:
  1. **`shown`:** `domain_s3_resume_done` (`libxl_domain.c:2209-2221`) is never called, so `libxl_send_trigger(..., LIBXL_TRIGGER_S3RESUME, ...)` hangs indefinitely (blocking synchronous callers forever or leaving an async AO stuck permanently).
  2. **`shown`:** While waiting in `qmp_state_connecting` / `qmp_state_capability_negotiation` / `qmp_state_waiting_reply`, `qmp->lock` (`qmp-socket-lock`, `libxl_internal.c:615-618`) stays held because `libxl__ev_qmp_dispose` (`libxl_qmp.c:1970-1980`) is only called in `domain_s3_resume_done` or on socket `POLLHUP|POLLERR`/protocol error. Any concurrent or subsequent dom0 QMP operation on the same domain (e.g., `libxl_set_vcpuonline`, `libxl_retrieve_domain_configuration`, PCI/USB hotplug/detach) blocks waiting on `qmp-socket-lock` (until its own timeout expires, or indefinitely if it also lacks a timeout).
  3. **`inferred`:** If invoked from a single-threaded or job-locked dom0 toolstack daemon, holding the operation indefinitely would stall management of that domain until the toolstack process is killed or the stubdomain is destroyed (which terminates `qmp-proxy` and triggers `POLLHUP`).

### Preconditions under Qubes defaults and what could not be established
- **Domain type & emulator:** Applies to HVM domains using `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` with Linux stubdomain (`stubdom-linux`). In Qubes OS defaults:
  - Any qube with assigned PCI devices (such as `sys-net` and `sys-usb`) defaults to `virt_mode == "hvm"` (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`); standard AppVMs without PCI devices default to `pvh` (`qubesvm.py:268`).
  - HVM qubes default to `linux-stubdom = True` (`qubes-core-admin/templates/libvirt/xen.xml:201`), which maps to `VIR_DOMAIN_EMULATOR_TYPE_STUBDOM_LINUX` -> `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` + `device_model_stubdomain = 1` (`qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch`). The guest cannot change `virt_mode` or `linux-stubdom`.
- **Important reachability limitation under Qubes defaults:** Disassembly of the installed `libvirt_driver_libxl.so` on `perf3bm` confirms that Qubes' libvirt (`10.5.0`) only calls `libxl_send_trigger` from `libxlDomainShutdownFlags` with `LIBXL_TRIGGER_POWER` (`edx = 1`); `libxlDomainPMWakeup` (called by `qubesd` `vm.resume()` -> `self.libvirt_domain.pMWakeup()` during host S3 resume `internal.SuspendPost`) calls `libxl_domain_resume(..., suspend_cancel=1, NULL)` instead of `libxl_send_trigger(..., LIBXL_TRIGGER_S3RESUME, ...)`. Therefore, under standard Qubes OS `qubesd`/`libvirt` operation, `domain_s3_resume` is **not** called automatically on host suspend/resume. It is only reached if an administrator or script explicitly runs `xl trigger <hvm-domain> s3resume` or calls `libxl_send_trigger(..., LIBXL_TRIGGER_S3RESUME, ...)` directly.
- **Not established:** Whether any third-party Qubes salt/admin script or future libvirt change invokes `xl trigger ... s3resume` or `LIBXL_TRIGGER_S3RESUME`.

### Decisive observation for a lab test
With an HVM qube running `stubdom-linux`, pause or intercept the stubdomain's `/tmp/qemu.qmp` handler so that it accepts the connection via `vchan-socket-proxy` but does not emit a QMP response. Run `xl trigger <domid> s3resume` in dom0 (wrapping with a wall-clock observation window > 30 s, well beyond `LIBXL_QMP_CMD_TIMEOUT = 10` s). Observe that `xl trigger` remains blocked indefinitely with the `qmp-socket-lock` file locked in `/var/lib/xen/userdata-l.*-qmp-socket-lock`, whereas `xl vcpu-set` (`libxl_set_vcpuonline`) times out and exits after ~10 s with `"Setting CPU online in QEMU timed out"`.

### Duplicate search
- **Newest upstream (`/srv/qubes-lab/repos/xen`, `dev-qubes`):** Checked `git log -L 2175,2207:tools/libs/light/libxl_domain.c` and current source (`tools/libs/light/libxl_domain.c:2149-2194`). Introduced in commit `a7cd57fe8d77` ("libxl: Use ev_qmp for libxl_send_trigger", May 2019); **still unfixed** in newest upstream (identical code at lines 2149-2194).
- **`xsa-history.tsv`:** No XSAs listed for `tools/libs/light/libxl_domain.c` (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** Grep for `domain_s3_resume` and `libxl_send_trigger` across `advisories/`, `docs/`, `proofs/` returned no existing finding or advisory (only `work/XV-004/variants/raw.tsv` listing `domain_s3_resume` as a cosine-similarity neighbor to `hvm_s3_resume`).

### Comparison with `r43` (Xen 4.19.6-9)
`r43` has the **exact same vulnerable code** for `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` (`r43/tools/libs/light/libxl_domain.c:2175-2214`). The only difference between `r43` and `r44` in `domain_s3_resume` is that `r44` removed the `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN_TRADITIONAL` case (`xc_hvm_param_set(..., HVM_PARAM_ACPI_S_STATE, 0)`).

### Variants checked
1. `xenidx.py similar r44:tools/libs/light/libxl_domain.c:domain_s3_resume -k 20`:
   - `tools/libs/light/libxl_dom_suspend.c:libxl__dm_resume` (`593-676`, rank 10, score 0.8260): **not vulnerable** — registers `libxl__ev_time_register_rel(..., dm_resume_timeout, LIBXL_DEVICE_MODEL_START_TIMEOUT * 1000)` at line `608-611` before `libxl__ev_qmp_send(egc, qmp, "cont", NULL)` (and only sends QMP when `dm_domid == 0`).
2. `xenidx.py query --tree r44 "send QMP command to QEMU via libxl__ev_qmp_send without registering a timeout" -k 20` plus direct audit of all `libxl__ev_qmp_send` call sites in `r44`:
   - `tools/libs/light/libxl_qmp.c:libxl_qemu_monitor_command` (`959-985`, rank 14, score 0.6832): **same missing-timeout pattern** — calls `libxl__ev_qmp_send(egc, &qmcs->qmp, "human-monitor-command", args)` at line `981` with no `libxl__ev_time` timeout registered (outside this chunk; reachable only via `xl qemu-monitor-command` or direct libxl API).
   - `tools/libs/light/libxl_qmp.c:libxl__qmp_suspend_save` (`1024-1044`, rank 11, score 0.6952): **same missing-timeout pattern for non-stubdom HVM save** — calls `libxl__ev_qmp_send(egc, ev, "stop", NULL)` -> `add-fd` -> `xen-save-devices-state` with no `libxl__ev_time` timeout (though in Qubes `libxl_dom_suspend.c:170-180` takes the `dm_dsps` stubdom suspend branch instead of `libxl__qmp_suspend_save` when a stubdom is present).
   - All other `libxl__ev_qmp_send` sites checked (`libxl_domain.c:libxl_set_vcpuonline`, `libxl_domain.c:retrieve_domain_configuration_lock_acquired`, `libxl_dom_save.c:domain_suspend_switch_qemu_xen_logdirty`, `libxl_pci.c:pci_add_dm_hvm`, `libxl_pci.c:pci_remove_qmp_device_del`, `libxl_disk.c:cdrom_insert`, `libxl_usb.c`, `libxl_dm.c:device_model_probe_cmdline` via `spawn->timeout_ms`, `libxl_dm.c:3161`): all register a timeout.

### Optional features / modes / parameters
- `virt_mode=hvm`: Qubes default for any qube with assigned PCI devices (`sys-net`, `sys-usb`) per `qubes-core-admin/qubes/vm/qubesvm.py:261-263`; default `pvh` for regular AppVMs (`qubesvm.py:268`). Guest cannot change it.
- `linux-stubdom` (`LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` + `device_model_stubdomain=true`): Qubes default `True` for all HVM qubes per `qubes-core-admin/templates/libvirt/xen.xml:201` and `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch`. Guest cannot change it.
- `LIBXL_TRIGGER_S3RESUME` invocation: **not** used by default Qubes `qubesd` / `libvirt` (`libvirt_driver_libxl.so` uses `libxl_domain_resume` in `libxlDomainPMWakeup`, and only passes `LIBXL_TRIGGER_POWER` to `libxl_send_trigger`); requires manual `xl trigger <dom> s3resume` or a custom libxl caller. Guest cannot trigger it directly.

### Ratings
- `defect: medium` — Clear omission of `libxl__ev_time` timeout when `domain_s3_resume` was converted to async `libxl__ev_qmp` in commit `a7cd57fe8d77` (unlike sibling QMP callers in the same file, `libxl_set_vcpuonline` and `retrieve_domain_configuration`), causing an indefinite hang and indefinite retention of `qmp-socket-lock` on an unresponsive/hostile device model.
- `trigger under Qubes defaults: low` — Requires both a compromised HVM stubdomain and an explicit dom0 call to `libxl_send_trigger(..., LIBXL_TRIGGER_S3RESUME, ...)` (e.g., `xl trigger <dom> s3resume`), because Qubes' default `qubesd`/`libvirt` resume path invokes `libxl_domain_resume` rather than `libxl_send_trigger(S3RESUME)`, and impact is a hang of the dom0 toolstack command / per-domain QMP lock rather than host crash or privilege escalation.

---

## Non-Security Dom0-Only Bugs Noted (Not Leads Under Threat Model)

Per the threat model ("dom0 and the toolstack are trusted: a bug only dom0 can trigger is not a security issue. Note it only when it's a clear bug"), these three clear dom0-only bugs were observed during the exhaustive read and recorded here for completeness (not assigned `LEAD` ids):

1. **`libxl__mark_domid_recent` (`tools/libs/light/libxl_domain.c:1482-1525`):**
   - On `rename(new, ctxt.path)` failure (`1521-1525`), `return ERROR_FAIL;` bypasses `out:`, leaking `lock` (`libxl__unlock_file` not called, leaving `/run/xen/domid-history.lock` locked and unlinked until process exit) and `ctxt` (`libxl__domid_history_dispose` skipped).
   - On `fopen(new, "a")` (`1483`), `fprintf` (`1499`, `1506`), or `fclose` (`1513`) failure, the code jumps to `goto out;` while `rc` is still `0` (from `libxl__open_domid_history` / `libxl__read_recent`), silently returning success (`0`) to `devices_destroy_cb:1637`.
   - Opening `new` (`domid-history.new`) with mode `"a"` (`1482`) instead of `"w"` appends to any leftover `.new` file from a prior failed run, duplicating entries.
2. **`libxl_list_vcpu` (`tools/libs/light/libxl_domain.c:1777-1780`):**
   - On failure at iteration `nr_vcpus > 0`, `err:` disposes only `ptr->cpumap` and `ptr->cpumap_soft` for the current element and frees `ret`, leaking `cpumap` and `cpumap_soft` allocated in iterations `0 .. nr_vcpus - 1`.
3. **`retrieve_domain_configuration_end` (`tools/libs/light/libxl_domain.c:2495-2498`):**
   - If `libxl_domid_to_name(CTX, domid)` returns `NULL`, the function logs `"Fail to get domain name"` and executes `goto out;` without setting `rc = ERROR_FAIL`, completing the AO with `rc == 0` and leaving UUID, VCPUs, memory limits, scheduler params, xenstore quota, and device list unrefreshed.
