# Findings — X44-0236 (`tools/libs/light/libxl_json.c:1-1486`, tree `r44`)

## LEAD X44-0236-01 | tools/libs/light/libxl_json.c:1379 | Unbounded gc-tracked JSON allocations cause O(N^2) CPU stall and ao->gc exhaustion on stubdom QMP replies

- **Path from attacker to line:**
  1. Compromised QEMU running inside an HVM qube's PV64 Linux stub domain (for example `sys-net-dm`, `sys-usb-dm`, or any HVM AppVM's `-dm`) writes a `\r\n`-terminated JSON message to its QMP vchan, bridged by `vchan-socket-proxy` (`tools/libs/light/libxl_dm.c:2393-2445`) to dom0 Unix socket `/var/run/xen/qmp-libxl-<domid>`.
  2. Dom0 toolstack (`libvirtd` linked against `libxenlight.so`) polls the QMP socket fd and enters `libxl_osevent_occurred_fd` (`tools/libs/light/libxl_event.c:1505`), which acquires `CTX_LOCK` (`tools/libs/light/libxl_event.c:1509`).
  3. Event dispatch invokes `qmp_ev_fd_readable` -> `qmp_ev_callback_readable` (`tools/libs/light/libxl_qmp.c:1477,1569`), which binds `gc` to the long-lived async operation GC via `STATE_AO_GC(ev->ao)` (`tools/libs/light/libxl_qmp.c:1586`) and reads up to `QMP_MAX_SIZE_RX_BUF` (1 MiB, `tools/libs/light/libxl_qmp.c:93,1610-1619`, max `rx_buf_size = 1,044,480` bytes) in a `while (1)` loop.
  4. `qmp_ev_get_next_msg` (`tools/libs/light/libxl_qmp.c:1650`) calls `libxl__json_parse(gc, ev->rx_buf)` (`tools/libs/light/libxl_qmp.c:1678`). (The legacy synchronous `qmp_next` at `tools/libs/light/libxl_qmp.c:465` also calls `libxl__json_parse(gc, s)` without even enforcing `QMP_MAX_SIZE_RX_BUF`.)
  5. `libxl__json_parse` (`tools/libs/light/libxl_json.c:1359`) sets `yajl_ctx.gc = gc` (`libxl_json.c:1379`), calls `libxl__yajl_alloc` without a NULL check (`libxl_json.c:1391`), and feeds the entire message to `yajl_parse` (`libxl_json.c:1393`).
  6. For every JSON token in the message, `json_callback_{start_map,start_array,map_key,string,number,null,boolean}` calls `libxl__json_object_alloc(ctx->gc, ...)` (`libxl_json.c:724-742`) and/or `libxl__zalloc` / `GCNEW`, which call `libxl__zalloc` (`libxl_internal.c:102`) and `flexarray_make(gc, 1, 1)` (`flexarray.c:28-38`) -> `libxl__ptr_add(gc, ptr)` (`libxl_internal.c:45-74`).

