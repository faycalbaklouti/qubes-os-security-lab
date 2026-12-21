# Bug-Class Checklist — Chunk X44-0237 (`tools/libs/light/libxl_json.c:1487-1745`, tree `r44`)

Scope note check against `scope.tsv`:
- `scope.tsv` classifies `tools/libs/light/libxl_json.c` as `G` with note "QMP client and JSON parser for replies from QEMU in the stub domain".
- Checked all 11 functions in lines 1487-1745 against callers across `/srv/lanes/xenwave/trees/r44/tools/`:
  - `libxl_json.c` is the JSON helper library rather than the QMP client (`libxl_qmp.c`).
  - Only `libxl__json_object_to_json` (`libxl_json.c:1529-1583`) is reached on untrusted QMP replies from QEMU in a Linux stub domain, via the `JSON(o)` macro (`libxl_internal.h:2272-2273`) called from `libxl_qmp.c:1688,1805,1814,1832,1843,1893`, `libxl_dm.c:3107,3253,3317`, and `libxl_pci.c:1287`. PVH qubes have no QEMU device model and do not reach it.
  - Two functions (`libxl__uint64_gen_jso` at 1586-1592, `libxl__int_gen_jso` at 1649-1655) are compiled out under `#ifdef HAVE_LIBJSONC` because the Qubes `r44` build compiles with `HAVE_LIBYAJL`.
  - The remaining eight functions (`libxl__object_to_json` 1489-1526, `libxl__uint64_gen_json` 1596-1615, `libxl__object_from_json` 1618-1646, `libxl__int_parse_json` 1658-1674, `libxl__uint{8,16,32}_parse_json` 1681-1703, `libxl__uint64_parse_json` 1705-1737) are called only through generated libxl IDL `*_to_json` / `*_from_json` wrappers (`gentypes.py:536,649`) on dom0-owned domain configurations (`/var/lib/xen/userdata-*` via `libxl_internal.c:535,548` and `tools/xl/*.c`).

## a. Sizes, counts, and indices from a guest
- Checked `libxl__json_object_to_json` (`libxl_json.c:1529-1583`): `libxl_yajl_gen_alloc(NULL)` (`1565`, `tools/include/libxl_json.h:83-90`) enables `yajl_gen_beautify` (4 spaces per nesting level, `yajl_gen.h:75`) and serializes the entire untrusted QMP `libxl__json_object` tree with no upper bound on generated output length `len` (`libxl_yajl_length` = `size_t` under `HAVE_YAJL_V2`) before copying `len` bytes in `libxl__strndup(gc, (const char *)buf, len)` (`1577`). A `< 1 MiB` QMP message (`QMP_MAX_SIZE_RX_BUF = MB(1)`, `libxl_qmp.c:93,1612`) nested up to `YAJL_MAX_DEPTH = 128` (`yajl_common.h:26`) amplifies output size by >250x. The uncompiled `#ifdef HAVE_LIBJSONC` branch (`1545,1549`) similarly uses `JSON_C_TO_STRING_PRETTY` with no length bound.
- Checked `libxl__object_to_json` (`1489-1526`): dom0-only IDL struct serialization; `yajl_gen_get_buf` length `len` is unused because `strdup` copies the NUL-terminated yajl buffer (`1509`).
- Checked `libxl__uint64_gen_json` (`1596-1615`): `asprintf(&num, "%"PRIu64, val)` produces `len` in `1..20` or `-1` checked at `1604` before passing `len` to `yajl_gen_number` (`1609`).
- Checked `libxl__int_parse_json` (`1658-1674`): checks `i > INT_MAX || i < INT_MIN` (`1668`) in 64-bit `long long` before writing `*(int *)p`.
- Checked `PARSE_UINT(8/16/32)` (`1681-1703`): checks `i < 0 || i > UINT{8,16,32}_MAX` (`1693`) in 64-bit `long long` (`UINT32_MAX` promotes safely to `long long` on LP64) before writing `*(uint{8,16,32}_t *)p`.
- Checked `libxl__uint64_parse_json` (`1705-1737`, dom0-only caller path): `JSON_INTEGER` branch rejects `i < 0` (`1715`); `JSON_NUMBER` branch calls `strtoull(s, NULL, 10)` (`1727`) without rejecting leading `'-'` (negative strings `< LLONG_MIN` wrap modulo `2^64`) and without checking `endptr` (overflowing decimal/exponent strings parse only their leading digits). Also checked `libxl__int_gen_jso` (`1649-1655`, uncompiled `#ifdef HAVE_LIBJSONC`): parameter type `int` is assigned to `idl.uint32` and `idl.size_t` in `gentypes.py:709,713`.
- Leads produced: `X44-0237-01`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all lines `1487-1745`: dom0 userspace library (`libxenlight.so`), no array subscripting with guest-controlled indices and no hypervisor speculative-access pattern in this chunk.
- Leads produced: none.

