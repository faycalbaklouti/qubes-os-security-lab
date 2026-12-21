# Findings: X44-0231

Chunk: `X44-0231` | Tree: `r44` | Files: `tools/libs/light/libxl_exec.c:1-398`, `tools/libs/light/libxl_internal.c:1-807`.

## LEAD X44-0231-01 | tools/libs/light/libxl_internal.c:56 | O(N^2) linear scan and unbounded growth in libxl__ptr_add under CTX_LOCK via stubdomain QMP JSON parsing

### Path from attacker to line
1. **Entry point:** A compromised PV64 Linux stubdomain (`dm_domid`, serving any HVM qube such as `sys-net` or `sys-usb`) writes QMP JSON bytes to its vchan (`qubes-vmm-xen-stubdom-linux/rootfs/init:212`, `vchan-socket-proxy --mode=server --reconnect-marker=1 --verbose 0 $device_model/qmp-vchan /tmp/qemu.qmp`), bridged to dom0's Unix QMP socket by dom0's `vchan-socket-proxy` spawned in `spawn_qmp_proxy` (`tools/libs/light/libxl_dm.c:2393-2450`, default binary `$bindir/vchan-socket-proxy` from `tools/configure.ac:216`).
2. **Dom0 QMP trigger:** Any dom0 `libxl`/`virtxend` operation issuing `libxl__ev_qmp_send` (`tools/libs/light/libxl_qmp.c:1928`) against the HVM qube — for example PCI passthrough attach/detach (`tools/libs/light/libxl_pci.c:1149,1184,1930,1969`), domain config retrieval (`tools/libs/light/libxl_domain.c:2413,2435`), vCPU online (`libxl_domain.c:1949`), USB/CDROM (`libxl_usb.c:382`, `libxl_disk.c:1069`), or resume (`libxl_dom_suspend.c:624`) — registers `qmp_ev_fd_callback` (`tools/libs/light/libxl_qmp.c:1393`).
3. **Call chain under `CTX_LOCK`:**
   - `libxl_osevent_occurred_fd` (`tools/libs/light/libxl_event.c:1505`, acquires `CTX_LOCK` at `:1509`, calls `fd_occurs` at `:1516`) [or `afterpoll_internal` at `libxl_event.c:1452` with `CTX_LOCK` already held]
   - `fd_occurs` (`tools/libs/light/libxl_event.c:1378`, invokes `efd->func` at `:1387`)
   - `qmp_ev_fd_callback` (`tools/libs/light/libxl_qmp.c:1431`, invokes `qmp_ev_callback_readable` at `:1477`)
   - `qmp_ev_callback_readable` (`tools/libs/light/libxl_qmp.c:1569`, binds `STATE_AO_GC(ev->ao)` at `:1586`, loops reading up to `QMP_MAX_SIZE_RX_BUF` = 1 MiB at `:1590-1643` and calls `qmp_ev_get_next_msg` at `:1595` and `qmp_ev_handle_message` at `:1602`)
   - `qmp_ev_get_next_msg` (`tools/libs/light/libxl_qmp.c:1650`, binds `STATE_AO_GC(ev->ao)` at `:1658`, calls `libxl__json_parse(gc, ev->rx_buf)` at `:1678`)
   - `libxl__json_parse` (`tools/libs/light/libxl_json.c:1359`, stores `yajl_ctx.gc = gc` at `:1379`, calls `yajl_parse` at `:1393` — confirmed `libyajl` build in `meta/r44/tools/dwarf-functions.tsv:2069` and `qubes-vmm-xen/xen.spec.in:202`)
   - `json_callback_null` / `json_callback_boolean` / `json_callback_number` / `json_callback_string` / `json_callback_map_key` / `json_callback_start_map` / `json_callback_start_array` (`tools/libs/light/libxl_json.c:1065-1252`)
   - `libxl__json_object_alloc(ctx->gc, ...)` (`tools/libs/light/libxl_json.c:724`, calls `libxl__zalloc(gc, sizeof(*obj))` at `:729`, and `flexarray_make(gc, 1, 1)` at `:734`)
   - `libxl__zalloc` (`tools/libs/light/libxl_internal.c:102`, calls `libxl__ptr_add(gc, ptr)` at `:107`)
   - `libxl__ptr_add` (`tools/libs/light/libxl_internal.c:45-74`)
4. **Secondary path (domain save, not default in Qubes):** `libxl_dom_save.c:199-223` iterates stubdom-writable `/local/domain/<dm_domid>/device-model/<domid>/physmap/*`, calling `GCSPRINTF` and `libxl__xs_read` (which calls `libxl__ptr_add` via `libxl_xshelp.c:145`) in a loop on the same `gc`.

