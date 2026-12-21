# Findings — Chunk X44-0237 (`tools/libs/light/libxl_json.c:1487-1745`, tree `r44`)

## LEAD X44-0237-01 | tools/libs/light/libxl_json.c:1565 | unbounded pretty-print amplification and abort-on-OOM allocation in libxl__json_object_to_json on untrusted QMP replies

### Attacker path and call chain
1. Attacker controls QEMU (or the stubdomain userspace) inside a PV64 Linux stub domain serving an HVM qube (`qubes-vmm-xen-stubdom-linux/rootfs/init:191,212`), which exposes QEMU's QMP socket `/tmp/qemu.qmp` over vchan via `vchan-socket-proxy --mode=server`.
2. Dom0 `libxl` spawns the dom0 end of `vchan-socket-proxy` on `/var/run/xen/qmp-libxl-<guest_domid>` (`tools/libs/light/libxl_dm.c:2423-2450`) and connects via `libxl__ev_qmp_send()` (`tools/libs/light/libxl_qmp.c:1928` -> `1375`) during normal HVM lifecycle operations: startup postconfig `query-status`/`query-chardev`/`query-vnc` (`libxl_dm.c:3011,3169,3245`), PCI attach/detach `device_add`/`query-pci` (`libxl_pci.c:1149,1184,1930,1969`), suspend/resume `stop`/`cont` (`libxl_qmp.c:1036`, `libxl_dom_suspend.c:624`), CD-ROM/USB operations, and domain destroy `quit` (`libxl_dm.c:2864`).
3. Dom0's event loop invokes `qmp_ev_fd_callback()` (`libxl_qmp.c:1477`) -> `qmp_ev_callback_readable()` (`libxl_qmp.c:1569-1645`), which grows `ev->rx_buf` via `newsize = ev->rx_buf_size * 2 + QMP_RECEIVE_BUFFER_SIZE` (`libxl_qmp.c:1610`) up to `1,044,480` bytes (under `QMP_MAX_SIZE_RX_BUF = MB(1)` at `libxl_qmp.c:93,1612`) and reads the attacker's QMP bytes (`libxl_qmp.c:1622`).
4. `qmp_ev_get_next_msg()` (`libxl_qmp.c:1650-1693`) locates `"\r\n"` (`1669`) and parses up to `1,044,478` bytes with `libxl__json_parse(gc, ev->rx_buf)` (`1678`), using yajl v2 (`YAJL_MAX_DEPTH = 128`, `/usr/include/yajl/yajl_common.h:26`).
5. `qmp_ev_handle_message()` (`libxl_qmp.c:1699-1851`) logs any message with an invalid top-level type (`LIBXL__QMP_MESSAGE_TYPE_INVALID` at `libxl_qmp.c:1841-1843`), an unexpected `"id"` (`1802-1805`), an error during capability negotiation (`1811-1814`), or an unexpected state (`1832`) via `LOGD(ERROR, ..., JSON(resp))`. Likewise, QMP response callbacks log malformed replies via `JSON(response)` at `libxl_dm.c:3107` (`query-status`, `LOGD(DEBUG)`), `libxl_dm.c:3253` (`query-chardev`, `LOGD(ERROR)`), `libxl_dm.c:3317` (`query-vnc`, `LOGD(ERROR)`), and `libxl_pci.c:1287` (`query-pci`, `LOGD(ERROR)`).
6. `JSON(o)` (`tools/libs/light/libxl_internal.h:2272-2273`) expands directly to `libxl__json_object_to_json(gc, (o))`, entering `tools/libs/light/libxl_json.c:1529-1583`.

### Attacker-controlled values, missing checks, and consequences
The attacker controls the entire JSON structure of the QMP reply up to `1,044,478` bytes and nesting depth up to `YAJL_MAX_DEPTH = 128`.