## c. Guest memory read twice (double fetch) / `copy_from_guest` / `copy_to_guest`
- Checked all lines `1487-1745`: dom0 userspace code operating on private heap/GC copies parsed from QMP Unix-socket reads (`libxl_qmp.c:1622`) or dom0 userdata files (`libxl_dom.c:1421`); no shared guest memory pages or `copy_*_guest` helpers.
- Leads produced: none.

## d. Locking, races, teardown, and use-after-free
- Checked all 11 functions (`1487-1745`): none acquire locks or access shared mutable globals.
- Checked buffer lifetime across `yajl_gen_free`: `libxl__object_to_json` duplicates `buf` via `strdup` (`1509`) before `yajl_gen_free(hand)` (`1512`); `libxl__json_object_to_json` duplicates `buf` via `libxl__strndup` (`1577`) before `yajl_gen_free(hand)` (`1580`), and in the uncompiled json-c branch via `libxl__strdup` (`1549`) before `json_object_put(root)` (`1552`).
- Checked GC lifetimes in `libxl__json_object_to_json` callers: `qmp_ev_handle_message` (`libxl_qmp.c:1718`) binds `gc` to `STATE_AO_GC(ev->ao)`, so the `libxl__strndup` allocation stays live until the enclosing async operation finishes; `libxl_dm.c:3092,3181,3261` and `libxl_pci.c:1220` use `EGC_GC` / `STATE_AO_GC`. No UAF found.
- Leads produced: none.