### What the attacker controls and what goes wrong
The stubdomain controls the number of JSON values and the number of asynchronous QMP event messages sent over the QMP connection while dom0 awaits a command reply.

```c
// tools/libs/light/libxl_internal.c:45-74
void libxl__ptr_add(libxl__gc *gc, void *ptr)
{
    int i;

    if (!libxl__gc_is_real(gc))
        return;

    if (!ptr)
        return;

    /* fast case: we have space in the array for storing the pointer */
    for (i = 0; i < gc->alloc_maxsize; i++) {
        if (!gc->alloc_ptrs[i]) {
            gc->alloc_ptrs[i] = ptr;
            return;
        }
    }
    int new_maxsize = gc->alloc_maxsize * 2 + 25;
    assert(new_maxsize < INT_MAX / sizeof(void*) / 2);
    gc->alloc_ptrs = realloc(gc->alloc_ptrs, new_maxsize * sizeof(void *));
    if (!gc->alloc_ptrs)
        libxl__alloc_failed(CTX, __func__, new_maxsize, sizeof(void*));

    gc->alloc_ptrs[gc->alloc_maxsize++] = ptr;

    while (gc->alloc_maxsize < new_maxsize)
        gc->alloc_ptrs[gc->alloc_maxsize++] = 0;

    return;
}
```

```c
// tools/libs/light/libxl_qmp.c:1590-1606, 1837-1839
    while (1) {
        while (1) {
            libxl__json_object *o = NULL;

            /* parse rx buffer to find one json object */
            rc = qmp_ev_get_next_msg(egc, ev, &o);
            if (rc == ERROR_NOTFOUND)
                break;
            else if (rc)
                return rc;

            /* Must be last and return when the user callback is called */
            rc = qmp_ev_handle_message(egc, ev, o);
            if (rc)
                /* returns both rc values -ERROR_* and 1 */
                return rc;
        }
        ...
    case LIBXL__QMP_MESSAGE_TYPE_EVENT:
        /* Events are ignored */
        return 0;
```

Consequences:
- **Quadratic CPU exhaustion (`shown`):** `libxl__gc` (`tools/libs/light/libxl_internal.h:660-665`) tracks only `alloc_maxsize` and `alloc_ptrs`, with no next-free index or entry count. Every call to `libxl__ptr_add` linearly scans `gc->alloc_ptrs[0 .. gc->alloc_maxsize - 1]` from index `0`. Inserting `N` allocations into one `gc` performs `N*(N-1)/2` slot checks. Even a single valid QMP message within `QMP_MAX_SIZE_RX_BUF` (1 MiB; max grown `ev->rx_buf_size` is 1,044,480 bytes at `libxl_qmp.c:1609-1617`) containing roughly half a million scalar JSON tokens performs ~5e5 calls to `libxl__ptr_add` on `ev->ao->gc`, requiring >1e11 loop iterations (plus repeated linear scans in `libxl__realloc` at `libxl_internal.c:131-137` as `flexarray_grow` expands JSON arrays).
- **Unbounded GC accumulation across repeated QMP events (`shown`):** Because `qmp_ev_handle_message` ignores `LIBXL__QMP_MESSAGE_TYPE_EVENT` and returns `0` (`libxl_qmp.c:1837-1839`) without freeing objects allocated on `ev->ao->gc`, and `qmp_ev_callback_readable` stays in its `while (1)` read/parse loop, a stubdomain can keep appending JSON allocations to `ev->ao->gc` across arbitrary numbers of ignored events without hitting the single-message 1 MiB rx-buffer limit or returning from `libxl_osevent_occurred_fd`.
- **Dom0 toolstack abort (`shown`):** Continued accumulation in `ev->ao->gc` eventually exceeds `INT_MAX / sizeof(void*) / 2` (134,217,727 slots), hitting `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` (`libxl_internal.c:63`; `libxl` is compiled without `-DNDEBUG`), or exhausts dom0 memory and invokes `libxl__alloc_failed` -> `abort()` (`libxl_internal.c:66,39`).
- **Process-wide dom0 `virtxend`/`libvirtd` lockup (`inferred`):** Because `libxl_osevent_occurred_fd` holds the global `CTX_LOCK` (`libxl_event.c:1509`) for the entire duration of `qmp_ev_callback_readable`, the quadratic CPU stall blocks all concurrent `libxl` operations for every domain managed by that daemon, and `abort()` terminates the daemon process.