- **What the attacker controls and what goes wrong:**
  The stubdomain controls the full content and token density of every QMP message (up to `1,044,478` JSON bytes per message in `libxl__ev_qmp`), and can send arbitrarily many messages before replying to the pending QMP command by tagging them as QMP events (`{"event":...}`), which `qmp_ev_handle_message` ignores (`libxl_qmp.c:1837-1839`) while returning `0` so `qmp_ev_callback_readable` keeps reading on the same `ao->gc`.

  Quoted code (`tools/libs/light/libxl_json.c:724-741`, `1378-1396`, and `tools/libs/light/libxl_internal.c:45-73`):
  ```c
  libxl__json_object *libxl__json_object_alloc(libxl__gc *gc,
                                               libxl__json_node_type type)
  {
      libxl__json_object *obj;

      obj = libxl__zalloc(gc, sizeof(*obj));

      obj->type = type;

      if (type == JSON_MAP || type == JSON_ARRAY) {
          flexarray_t *array = flexarray_make(gc, 1, 1);
          if (type == JSON_MAP)
              obj->u.map = array;
          else
              obj->u.array = array;
      }

      return obj;
  }
  ```
  ```c
      memset(&yajl_ctx, 0, sizeof (yajl_ctx));
      yajl_ctx.gc = gc;
  ...
      if (yajl_ctx.hand == NULL) {
          yajl_ctx.hand = libxl__yajl_alloc(&callbacks, NULL, &yajl_ctx);
      }
      status = yajl_parse(yajl_ctx.hand, (const unsigned char *)s, strlen(s));
  ```
  ```c
  void libxl__ptr_add(libxl__gc *gc, void *ptr)
  {
      ...
      /* fast case: we have space in the array for storing the pointer */
      for (i = 0; i < gc->alloc_maxsize; i++) {
          if (!gc->alloc_ptrs[i]) {
              gc->alloc_ptrs[i] = ptr;
              return;
          }
      }
      int new_maxsize = gc->alloc_maxsize * 2 + 25;
      assert(new_maxsize < INT_MAX / sizeof(void*) / 2);
  ```

  Consequences:
  1. (`shown`) **Quadratic O(N^2) CPU hang in a single QMP message:** Neither `libxl__json_parse` nor `libxl__json_object_alloc` caps the number of JSON nodes or avoids per-object `gc` registration. Each empty object `{}` or empty array `[]` (3 bytes with separator) performs 3 separate `gc`-tracked allocations (`libxl__json_object`, `flexarray_t`, and `array->data`). A single `1,044,478`-byte array of empty objects holds `348,158` objects and performs `1,044,477` calls to `libxl__ptr_add` on `ao->gc`. Because `libxl__ptr_add` scans `gc->alloc_ptrs` linearly from index `0` on every call and nothing removes entries before `libxl__free_all`, parsing one 1 MiB message executes `N*(N-1)/2 ≈ 5.45 * 10^11` pointer comparisons synchronously inside `yajl_parse`.
  2. (`shown`) **Dom0 `CTX_LOCK` freeze and timeout starvation:** `libxl_osevent_occurred_fd` holds `CTX_LOCK` (`libxl_event.c:1509`) across `qmp_ev_callback_readable` -> `libxl__json_parse`. `libxl_osevent_occurred_timeout` also acquires `CTX_LOCK` (`libxl_event.c:1525`), so `LIBXL_QMP_CMD_TIMEOUT` cannot preempt or abort the stall while `yajl_parse` runs, and every other `libxl` call sharing that `libxl_ctx` blocks behind `CTX_LOCK`.
  3. (`shown`) **Unbounded `ao->gc` memory accumulation across ignored QMP events leading to `abort()`:** Because `libxl__json_parse` allocates onto the caller's `ao->gc` with no per-message sub-GC or cleanup, every `{"event":...}` message ignored by `qmp_ev_handle_message` (`libxl_qmp.c:1837-1839`) retains all of its allocated nodes and strings on `ao->gc` for the lifetime of the AO. Repeated 1 MiB event messages (e.g. a single large string value to avoid the O(N^2) CPU bottleneck, or many objects to compound both) grow dom0 `libvirtd` heap memory without bound until `libxl__alloc_failed` calls `abort()` (`libxl_internal.c:39`) or `libxl__ptr_add` hits `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` (`libxl_internal.c:63`).
  4. (`shown`) **Unchecked OOM NULL handle dereference:** `libxl__json_parse` does not check `yajl_ctx.hand == NULL` after `libxl__yajl_alloc` (`libxl_json.c:1391`), passing NULL to `yajl_parse` if `yajl_alloc` fails under memory pressure.
  5. (`inferred`) **Host-wide VM management DoS in dom0:** In `libvirtd` with the Xen `libxl` driver sharing `libxl_ctx` across domains, holding `CTX_LOCK` for minutes or crashing `libvirtd` via `abort()` disrupts VM lifecycle management (start, stop, device attach/detach) for all qubes on the host until `libvirtd` recovers or restarts. (Exact `libvirtd` per-driver vs per-domain `libxl_ctx` locking in Qubes' `qubes-core-libvirt` package was not inspected beyond spec/patches.)

- **Preconditions under Qubes defaults:**
  - Attacker controls code inside the PV64 Linux stub domain of any HVM qube (under Qubes OS defaults, `sys-net` and `sys-usb` are HVM domains because PCI passthrough forces `virt_mode == 'hvm'`, and any HVM AppVM/StandaloneVM runs a Linux stub domain).
  - Dom0 initiates any QMP command to that stub domain (happens automatically on every HVM boot via `query-status`, `query-chardev`, `query-vnc`, as well as on PCI/USB/CDROM attach/detach, suspend/resume, or shutdown).
  - XSM is off by default; this path is dom0 userspace QMP over vchan, independent of XSM.
  - Could not establish from this tree alone whether Qubes' `qubes-core-libvirt` shares a single `libxl_ctx` across all domains (maximizing cross-VM `CTX_LOCK` lockup) or isolates per-domain contexts, and exact wall-clock stall duration on target hardware (depends on CPU speed and L3 bandwidth for the ~8 MiB `alloc_ptrs` scan).

- **Decisive observation for a lab test:**
  Send a single ~1 MiB QMP reply consisting of ~348k empty objects (or a sequence of 1 MiB `{"event":"x","d":"..."}` replies) from a test stubdomain QMP endpoint while dom0 `libxl` waits on a QMP command (such as `query-status` during VM start). Observe: (1) dom0 `libxl`/`libvirtd` CPU pegged at 100% inside `libxl__ptr_add` for minutes during a single `libxl__json_parse` call, past `LIBXL_QMP_CMD_TIMEOUT`, while concurrent `libxl` operations on the same `libxl_ctx` stall on `CTX_LOCK`; and (2) monotonic RSS growth of `libvirtd` proportional to ignored event payload volume until `abort()` on OOM.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable): `git log -L :libxl__json_parse:tools/libs/light/libxl_json.c` shows latest commits `98cdab1679`, `7e95dab9eb`, `ee65792d93`; `git log -L :libxl__json_object_alloc:tools/libs/light/libxl_json.c` shows `cb78a973ef`, `7bb7e581a4`, `5fe37ba9c6`; `git log -L :libxl__ptr_add:tools/libs/light/libxl_internal.c` shows `3c8ec17b26`. Both `libxl_json.c:734,1379,1391` and `libxl_internal.c:56` are **unchanged and unfixed** in newest upstream.
  - `xsa-history.tsv`: no entries for `tools/libs/light/libxl_json.c` (`-`) or `tools/libs/light/libxl_internal.c` (`-`).
  - Tracker grep (`/srv/qubes-lab/tracker`): no advisories, issues, or prior findings mention `libxl__json_parse`, `libxl__json_object_alloc`, or `libxl__ptr_add` (only xen-devel mailing-list archive index entries for the 2025 json-c patches and xen-wave setup files).