Quoted code in `tools/libs/light/libxl_json.c:1529-1583`:
```c
char *libxl__json_object_to_json(libxl__gc *gc,
                                 const libxl__json_object *args)
{
#ifdef HAVE_LIBJSONC
...
    buf = json_object_to_json_string_ext(root, JSON_C_TO_STRING_PRETTY);
    if (!buf)
        goto out;

    ret = libxl__strdup(gc, buf);
...
#elif defined(HAVE_LIBYAJL)
    const unsigned char *buf;
    libxl_yajl_length len;
    yajl_gen_status s;
    yajl_gen hand;
    char *ret = NULL;
    int rc;

    if (!args)
        return NULL;

    hand = libxl_yajl_gen_alloc(NULL);
    if (!hand)
        return NULL;

    rc = libxl__json_object_to_yajl_gen(gc, hand, args);
    if (rc)
        goto out;

    s = yajl_gen_get_buf(hand, &buf, &len);
    if (s)
        goto out;

    ret = libxl__strndup(gc, (const char *)buf, len);

out:
    yajl_gen_free(hand);
    return ret;
#endif
}
```

And `tools/include/libxl_json.h:83-90`:
```c
static inline yajl_gen libxl_yajl_gen_alloc(const yajl_alloc_funcs *allocFuncs)
{
    yajl_gen g;
    g = yajl_gen_alloc(allocFuncs);
    if (g)
        yajl_gen_config(g, yajl_gen_beautify, 1);
    return g;
}
```

And `tools/libs/light/libxl_internal.c:190-203` (`libxl__strndup`) and `libxl_internal.c:21-39` (`libxl__alloc_failed`):
```c
char *libxl__strndup(libxl__gc *gc, const char *c, size_t n)
{
    ...
    s = strndup(c, n);
    if (!s) libxl__alloc_failed(CTX, __func__, n, 1);
    ...
}
/* libxl__alloc_failed() logs FATAL ERROR and calls abort() at line 39. */
```

Missing/wrong checks in `libxl__json_object_to_json()`:
1. `libxl_yajl_gen_alloc(NULL)` (`libxl_json.c:1565`) enables `yajl_gen_beautify = 1` (default 4 spaces per nesting level, `/usr/include/yajl/yajl_gen.h:75`) without disabling it (unlike `qmp_prepare_cmd()` at `libxl_qmp.c:546`, which explicitly calls `yajl_gen_config(hand, yajl_gen_beautify, 0)`), and the uncompiled `HAVE_LIBJSONC` branch (`1545`) likewise passes `JSON_C_TO_STRING_PRETTY`.
2. Neither `libxl__json_object_to_json()` nor `libxl__json_object_to_yajl_gen()` imposes any maximum output length cap even though `libxl__json_object_to_json()` has only one caller (`JSON(o)`), used exclusively for diagnostic logging of untrusted QMP messages.
3. Line `1577` copies the full `len` bytes using `libxl__strndup()` (and `libxl__strdup()` at `1549`), which calls `libxl__alloc_failed()` -> `abort()` on OOM, instead of checking a cap or returning `NULL` gracefully like `libxl__object_to_json()` (`1509`) and letting `JSON(o)` (`libxl_internal.h:2272-2273`) substitute `"<invalid-json-object>"`.

Consequences:
- **shown:** A single `< 1 MiB` (`<= 1,044,478`-byte) QMP reply accepted by `QMP_MAX_SIZE_RX_BUF` containing deeply nested arrays (depth ~125-126, below `YAJL_MAX_DEPTH = 128`) filled with short elements (such as `~522,000` single-digit integers `0,` or `~348,000` empty arrays `[],`) expands by `4 * depth` (~500) bytes of indentation per line when pretty-printed by `yajl_gen`, producing ~250-350 MiB of output in `hand`'s buffer (backing allocation up to ~512 MiB) plus a second ~250-350 MiB copy in `libxl__strndup(gc, buf, len)` pinned on `ev->ao->gc` (`libxl_qmp.c:1718`) until the async operation ends.
- **shown:** `LOGD(ERROR, ...)` -> `libxl__logv()` (`libxl_internal.c:230-244`) calls `vasprintf(&base, fmt, ap)`, creating a third ~250-350 MiB allocation and forwarding the entire ~250-350 MiB string to `xtl_log()` (dom0's libvirt/libxl log file).
- **shown:** If `strndup()` fails under dom0 memory pressure (for example on a 4 GiB Qubes dom0 or across concurrent/repeated HVM QMP calls), `libxl__strndup()` calls `libxl__alloc_failed()` -> `abort()` (`libxl_internal.c:39`), terminating the dom0 toolstack process (`libvirtd`/`virtxend`) that manages all qubes.
- **inferred:** Repeated QMP exchanges (or several HVM stubdomains triggering this concurrently) can exhaust dom0 RAM (triggering OOM kills in dom0) or fill dom0's root filesystem via `/var/log/libvirt/libxl/libxl-driver.log` (depends on libvirt's `xentoollog` sink truncation/rotation settings, which were not verified in libvirt upstream source).

