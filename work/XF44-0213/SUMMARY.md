# Summary: XF44-0213 (Chunk X44-0213)

- **Chunk:** `X44-0213` (`tree: r44`, `class: G`, `priority: G11 dom0 tools`, `tools/libs/light/libxl_aoutils.c:1-667`)
- **Counts:**
  - `functions`: 27
  - `clean`: 13
  - `lead`: 2
  - `unreachable`: 12
  - `not-built`: 0

## `scope.tsv` Reachability Check
`scope.tsv` classifies `tools/libs/light/libxl_aoutils.c` as `G` with note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.
- **Confirmed:** `class G` is accurate for `xswait` (`xswait_xswatch_callback:64-80`), which reads xenstore nodes writable by an untrusted guest (`/local/domain/<id>/control/shutdown` during `xl shutdown -F`), a PV64 Linux stub domain (`device-model/<id>/state` during HVM startup), and a driver domain (`sys-net`/`sys-usb` backend `state`/`be_path` during device attach/detach).
- **Inaccuracies in the note:**
  1. `libxl_aoutils.c` does **not** read QMP replies (QMP JSON handling is in `libxl_qmp.c`).
  2. `libxl__kill_xs_path` (`:630-659`) only reads dom0-writable-only xenstore nodes (`/local/domain/<id>/image/{device-model-pid,qmp-proxy-pid}` with `roperm` and `libxl/<id>/qdisk-backend-pid` with `noperm`); guests, stubdoms, and driver domains cannot write to them.
  3. 12 of 27 functions (`datacopier` runtime functions, `openpty`, and `libxl__kill`) are unreachable under Qubes OS defaults because Qubes does not run dom0 PV bootloaders (`pygrub`) or Xen save/restore/migration/COLO streams.

## Leads by Confidence

### Medium trigger / Medium defect (guest, stubdom, or driver-domain reachable)
- **X44-0213-01** (`tools/libs/light/libxl_aoutils.c:75`, `xswait_xswatch_callback`) — `defect: medium`, `trigger under Qubes defaults: medium`. Allocates guest/stubdom/driver-domain xenstore reads onto `EGC_GC` with a synchronous `xs_read` per watch event (without filtering `event_path` or freeing `data` in a nested GC) inside `watchfd_callback`'s unbounded `for (;;)` loop under `CTX_LOCK` (`libxl_event.c:689-756`), causing $O(k^2)$ `libxl__ptr_add` scanning (`libxl_internal.c:56-61`), unbounded `egc->gc` growth, and potential `xswait` timeout bypass / dom0 toolstack (`libvirtd`/`xl`) hang or OOM. Identical in `r43` and upstream `dev-qubes` `HEAD`.

### Low trigger / High defect (dom0-only error path; clear bug)
- **X44-0213-02** (`tools/libs/light/libxl_aoutils.c:597`, `libxl__async_exec_start`) — `defect: high`, `trigger under Qubes defaults: low`. Fails to call `libxl__ev_time_deregister(gc, &aes->time)` when `libxl__ev_child_fork` returns `-1`, immediately tripping `assert(time_inuse == child_inuse)` in `libxl__async_exec_inuse` from `device_hotplug_clean` (`libxl_device.c:1460`) and/or leaving a dangling timer registration (UAF + assert in `async_exec_timeout:538`). Not directly triggerable by an untrusted domain; noted as a clear dom0 error-path bug. Identical in `r43` and upstream `dev-qubes` `HEAD`.

## Model Record (from session transcript)
- **Source review, caller/variant analysis, duplicate search, checklist, findings, summary:** `ai-gateway/gemini/gemini-4-neon` (reasoning `xhigh`; verified from `PI_SESSION_FILE`, no fallback models used).
- No fix code, PoC code, or public prose was written in this source-review-only lane.