- **Comparison with `r43`:**
  **Same code in `r43`** (`trees/r43/tools/libs/light/libxl_json.c:446-464` for `libxl__json_object_alloc` and `916-955` for `libxl__json_parse`; `r43` is YAJL-only with identical `yajl_ctx.gc = gc`, `flexarray_make(gc, 1, 1)`, and unchecked `libxl__yajl_alloc`).

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_json.c:libxl__json_parse -k 10` and `similar ...:libxl__json_object_alloc -k 10`:
    - `libxl__object_from_json` (`libxl_json.c:1618-1646`): calls `libxl__json_parse(gc, s)` on dom0 userdata only (trusted input).
    - `libxl__json_object_to_json_object` (`libxl_json.c:893-988`) and `jso_visiter` (`libxl_json.c:1299-1356`): `HAVE_LIBJSONC` path (`not-built` in Qubes r44), note `jso_visiter` calls the exact same `json_callback_*` -> `libxl__json_object_alloc(ctx->gc, ...)`, so switching to `json-c` later preserves the exact same O(N^2) `libxl__ptr_add` and `ao->gc` bug.
    - `libxl__string_list_parse_json`, `libxl__key_value_list_parse_json`, `libxl__bitmap_parse_json`: dom0-only userdata parsers.
  - `xenidx.py query --tree r44 "parse untrusted JSON or xenstore allocating many gc pointers in a loop" -k 10`: returned `libxl_json.c` parse helpers (all checked above).
  - Also inspected caller `libxl_qmp.c:440-478` (`qmp_next`): legacy QMP path lacks even the `QMP_MAX_SIZE_RX_BUF` cap on `incomplete`, compounding the same `libxl__json_parse(gc, s)` issue if reached.

- **Qubes defaults for optional features/modes:**
  - `virt_mode == "hvm"`: forced for any VM with PCI devices (`sys-net`, `sys-usb` by default in Qubes) and default for HVM qubes (`qubes-core-admin/qubes/vm/qubesvm.py:261-263`, `templates/libvirt/xen.xml:10,38,187`). Guest cannot change it.
  - `linux-stubdom` (`device_model_stubdomain = 1`): defaults to `True` for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196`, `qubes-core-admin/qubes/vm/qubesvm.py:2512`, `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch:86`). Guest cannot change it.
  - `vchan-socket-proxy` QMP proxy: compiled and enabled by default in Qubes (`qubes-vmm-xen/xen.spec.in:1042`, `tools/configure.ac:216`, `libxl_dm.c:2393`). Guest cannot change it.
  - `HAVE_LIBYAJL` vs `HAVE_LIBJSONC`: Qubes builds with `BuildRequires: yajl-devel` (`qubes-vmm-xen/xen.spec.in:202`), enabling `USE_LIBYAJL_PARSER`. Guest cannot change it.
  - `libvirtd` single vs per-domain `libxl_ctx`: `unknown` (not checked in `libvirt` C source outside xenwave tree).