### Preconditions under Qubes defaults and unknowns
- Requires a compromised QEMU process or userspace inside a PV64 Linux stub domain attached to an HVM qube (part of the stated threat model; Qubes runs `sys-net`, `sys-usb`, and all HVM qubes with a Linux stub domain by default).
- Does not require any special Qubes config, debug flag, or XSM policy; `LOGD(ERROR, ..., JSON(resp))` at `libxl_qmp.c:1805,1814,1832,1843` executes unconditionally on any QMP command initiated by dom0 (`query-chardev`, `query-vnc`, `query-pci`, `device_add`, `stop`, `cont`, `quit`, etc.).
- XSM is off under Qubes defaults (and this is dom0 userspace, not gated by XSM).
- **Unknowns not established from source alone:**
  - Exact maximum nesting depth accepted simultaneously by both `yajl_parse` and `yajl_gen` in Fedora 41's packaged `libyajl` 2.1.0 (e.g., whether the boundary is 126 or 127; depth 125 is safely below `YAJL_MAX_DEPTH = 128`).
  - Whether `libvirt`'s `libxlLogger` (`xentoollog_logger` callback in `libvirt`) truncates single log lines or writes the full ~250-350 MiB string to disk in `/var/log/libvirt/libxl/libxl-driver.log`, and whether `libyajl`'s internal `yajl_buf_ensure_available()` handles `realloc()` failure cleanly or crashes before `libxl__strndup()` is reached.