## e. Reference counts, leaks, and error-path cleanup
- Checked `libxl__object_to_json` (`1489-1526`): returns early if `!hand` (`1499`); every subsequent path goes through `out:` and frees `hand` (`1512`).
- Checked `libxl__json_object_to_json` (`1529-1583`): returns early if `!args` (`1562`) or `!hand` (`1566`); every subsequent path frees `hand` (`1580`). Uncompiled json-c branch initializes `root = NULL` (`1534`) and calls `json_object_put(root)` (`1552`).
- Checked `libxl__uint64_gen_json` (`1596-1615`): skips `free(num)` when `asprintf` returns `-1` (`1604-1606`) and frees `num` on all other paths (`1611`).
- Checked `libxl__object_from_json` (`1618-1646`): `libxl__json_parse(gc, s)` allocates all JSON nodes and `flexarray_t` buffers (`flexarray.c:31,36`) on the local `gc`, released unconditionally by `GC_FREE` (`1644`).
- Checked `libxl__uint64_gen_jso` (`1586-1592`) and `libxl__int_gen_jso` (`1649-1655`): ownership of `*jso_r` transfers to caller on success and is `NULL` on failure.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked `libxl__object_from_json` (`1618-1646`): if `parse(gc, o, p)` fails midway (`1636`), `*p` may contain partially populated dom0 struct fields; callers dispose `*p` per libxl convention.
- Checked `libxl__uint64_parse_json` (`1705-1737`): on `i == ULLONG_MAX && errno == ERANGE` (`1729-1730`), returns `ERROR_FAIL` without restoring `errno = saved_errno` (only restored at `1732`). Dom0-only path.
- Checked `libxl__int_parse_json` (`1658-1674`) and `PARSE_UINT(8/16/32)` (`1681-1703`): `*p` is untouched on error.
- Checked `libxl__object_to_json` (`1489-1526`), `libxl__json_object_to_json` (`1529-1583`), and `libxl__uint64_gen_json` (`1596-1615`): no caller state mutated on error.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked all 11 functions (`1487-1745`): dom0 userspace code (no hypercall continuations).
- Checked synchronous work in event-loop context: `libxl__json_object_to_json` (`1529-1583`) runs synchronously inside the dom0 QMP fd-readable event callback (`qmp_ev_fd_callback` -> `qmp_ev_callback_readable` -> `qmp_ev_handle_message`) and performs unbounded pretty-print serialization (`libxl__json_object_to_yajl_gen` at `1569`), full-buffer duplication (`libxl__strndup` at `1577`), and downstream `vasprintf` + log write (`libxl__logv`, `libxl_internal.c:230-244`) on a single attacker-controlled QMP reply.
- Leads produced: `X44-0237-01`.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`, and `abort()` paths reachable by a guest
- Checked all 11 functions (`1487-1745`): no direct `assert()`, `BUG()`, or `abort()` statements appear in lines `1487-1745`.
- Checked indirect `abort()` calls: `libxl__json_object_to_json` calls `libxl__strndup(gc, (const char *)buf, len)` (`1577`) — and `libxl__strdup(gc, buf)` in the uncompiled json-c branch (`1549`) — which calls `libxl__alloc_failed()` (`libxl_internal.c:198`) -> `abort()` (`libxl_internal.c:39`) on memory allocation failure, unlike `libxl__object_to_json` (`1509`) which uses `strdup()` and returns `NULL`. Every caller uses `JSON(o)` (`libxl_internal.h:2272-2273`), which already substitutes `"<invalid-json-object>"` on a `NULL` return. Combined with >250x pretty-print amplification on untrusted QMP replies, this exposes a stub-domain-reachable `abort()` path in dom0 `libvirtd`/`virtxend`.
- Checked `libxl__json_object_to_yajl_gen` (`1055`, outside this chunk, called from `1569`): calls `abort()` if `obj->type` is `JSON_ANY` or invalid; `libxl__json_parse` callbacks (`1065-1269`) only construct `JSON_NULL`, `JSON_BOOL`, `JSON_INTEGER`, `JSON_DOUBLE`, `JSON_NUMBER`, `JSON_STRING`, `JSON_MAP`, and `JSON_ARRAY`, so `1055` is not reachable from parsed QMP replies.
- Leads produced: `X44-0237-01`.

## i. Uninitialised data copied to a guest
- Checked all 11 functions (`1487-1745`): none copy buffers or structs to a guest. `libxl__json_object_to_json` returns a NUL-terminated string only for dom0 logging (`LOGD`/`LOG_QMP`); `libxl__object_to_json` serializes only for dom0 userdata/CLI output.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH path differences; other vCPUs
- Checked ABI assumptions in `1487-1745`: dom0 userspace runs 64-bit x86_64 (`sizeof(long long) == 8`, `libxl_yajl_length` = `size_t` under `HAVE_YAJL_V2`).
- Checked PV/HVM/PVH differences: under Qubes defaults, PVH qubes have no QEMU device model and never connect to QMP; only HVM qubes (which default to a PV64 Linux stub domain, including `sys-net` and `sys-usb` due to PCI passthrough) expose a QMP channel to dom0 `libxl` and reach `libxl__json_object_to_json`.
- Leads produced: `X44-0237-01` (HVM/stubdom path).

## k. XSM checks
- Checked all 11 functions (`1487-1745`): dom0 userspace `libxenlight` library; no hypervisor operations or `xsm_*` hooks.
- Leads produced: none.

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv`: `tools/libs/light/libxl_json.c` has no prior XSA entries (`-`).
- Checked adjacent QMP file `tools/libs/light/libxl_qmp.c` in `xsa-history.tsv`: XSA-131 (`015a373351e5`, PCI cfg `permissive` QMP property) and XSA-258 (`d8f65e68a7c1`, CD-ROM format parameter in QMP); neither concerns JSON serialization or logging in `libxl_json.c`.
- Leads produced: none.