- **Ratings:**
  - `defect: high` — `libxl__json_parse` directly exposes dom0's O(N^2) `libxl__ptr_add` allocator and long-lived `ao->gc` to unbounded untrusted JSON token counts and ignored QMP events with no cap and no per-message cleanup, plus an unchecked `libxl__yajl_alloc` NULL return.
  - `trigger under Qubes defaults: high` — Every HVM stub domain (`sys-net-dm`, `sys-usb-dm`, any HVM qube `-dm`) has direct write access to the QMP vchan read by dom0 `libxl__ev_qmp` on boot and device/lifecycle operations under default Qubes OS configuration.

---

## LEAD X44-0236-02 | tools/libs/light/libxl_json.c:991 | Beautified QMP JSON serialization lacks output cap, causing ~253x memory and log amplification under CTX_LOCK

- **Path from attacker to line:**
  1. Compromised QEMU in an HVM stub domain sends a `\r\n`-terminated QMP message (up to `1,044,478` JSON bytes) over vchan -> `vchan-socket-proxy` -> `/var/run/xen/qmp-libxl-<domid>`.
  2. `libxl_osevent_occurred_fd` (`libxl_event.c:1509`, holding `CTX_LOCK`) -> `qmp_ev_callback_readable` -> `qmp_ev_get_next_msg` (`libxl_qmp.c:1678`) parses the message via `libxl__json_parse`.
  3. `qmp_ev_handle_message` (`libxl_qmp.c:1699`) classifies the parsed object with `qmp_response_type(resp)` (`libxl_qmp.c:1724`). If the top-level JSON value is not a map (e.g. a deeply nested array), or has an unexpected `"id"` or invalid `"return"` shape, execution hits an unconditionally enabled `LOGD(ERROR, ...)` call passing `JSON(resp)` (`libxl_qmp.c:1805,1814,1832,1843`; also `libxl_dm.c:3107,3253,3317` and `libxl_pci.c:1287` for QMP command callbacks).
  4. `JSON(resp)` (`tools/libs/light/libxl_internal.h:2272-2273`) calls `libxl__json_object_to_json(gc, resp)` (`libxl_json.c:1529-1583`).
  5. `libxl__json_object_to_json` creates a `yajl_gen` handle via `libxl_yajl_gen_alloc(NULL)` (`libxl_json.c:1565`), which enables `yajl_gen_beautify = 1` (`tools/include/libxl_json.h:84`) with YAJL's default 4-space indentation string (`/usr/include/yajl/yajl_gen.h:76-80`), and calls `libxl__json_object_to_yajl_gen(gc, hand, args)` (`libxl_json.c:1569` -> `libxl_json.c:991-1057`).