### Preconditions under Qubes defaults and unknowns
- **Domain type:** Any HVM qube with a PV64 Linux stubdomain (`sys-net`, `sys-usb`, Windows/HVM qubes). PVH AppVMs have no stubdomain or QMP socket and cannot reach this path.
- **Triggering action:** Dom0 initiates a QMP command to the stubdomain (e.g., PCI device attach during `sys-net`/`sys-usb` start, PCI/USB/CDROM attach or detach, domain config query, or suspend/resume).
- **XSM:** Off under Qubes defaults (dummy policy); the path is over the stubdomain's own QMP vchan, not a hypercall.
- **Not established:** Exact byte-level buffering/backpressure behavior of Qubes' `vchan-socket-proxy` binary (its source file was not located in `/srv/qubes-lab/repos/qubes-core-vchan-xen/vchan/`, though it is a generic vchan-to-Unix-socket byte forwarder invoked with `--reconnect-marker=1` in `libxl_dm.c:2425` and `qubes-vmm-xen-stubdom-linux/rootfs/init:212`).

### Decisive observation for a lab test
Run an HVM qube with its default Linux stubdomain and trigger a standard dom0 QMP operation (such as PCI attach/detach or `virsh dumpxml`/config query) while observing the dom0 `virtxend`/`libxl` process when the stubdomain responds with a single valid QMP message near the 1 MiB `QMP_MAX_SIZE_RX_BUF` limit containing many small scalar JSON elements, or a sequence of valid QMP event messages. Look for: (1) sustained 100% single-core CPU usage inside `libxl__ptr_add` in dom0 while `CTX_LOCK` blocks unrelated dom0 `libxl`/`virsh` calls for other qubes for tens of seconds or longer, and (2) monotonic growth of `ev->ao->gc.alloc_maxsize` and RSS across ignored QMP event messages without freeing memory until timeout, `assert()` failure at `libxl_internal.c:63`, or `abort()` in `libxl__alloc_failed`.

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** `git log -n 5 --oneline -L 45,74:tools/libs/light/libxl_internal.c` shows the last change to `libxl__ptr_add` was `3c8ec17b26` ("libxl: Move gc_is_real to libxl_internal.h."); the linear scan `for (i = 0; i < gc->alloc_maxsize; i++)` and `assert` are unchanged in 4.23-unstable.
- **`xsa-history.tsv`:** No historical XSAs touch `tools/libs/light/libxl_internal.c` (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** Grep for `libxl__ptr_add` found only `chunks/X44-0231.tsv` (no prior advisory, proof, or issue).

### r43 comparison
`diff -u trees/r43/tools/libs/light/libxl_internal.c trees/r44/tools/libs/light/libxl_internal.c` shows `libxl__ptr_add` is byte-for-byte identical in `r43` (Xen 4.19.6) and `r44` (Xen 4.22.0).

### Variants
- `xenidx.py similar r44:tools/libs/light/libxl_internal.c:libxl__ptr_add -k 10`:
  - `tools/libs/light/libxl_internal.c:libxl__realloc` (rank 2, lines 120–141): performs the same `O(N)` linear scan over `gc->alloc_ptrs[0 .. alloc_maxsize-1]` whenever `realloc` moves an allocation (compounding this defect during `flexarray_grow` on large JSON arrays and `ev->rx_buf` growth).
  - `libxl__malloc`, `libxl__calloc`, `libxl__zalloc`, `libxl__free_all` (ranks 3–5, 9): wrappers/teardown delegating to `libxl__ptr_add` or freeing once in `O(N)`.
  - `libxl_bitmap_copy_alloc`, `_xrealloc_array`, `_xrealloc`, `_talloc_realloc` (ranks 6–8, 10): do not use a linear-scan pointer table.
- `xenidx.py query --tree r44 "linear scan over dynamically growing array of pointers to find free slot" -k 10`:
  - `tools/libs/light/libxl_event.c:libxl__watch_slot_contents` (rank 3, lines 640–670): uses an intrusive `XEN_SLIST` free list (O(1) slot lookup, not linear scan).
  - `xen/arch/x86/irq.c:get_free_pirqs`/`get_free_pirq`, `xfree`, `FIND_SUITABLE_BLOCK`, `acpi_os_free_memory`: unrelated hypervisor/allocator functions; none shares the O(N^2) gc table bug.

### Optional features, modes, and parameters
- **Linux stubdomain (`device_model_stubdomain` + `qemu-xen`):** Enabled by default for all HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:195-197` (`vm.features.check_with_template('linux-stubdom', True)` -> `<emulator type="stubdom-linux">`). Guest cannot change it (controlled by dom0 libvirt XML).
- **QMP proxy (`STUBDOM_QMP_PROXY_PATH`):** Defaults to `$bindir/vchan-socket-proxy` (`tools/configure.ac:216`), spawned automatically for Linux stubdomains in `libxl_dm.c:2393-2450`. Guest cannot disable or change it.
- **JSON parser (`USE_LIBYAJL_PARSER`):** `qubes-vmm-xen/xen.spec.in:202` builds with `yajl-devel` (confirmed by `meta/r44/tools/dwarf-functions.tsv:2069`). Guest cannot change it; note `USE_LIBJSONC_PARSER` (`libxl_json.c:1299-1388`) also allocates every JSON node via `libxl__json_object_alloc(ctx->gc, ...)` -> `libxl__ptr_add`.
- **Assertions enabled (`NDEBUG` unset):** `libxl` is compiled without `-DNDEBUG` in Qubes `qubes-vmm-xen`. Guest cannot change it.
- **Legacy `qmp_next` (`libxl_qmp.c:396-482`) vs async `libxl__ev_qmp_send`:** Qubes `libxl` PCI/USB/CDROM/config paths use async `libxl__ev_qmp_send` (`libxl_pci.c:1149`, `libxl_domain.c:2413`). Guest cannot choose the API path.

### Ratings
- `defect: high` — `libxl__ptr_add` linearly rescans `gc->alloc_ptrs` from index 0 on every allocation instead of tracking a next-free index, yielding unambiguous O(N^2) time complexity, and when paired with `qmp_ev_callback_readable` ignoring QMP events without clearing `ev->ao->gc`, allows unbounded growth to `assert()`/`abort()` under `CTX_LOCK`.
- `trigger under Qubes defaults: high` — Default HVM qubes (`sys-net`, `sys-usb`) run a Linux stubdomain connected to dom0 `libxl` over QMP via `vchan-socket-proxy`, and standard dom0 operations (PCI passthrough on boot/attach/detach, config retrieval) directly reach `qmp_ev_callback_readable` -> `libxl__json_parse` -> `libxl__ptr_add` under `CTX_LOCK`.

---

## LEAD X44-0231-02 | tools/libs/light/libxl_internal.c:231 | Uninitialized stack buffers fileline and domain passed to xtl_log on vasprintf failure in libxl__logv

### Path from attacker to line
1. **Entry point:** Any `libxl` logging call (`LOG`, `LOGD`, `LOGE`, `LOGED`, `LIBXL__LOG`) invoked while handling guest/stubdom/driver-domain input (e.g., QMP error/protocol logging in `tools/libs/light/libxl_qmp.c:1681,1803,1832,1842`) or during memory exhaustion (`libxl__alloc_failed` at `tools/libs/light/libxl_internal.c:27,32`, reachable via `LEAD X44-0231-01`).
2. **Call chain:**
   - Caller `LOG*` macro / `libxl__alloc_failed` (`tools/libs/light/libxl_internal.c:27,32`)
   - `libxl__log` (`tools/libs/light/libxl_internal.c:249`, calls `libxl__logv` at `:255`)
   - `libxl__logv` (`tools/libs/light/libxl_internal.c:215-247`, `vasprintf` failure jump at `:231` -> `xtl_log` at `:241-244`)

### What the attacker controls and what goes wrong
If dom0 is under memory exhaustion (for example induced by a stubdomain via `LEAD X44-0231-01`, or any condition causing `vasprintf()` to return `< 0`), `libxl__logv` takes the error branch at line 231 before initializing `fileline` or `domain`.

```c
// tools/libs/light/libxl_internal.c:222-246
    char *enomem = "[out of memory formatting log message]";
    char *base = NULL;
    int rc, esave;
    char fileline[256];
    char domain[256];

    esave = errno;

    rc = vasprintf(&base, fmt, ap);
    if (rc<0) { base = enomem; goto x; }

    fileline[0] = 0;
    if (file) snprintf(fileline, sizeof(fileline), "%s:%d",file,line);
    fileline[sizeof(fileline)-1] = 0;

    domain[0] = 0;
    if (libxl_domid_valid_guest(domid))
        snprintf(domain, sizeof(domain), "Domain %"PRIu32":", domid);
 x:
    xtl_log(ctx->lg, msglevel, errnoval, "libxl",
            "%s%s%s%s%s" "%s",
            fileline, func&&file?":":"", func?func:"", func||file?": ":"",
            domain, base);
    if (base != enomem) free(base);
    errno = esave;
```

Consequences:
- **Uninitialized stack read passed to `%s` (`shown`):** `goto x;` at line 231 jumps past both `fileline[0] = 0;` (line 233) and `domain[0] = 0;` (line 237). Lines 241–244 then pass the uninitialized stack arrays `fileline` and `domain` as `%s` arguments to `xtl_log` (undefined behavior, even on the exact OOM path from `libxl__alloc_failed` noted in the comment on lines 219–221).
- **Potential stack out-of-bounds read / SIGSEGV or garbage in dom0 logs (`inferred`):** If either 256-byte uninitialized stack buffer lacks a NUL byte, `xtl_log`'s formatting scans beyond the buffer into adjacent stack frames (out-of-bounds read or crash); otherwise arbitrary prior stack contents are emitted into dom0 logs (not readable by untrusted domains).

### Preconditions under Qubes defaults and unknowns
- **Domain type:** Any domain capable of triggering a `libxl` log call when dom0 `vasprintf` fails (`ENOMEM`); in practice requires dom0 memory exhaustion or a low-memory fault (e.g., paired with `LEAD X44-0231-01` from a stubdomain).
- **XSM:** Not applicable (dom0 userspace logging).
- **Not established:** Whether any non-OOM condition on glibc can make `vasprintf` fail for `libxl`'s format strings (none of the checked callers uses `%ls`/`%lc` multibyte specifiers).

### Decisive observation for a lab test
Invoke `libxl__logv` (or any `libxl` call that logs) with `vasprintf` returning `-1` (e.g., under memory-limit injection or MSan/Valgrind) and observe `xtl_log` reading uninitialized bytes from `fileline` and `domain` (reported immediately by Valgrind/MSan, or producing non-empty garbage prefixes before `[out of memory formatting log message]`).

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** `git log -n 5 --oneline -L 215,247:tools/libs/light/libxl_internal.c` shows the last change was `c733b9e25c` ("libxl: modify libxl__logv() to only log valid domid values"); `goto x;` skipping `fileline[0] = 0` and `domain[0] = 0` remains unfixed in 4.23-unstable.
- **`xsa-history.tsv`:** No historical XSAs touch `tools/libs/light/libxl_internal.c` (`-`).
- **Tracker (`/srv/qubes-lab/tracker`):** Grep for `libxl__logv` found only `chunks/X44-0231.tsv` (no prior advisory, proof, or issue).

### r43 comparison
`diff -u trees/r43/tools/libs/light/libxl_internal.c trees/r44/tools/libs/light/libxl_internal.c` shows `libxl__logv` is byte-for-byte identical in `r43` and `r44`.

### Variants
- `xenidx.py similar r44:tools/libs/light/libxl_internal.c:libxl__logv -k 10`:
  - `libxl__log` (rank 2), `libxl__vsprintf` (rank 3), `libxl__xs_vprintf` (rank 4), `libxl__sprintf` (rank 5), `libxl__xs_printf` (rank 7), `elf_call_log_callback` (rank 8), `default_xprintf` (rank 9): none uses uninitialized stack buffers on error.
  - `tools/xenstored/utils.c:barf` (rank 6, lines 26–44): checks `if (bytes >= 0)` before logging `str` (safe).
- `xenidx.py query --tree r44 "goto error label skips initialization of stack buffer before logging or formatting" -k 10`:
  - Returned hypervisor error/trace helpers (`gunzip.c:error`, `tboot.c:tboot_s3_error`, `erst.c:erst_exec_goto`, `traps.c:show_trace`/`show_guest_stack`/`show_stack_overflow`/`show_stack`, `head.S:early_error`, `decompress.c:error`); none matches the `vasprintf` + skipped stack-array init pattern.

### Optional features, modes, and parameters
- **Logging (`libxl__logv`):** Always active in `libxl` / `virtxend` in dom0 under Qubes defaults (no optional feature required). Guest cannot change it.

### Ratings
- `defect: high` — Unambiguous use of two uninitialized 256-byte stack buffers (`fileline`, `domain`) passed as `%s` to `xtl_log` whenever `vasprintf` returns `< 0`, directly breaking the intended OOM fallback path.
- `trigger under Qubes defaults: low` — Requires `vasprintf` to fail (dom0 OOM) during a `libxl` log call; dom0 logs are not exposed to guests, and if reached via `libxl__alloc_failed` the process aborts immediately afterward regardless.