### Decisive observation for a lab test
Connect a test QMP endpoint (or a throwaway HVM stubdomain's QMP proxy) to dom0 `libxl`, wait for a normal dom0 QMP interaction, and reply with a single `< 1 MiB` (`< 1,044,480`-byte) valid JSON message with ~125 levels of array nesting containing ~500,000 scalar integer elements terminated by `\r\n` (which lacks a valid QMP top-level key and hits `libxl_qmp.c:1841-1843`). Observe:
1. Dom0 `libxl` / `virtxend` RSS spiking by several hundred MiB (expected ~750 MiB to >1 GiB peak across the JSON tree, `yajl_gen` buffer, `libxl__strndup` GC copy, and `vasprintf` log buffer) from a single `< 1 MiB` message;
2. Whether `/var/log/libvirt/libxl/libxl-driver.log` grows by ~250+ MiB from that single message; and
3. Under constrained memory (`ulimit -v` / cgroup memory limit in a test harness or low-free-RAM dom0), whether `libxl__strndup()` invokes `libxl__alloc_failed()` and terminates the dom0 process with `SIGABRT` (`libxl: FATAL ERROR: memory allocation failure`).

### Duplicate search
- **Newest upstream Xen (`ssh aws`, `/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`):**
  - `git log -L 1529,1583:tools/libs/light/libxl_json.c --no-patch --oneline`:
    - `3539308d82` `tools/libxl: avoid freeing stack rubble in libxl__json_object_to_json()` (only initializes `root = NULL` in json-c branch)
    - `75fa670e58` `libxl: Convert libxl__json_object_to_json() to json_object` (added `#ifdef HAVE_LIBJSONC` branch with `JSON_C_TO_STRING_PRETTY` + `libxl__strdup`)
    - `7fbaf06d2d` `libxl_json: libxl__json_object_to_json` (original yajl implementation, 2018-05-25)
  - Lines `1529-1583` in upstream HEAD `119f9b8f47` are identical to `r44`; not fixed upstream.
- **`xsa-history.tsv`:** no XSA entries for `tools/libs/light/libxl_json.c` (`-`). Adjacent `libxl_qmp.c` XSAs (XSA-131, XSA-258) are unrelated.
- **Tracker grep (`ssh aws`, `/srv/qubes-lab/tracker`):** no entry reports this defect. `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:34,183-187,223` reports only legacy `qmp_next()` (`C-03`) and notes that `ev_qmp` enforces `QMP_MAX_SIZE_RX_BUF = 1 MiB`, without noting the >250x pretty-print amplification and `abort()`-on-OOM in `libxl__json_object_to_json()`.

### Comparison with `r43`
- `r43` (`/srv/lanes/xenwave/trees/r43/tools/libs/light/libxl_json.c:1021-1051`) contains the exact same yajl implementation (lines `1021-1051` are byte-for-byte identical to `r44` lines `1555-1581`, lacking only the `#ifdef HAVE_LIBJSONC` branch which is not built in Qubes anyway). Both Qubes OS 4.3 (`r43`) and 4.4 (`r44`) are affected.

### Variants (`xenidx.py`)
1. `xenidx.py similar r44:tools/libs/light/libxl_json.c:libxl__json_object_to_json -k 15`:
   - `libxl__object_to_json` (`libxl_json.c:1489-1526` and unbuilt `1455-1486`): uses `libxl_yajl_gen_alloc(NULL)` (beautify on), but only serializes dom0-owned libxl IDL structs (`libxl__set_domain_configuration`, `xl`) and uses `strdup()` (returns `NULL` on OOM, no `abort()`). Not attacker-reachable.
   - `libxl__json_object_to_yajl_gen` (`libxl_json.c:991-1057`) and unbuilt `libxl__json_object_to_json_object` (`893-988`): recursive serializer helpers invoked by `libxl__json_object_to_json` (in chunk `X44-0236`); they also have no output-byte budget.
   - `libxl__json_parse` (`1359-1425`), `libxl__object_from_json` (`1618-1646`), `libxl__json_object_{alloc,free,append_to}` (`724-826`), `json_callback_string`/`null`, `libxl__string_*`: checked; none pretty-print untrusted QMP trees.
2. `xenidx.py query --tree r44 "serialize json object to pretty printed string and allocate unbounded buffer for logging QMP message" -k 15`:
   - `libxl_qmp.c:qmp_prepare_cmd` (`484-576`): formats dom0-originated QMP commands; explicitly disables beautify (`yajl_gen_config(hand, yajl_gen_beautify, 0)` at `546`, `JSON_C_TO_STRING_PLAIN` at `534`) and does not take untrusted input.
   - `libxl_qmp.c:qmp_send` (`610-633`), `qmp_send_prepare` (`578-608`): dom0-originated commands only.
   - `libxl_qmp.c:qmp_ev_get_next_msg` (`1650-1693`): calls `LOG_QMP("JSON object received: %s", JSON(o))` at `1688`, which is compiled out by default (`#ifdef DEBUG_QMP_CLIENT`, `libxl_qmp.c:82-86`), then passes `o` to `qmp_ev_handle_message` which reaches `libxl__json_object_to_json` unconditionally on error paths (`1805,1814,1832,1843`).
   - `libxl_qmp.c:hmp_callback` (`911-936`): copies a QMP `JSON_STRING` via `libxl__strdup(NOGC, ...)` (`926`), bounded by the 1 MiB input message (no 250x amplification) and only invoked by legacy `libxl__qmp_hmp()` (not used by Qubes defaults).

### Qubes defaults for features, modes, and parameters
- **HVM mode (`virt_mode = "hvm"`):** default in Qubes for every qube with assigned PCI devices (`sys-net` and `sys-usb` on every default Qubes install) per `qubes-core-admin/qubes/vm/qubesvm.py:261-268` (`_default_virt_mode`); optional for standalone/Windows HVMs; ordinary AppVMs without PCI default to `"pvh"`. Guest cannot change it.
- **Linux stub domain (`linux-stubdom`):** defaults to `True` for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:195-200` (`<emulator type="stubdom-linux"/>`). Guest cannot change it.
- **Stubdom QMP proxy (`vchan-socket-proxy`):** enabled unconditionally for Linux stubdomains in `qubes-vmm-xen-stubdom-linux/rootfs/init:191,212` and `tools/libs/light/libxl_dm.c:2423-2450` (with Qubes patches `0607`/`0608`). Guest cannot disable it; compromised stubdomain controls the server side.
- **JSON library (`HAVE_LIBYAJL` / `HAVE_YAJL_V2` vs `HAVE_LIBJSONC`):** Qubes `qubes-vmm-xen/xen.spec.in:202` sets `BuildRequires: yajl-devel` (no `json-c-devel`), so `tools/configure.ac:413-418` builds with `HAVE_LIBYAJL` (confirmed in `meta/r44/tools/dwarf-functions.tsv`). Note the unbuilt `HAVE_LIBJSONC` branch (`1545,1549`) shares the same defect (`JSON_C_TO_STRING_PRETTY` + `libxl__strdup`). Guest cannot change it.
- **`QMP_MAX_SIZE_RX_BUF` (`1 MiB`) and `YAJL_MAX_DEPTH` (`128`):** compile-time constants in `libxl_qmp.c:93` and `/usr/include/yajl/yajl_common.h:26`. Guest cannot change them.
- **`DEBUG_QMP_CLIENT` (`LOG_QMP`):** off by default (`libxl_qmp.c:82-86`), so `libxl_qmp.c:1688` is compiled out; not required because `LOGD(ERROR, ..., JSON(resp))` at `libxl_qmp.c:1805,1814,1832,1843`, `libxl_dm.c:3253,3317`, and `libxl_pci.c:1287` are always enabled.
- **`libvirt` `libxlLogger` line limit / disk write behavior:** `unknown` (upstream libvirt source is not unpacked in `/srv/qubes-lab/repos/qubes-core-libvirt/`, only packaging patches).

### Ratings
- `defect: medium` — A log-only serializer whose sole caller (`JSON()`) handles untrusted QMP replies and already falls back safely on `NULL` enables pretty-print indentation with no length bound and uses abort-on-OOM `libxl__strndup()`, causing >250x memory/log amplification and a `libvirtd` `abort()` DoS rather than memory corruption or privilege escalation.
- `trigger under Qubes defaults: high` — Every default Qubes installation runs HVM qubes with a PV64 Linux stub domain (`sys-net`, `sys-usb`), dom0 `libxl` connects to their QMP proxy during standard startup/PCI/lifecycle operations, and a compromised QEMU in the stub domain directly controls the QMP reply bytes that hit `libxl_qmp.c:1843` or `1805`.

---

### Non-security dom0-only bugs noted (not leads under threat model)
- **`tools/libs/light/libxl_json.c:1727-1732` (`libxl__uint64_parse_json`):** Reached only via `libxl__object_from_json()` on dom0-owned userdata/restore JSON (`libxl_internal.c:535`, `xl_vmcontrol.c:850`), never on guest/stubdom/driver-domain data. In the `JSON_NUMBER` branch (`1719-1734`), `strtoull(s, NULL, 10)` (1) accepts a leading `'-'` sign on numbers `< LLONG_MIN` (stored as `JSON_NUMBER` by `json_callback_number` at `1126-1137`) and wraps them modulo `2^64` into a positive `uint64_t` instead of failing, (2) passes `endptr = NULL` so overflowing decimal/exponent strings (e.g., `1.5e999`) silently parse as their integer prefix (`1`), and (3) skips restoring `errno = saved_errno` on the `ERANGE` error return at `1730`. (Additionally, `idl.py:148,308` sets `json_parse_type = "JSON_INTEGER"` for `UInt(64)`, so generated struct-field lookups drop `JSON_NUMBER` values `> LLONG_MAX` before `libxl__uint64_parse_json` is called.)
- **`tools/libs/light/libxl_json.c:1649-1655` (`libxl__int_gen_jso`, not built in Qubes `r44`):** Under `#ifdef HAVE_LIBJSONC`, `gentypes.py:709,713` assigns `libxl__int_gen_jso(json_object **jso_r, int i)` to `idl.size_t` and `idl.uint32`, truncating/sign-converting values `> INT_MAX`. Not compiled in Qubes `r44` (`HAVE_LIBYAJL`) and dom0-only.