- **What the attacker controls and what goes wrong:**
  The stubdomain controls both nesting depth (up to `YAJL_MAX_DEPTH = 128`, `/usr/include/yajl/yajl_common.h:26`) and leaf count (up to `~522,113` 1-byte numbers `0,` inside a 1 MiB message). Neither `libxl__json_object_to_yajl_gen` nor `libxl__json_object_to_json` disables beautification or enforces an output byte cap when formatting untrusted QMP objects for error logs.

  Quoted code (`tools/libs/light/libxl_json.c:1036-1050`, `tools/include/libxl_json.h:80-87`, and `tools/libs/light/libxl_json.c:1565-1580`):
  ```c
      case JSON_ARRAY: {
          libxl__json_object *node = NULL;

          rc = CONVERT_YAJL_GEN_TO_STATUS(yajl_gen_array_open(hand));
          if (rc != yajl_status_ok)
              return rc;
          for (idx = 0; idx < obj->u.array->count; idx++) {
              if (flexarray_get(obj->u.array, idx, (void**)&node) != 0)
                  break;
              rc = libxl__json_object_to_yajl_gen(gc, hand, node);
              if (rc != yajl_status_ok)
                  return rc;
          }
          return CONVERT_YAJL_GEN_TO_STATUS(yajl_gen_array_close(hand));
      }
  ```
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
  ```c
      rc = libxl__json_object_to_yajl_gen(gc, hand, args);
      if (rc)
          goto out;

      s = yajl_gen_get_buf(hand, &buf, &len);
      if (s)
          goto out;

      ret = libxl__strndup(gc, (const char *)buf, len);
  ```

  Consequences:
  1. (`shown`) **~253x memory amplification per QMP message:** At nesting depth `126` (`< YAJL_MAX_DEPTH = 128`), YAJL beautification emits `126 * 4 = 504` indentation spaces plus `0,\n` = `507` bytes for each 2-byte `0,` array element. A 1 MiB message (`522,113` zeros nested 126 levels deep) generates a `~264.7 MB` (~252 MiB) buffer inside `hand`, which `libxl__strndup(gc, ...)` (`libxl_json.c:1577`) duplicates onto `ao->gc` before `yajl_gen_free(hand)` (`1580`), peaking above `504 MiB` of RAM inside `libxl__json_object_to_json`.
  2. (`shown`) **Unbounded dom0 error-log amplification and second copy in `libxl__logv`:** `LOGD(ERROR, ...)` invokes `libxl__logv` (`libxl_internal.c:230`), which calls `vasprintf(&base, fmt, ap)` to allocate another `~252 MiB` formatted copy (again >`504 MiB` live alongside the `gc` copy) and passes the entire `~252 MiB` string to `xtl_log`, flooding dom0 log storage (`/var/log/libvirt/libxl/` or journald). (Note: `LOGD(DEBUG, ..., JSON(response))` at `libxl_dm.c:3107` also evaluates `JSON(response)` unconditionally before checking log level.)
  3. (`shown`) **Dom0 `libvirtd` OOM abort under `CTX_LOCK`:** If dom0 memory is constrained or multiple QMP errors occur concurrently across stubdomains (or even with smaller 200 KiB messages that avoid long O(N^2) parse delays while still expanding ~250x to ~50 MiB each), `libxl__strndup` calls `libxl__alloc_failed` -> `abort()` (`libxl_internal.c:39`), terminating `libvirtd`.

- **Preconditions under Qubes defaults:**
  - Attacker controls code in any HVM qube's PV64 Linux stub domain (`sys-net-dm`, `sys-usb-dm`, or HVM AppVM `-dm`) during any dom0 QMP interaction.
  - Triggered at default `XTL_ERROR` log level via `libxl_qmp.c:1842` (`LIBXL__QMP_MESSAGE_TYPE_INVALID`) or `libxl_qmp.c:1805` (unexpected `"id"`).
  - XSM is off by default; irrelevant to this dom0 userspace QMP path.
  - Note: in practice a 1 MiB payload with 522k leaves also incurs LEAD X44-0236-01's O(N^2) parse delay first; a smaller ~100–200 KiB payload at depth 126 finishes parsing in seconds and still produces ~25–50 MiB of beautified output and log spam per QMP connection attempt.

- **Decisive observation for a lab test:**
  Have a test stubdomain reply to `query-status` with a depth-126 nested JSON array of `50,000`–`100,000` single-digit integers (~100–200 KiB). Observe `libxl__json_object_to_json` / `libxl__json_object_to_yajl_gen` allocating ~25–50 MiB in `yajl_gen` + `libxl__strndup` + `vasprintf` (~250x input size) and writing a multi-tens-of-megabytes single line to the dom0 `libxl` error log.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L :libxl__json_object_to_yajl_gen:tools/libs/light/libxl_json.c` shows latest commits `a6fd4a1c55`, `043b1bc312`, `50f8537631`. Unfixed in newest upstream (and note the `HAVE_LIBJSONC` path at `libxl_json.c:1545` also passes `JSON_C_TO_STRING_PRETTY` with no output limit!).
  - `xsa-history.tsv`: no entries for `tools/libs/light/libxl_json.c` (`-`).
  - Tracker grep (`/srv/qubes-lab/tracker`): no advisories or prior issues mention `libxl__json_object_to_yajl_gen` or QMP JSON beautification amplification.

- **Comparison with `r43`:**
  **Same code in `r43`** (`trees/r43/tools/libs/light/libxl_json.c:614-680`, `1027-1052`, and `tools/include/libxl_json.h:80-87` with `yajl_gen_beautify = 1`).

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_json.c:libxl__json_object_to_yajl_gen -k 10`:
    - `libxl__json_object_to_json` (`libxl_json.c:1529-1583`, outside this chunk in X44-0237): calls `libxl_yajl_gen_alloc` (beautify enabled) and `libxl__json_object_to_yajl_gen`, and in its `not-built` `HAVE_LIBJSONC` branch passes `JSON_C_TO_STRING_PRETTY` (`1545`) with no size limit (same amplification class under `json-c` once enabled, except json-c uses 2-space indent -> ~127x).
    - `libxl__json_object_to_json_object` (`libxl_json.c:893-988`, `not-built`): recursive conversion without size cap; also omits NULL checks on `json_object_new_object()` (`936`) and `json_object_new_array_ext()` (`961`).
    - `libxl__object_to_json` (`1455-1486` `not-built`, `1489-1526` dom0-only) and `*_gen_json` helpers: dom0-only domain config serializers (not guest-reachable).
  - `xenidx.py query --tree r44 "serialize untrusted JSON object to pretty printed string for logging" -k 10`: returned `libxl__object_to_json`, `libxl__json_object_to_json`, and `libxl__json_object_to_json_object` (all checked above).

- **Qubes defaults for optional features/modes:**
  - `virt_mode == "hvm"`, `linux-stubdom` (`device_model_stubdomain = 1`), `vchan-socket-proxy`, and `HAVE_LIBYAJL`: same Qubes defaults as LEAD X44-0236-01 (`qubes-core-admin/templates/libvirt/xen.xml:196`, `qubes-vmm-xen/xen.spec.in:202,1042`, `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch:86`). Guest cannot change them.
  - `LIBXL__LOGGING_ENABLED`: unconditionally enabled at `tools/libs/light/libxl_internal.h:132`; `XTL_ERROR` logs are emitted by default. Guest cannot change it.

- **Ratings:**
  - `defect: high` — Unbounded pretty-print serialization of untrusted QMP JSON trees into dom0 error logs directly bypasses `QMP_MAX_SIZE_RX_BUF` with ~253x RAM and log amplification under `CTX_LOCK`.
  - `trigger under Qubes defaults: high` — Any compromised HVM stub domain (`sys-net-dm`, `sys-usb-dm`, HVM AppVM `-dm`) reaches `LOGD(ERROR, ..., JSON(resp))` on the very first unexpected QMP reply.

---

## LEAD X44-0236-03 | tools/libs/light/libxl_json.c:1114 | json_callback_number and is_decimal miss negative double overflow, stale ERANGE, and exponent numbers

- **Path from attacker to line:**
  1. Compromised QEMU in an HVM stub domain sends a QMP JSON message containing numeric tokens over vchan -> `vchan-socket-proxy` -> `/var/run/xen/qmp-libxl-<domid>`.
  2. `qmp_ev_callback_readable` -> `qmp_ev_get_next_msg` (`libxl_qmp.c:1678`, or legacy `qmp_next` at `libxl_qmp.c:465`) -> `libxl__json_parse` (`libxl_json.c:1393,1397`) -> YAJL `callbacks.yajl_number` (`libxl_json.c:1277`) -> `json_callback_number` (`libxl_json.c:1106`) -> `is_decimal` (`libxl_json.c:1096,1114`).

- **What the attacker controls and what goes wrong:**
  The stubdomain controls every JSON number token `(s, len)` in QMP messages. Three defects sit together in `is_decimal` and `json_callback_number`:

  Quoted code (`tools/libs/light/libxl_json.c:1096-1135`):
  ```c
  static bool is_decimal(const char *s, unsigned len)
  {
      const char *end = s + len;
      for (; s < end; s++) {
          if (*s == '.')
              return true;
      }
      return false;
  }

  static int json_callback_number(void *opaque, const char *s, libxl_yajl_length len)
  {
      libxl__yajl_ctx *ctx = opaque;
      libxl__json_object *obj = NULL;
      char *t = NULL;

      DEBUG_GEN_NUMBER(ctx, s, len);

      if (is_decimal(s, len)) {
          double d = strtod(s, NULL);

          if ((d == HUGE_VALF || d == HUGE_VALL) && errno == ERANGE) {
              goto error;
          }

          obj = libxl__json_object_alloc(ctx->gc, JSON_DOUBLE);
          obj->u.d = d;
      } else {
          long long i = strtoll(s, NULL, 10);

          if ((i == LLONG_MIN || i == LLONG_MAX) && errno == ERANGE) {
              goto error;
          }

          obj = libxl__json_object_alloc(ctx->gc, JSON_INTEGER);
          obj->u.i = i;
      }
  ```

  Consequences:
  1. (`shown`) **Negative double overflow stored as `-INFINITY` (`JSON_DOUBLE`), breaking serialization:** Line 1117 checks `d == HUGE_VALF || d == HUGE_VALL` (both `+INFINITY`, introduced by broken fix commit `9dc145a582` which replaced `d == HUGE_VAL || d == HUGE_VAL`) and never checks `-HUGE_VAL` (`-INFINITY`). For a valid JSON number such as `-1.0e500`, `strtod` returns `-HUGE_VAL` (`-INFINITY`) with `errno = ERANGE`, the check evaluates false, and `obj->type = JSON_DOUBLE; obj->u.d = -INFINITY` is stored. When `libxl__json_object_to_yajl_gen` later formats the object (`libxl_json.c:1009`), `yajl_gen_double` rejects `-INFINITY` with `yajl_gen_invalid_number` (`/usr/include/yajl/yajl_gen.h:126-127`), causing `JSON(resp)` to fail and return `"<invalid-json-object>"` (suppressing the entire malformed QMP reply from dom0 error logs).
  2. (`shown`) **Stale `errno == ERANGE` misclassifies valid `LLONG_MIN`/`LLONG_MAX` integers:** Neither `strtod` (`1115`) nor `strtoll` (`1124`) resets `errno = 0` before conversion (unlike `libxl__uint64_parse_json` at `libxl_json.c:1726` in the same file). If `errno` is already `ERANGE` (for example from a preceding overflowing integer or underflowing double like `1.0e-400` in the same JSON message), a subsequent valid `9223372036854775807` (`LLONG_MAX`) or `-9223372036854775808` (`LLONG_MIN`) trips line 1126 and is misclassified as `JSON_NUMBER` instead of `JSON_INTEGER`, making `libxl__json_map_get(..., JSON_INTEGER)` return `NULL`.
  3. (`shown`) **Exponent-only JSON numbers silently truncated and `len` truncated to 32-bit:** `is_decimal` (`1096-1104`) searches only for `'.'` and ignores `'e'`/`'E'`, so valid RFC 8259 JSON numbers like `1e5` or `1e500` take the `strtoll(s, NULL, 10)` branch and silently parse as `1` (`JSON_INTEGER`) instead of `100000` or `JSON_NUMBER`. `is_decimal` also narrows `libxl_yajl_length` (`size_t`) to `unsigned`.
  4. (`shown`) **Security impact under Qubes threat model is low:** A compromised stubdomain already controls the numeric values it sends over QMP; the observable cross-boundary effect is limited to suppressing `JSON(resp)` error-log rendering via `-1.0e500` and corrupting JSON number typing rather than memory corruption, privilege escalation, or host crash.

- **Preconditions under Qubes defaults:**
  - Attacker controls code in any HVM stub domain (`sys-net-dm`, `sys-usb-dm`, HVM AppVM `-dm`) replying over QMP.
  - No optional configuration required; active whenever QMP messages are parsed.

- **Decisive observation for a lab test:**
  Parse a QMP reply containing `-1.0e500`, `[1.0e-400, 9223372036854775807]`, and `1e5` through `libxl__json_parse` and format with `libxl__json_object_to_json`: `-1.0e500` becomes `JSON_DOUBLE` with `isinf(o->u.d)` and causes `libxl__json_object_to_json` to return `NULL` (`<invalid-json-object>`), `9223372036854775807` becomes `JSON_NUMBER` instead of `JSON_INTEGER`, and `1e5` becomes `JSON_INTEGER` with value `1`.

- **Duplicate search:**
  - Newest upstream `QubesOS/xen` (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L :json_callback_number:tools/libs/light/libxl_json.c` shows last modification was commit `9dc145a582` (2013, `libxl: correct strtod error check`), which changed `d == HUGE_VAL || d == HUGE_VAL` to `d == HUGE_VALF || d == HUGE_VALL`. Lines `1096`, `1114`, `1117`, `1124`, `1126` remain **unchanged and unfixed** in newest upstream.
  - `xsa-history.tsv`: no entries for `tools/libs/light/libxl_json.c` (`-`).
  - Tracker grep (`/srv/qubes-lab/tracker`): no advisories, issues, or prior findings mention `json_callback_number` or `is_decimal`.

- **Comparison with `r43`:**
  **Same code in `r43`** (`trees/r43/tools/libs/light/libxl_json.c:718-772`, identical `is_decimal`, `strtod` `HUGE_VALF || HUGE_VALL` check, and missing `errno = 0`; only `strncpy` vs `memcpy` at line 762 differs).

- **Variants:**
  - `xenidx.py similar r44:tools/libs/light/libxl_json.c:json_callback_number -k 10`:
    - `libxl__uint64_parse_json` (`libxl_json.c:1705-1737`): correctly saves/clears/restores `errno = 0` before `strtoull` (`1722-1732`), not affected by stale `errno`.
    - `libxl__int_parse_json` (`libxl_json.c:1658-1674`): reads already-parsed `JSON_INTEGER`, checks `INT_MIN..INT_MAX`, not affected.
    - `jso_visiter` (`libxl_json.c:1320-1328`, `not-built` `HAVE_LIBJSONC` path): converts `json_type_int`/`json_type_double` back to string and calls `json_callback_number`, so the same defects apply if `HAVE_LIBJSONC` is enabled.
  - `xenidx.py query --tree r44 "strtod or strtoll checking ERANGE without clearing errno or missing negative overflow" -k 10`:
    - Checked `tools/xenstored/core.c:2605-2615` (`get_optval_uint`): uses `strtoul` on dom0 CLI flags only, checks `val > INT_MAX` (on 64-bit `ULONG_MAX > INT_MAX` catches overflow without `errno`).
    - Remaining hits (`xen/lib/strtoll.c`, `xen/arch/x86/boot/cmdline.c`, `xen/arch/x86/dom0_build.c`, `xen/common/vsprintf.c`) are hypervisor `simple_strto*` implementations without `errno`.

- **Qubes defaults for optional features/modes:**
  - `virt_mode == "hvm"`, `linux-stubdom` (`device_model_stubdomain = 1`), `vchan-socket-proxy`, and `HAVE_LIBYAJL`: same Qubes defaults as LEAD X44-0236-01 (`qubes-core-admin/templates/libvirt/xen.xml:196`, `qubes-vmm-xen/xen.spec.in:202,1042`). Guest cannot change them.

- **Ratings:**
  - `defect: high` — Three clear, directly demonstrable parsing defects in `is_decimal` and `json_callback_number` (including an incomplete upstream fix `9dc145a582`).
  - `trigger under Qubes defaults: high` — Directly triggered by any stubdomain QMP reply containing numeric tokens, though security impact is minor (log suppression / misparsed numbers from an already-compromised stubdomain rather than crash or breakout).
