# Bug-Class Checklist — X44-0236 (`tools/libs/light/libxl_json.c:1-1486`, tree `r44`)

Scope reviewed: all 55 functions and intervening declarations/tables in `tools/libs/light/libxl_json.c:1-1486` (Qubes r44 builds with `HAVE_LIBYAJL` defined and `HAVE_LIBJSONC` undefined, so the 14 `#ifdef HAVE_LIBJSONC` / `USE_LIBJSONC_*` functions are inactive and 41 functions are compiled).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `libxl__json_parse` (`libxl_json.c:1359-1425`), `libxl__json_object_alloc` (`libxl_json.c:724-742`), and YAJL callbacks `json_callback_{null,boolean,number,string,map_key,start_map,start_array}` (`libxl_json.c:1065-1269`): no upper bound on parsed JSON token/object count or `gc->alloc_ptrs` growth per QMP message (`QMP_MAX_SIZE_RX_BUF = 1 MiB` allows up to ~348,158 empty maps / ~1,044,477 individual `gc`-tracked allocations in a single message) or across repeated ignored `{"event":...}` messages on the same `ao->gc`.
- Checked `libxl__json_object_to_yajl_gen` (`libxl_json.c:991-1057`) called from `libxl__json_object_to_json` (`libxl_json.c:1569`) with `yajl_gen_beautify = 1` (`tools/include/libxl_json.h:84`): no upper bound on generated string size; depth up to 126 (`< YAJL_MAX_DEPTH = 128`) expands each 2-byte array element `0,` to ~507 bytes (~253x amplification).
- Checked `is_decimal` (`libxl_json.c:1096-1104`) and `json_callback_number` (`libxl_json.c:1106-1150`): `is_decimal` truncates 64-bit `size_t` (`libxl_yajl_length`) to 32-bit `unsigned len` and checks only `'.'` (omitting `'e'`/`'E'`); `json_callback_number` checks only positive `HUGE_VALF`/`HUGE_VALL` (missing `-HUGE_VAL`) and omits `errno = 0` before `strtod`/`strtoll`.
- Checked `libxl__json_array_get` (`libxl_json.c:828-844`) and `libxl__json_map_node_get` (`libxl_json.c:846-863`): signed `int i` compared against `unsigned int array->count` (`837`, `856`); C usual arithmetic conversions promote `i` to `unsigned int`, rejecting negative `i` when `count <= INT_MAX` (QMP 1 MiB message bounds `count` well below `INT_MAX`).
- Checked `libxl__json_map_get` (`libxl_json.c:865-890`): `int idx` loop bounded by `unsigned int maps->count` (`876`) and `flexarray_get` return checked (`877`).
- Checked `libxl__json_object_append_to` (`libxl_json.c:744-783`): guards `dst->u.map->count == 0` (`755`) before computing `count - 1` (`760`).
- Checked string allocations `len + 1` in `json_callback_number` (`1139`), `json_callback_string` (`1159`), and `json_callback_map_key` (`1183`): `len` is bounded by `strlen(s)` of an in-memory buffer (`< 1 MiB` in `libxl__ev_qmp`), preventing `size_t` wraparound.
- Checked dom0-only IDL parsers (`libxl__bitmap_parse_json:290-322`, `libxl__key_value_list_parse_json:388-421`, `libxl__string_list_parse_json:478-508`, `libxl__hwcap_parse_json:589-608`, `libxl__ms_vm_genid_parse_json:660-679`): `libxl__bitmap_parse_json` lacks negative/overflow checks on `size = libxl__json_object_get_integer(t) + 1` (`310`) and `libxl__key_value_list_parse_json` computes `int size = maps->count * 2` (`400`), but all are invoked only on root-owned dom0 `libxl-json` userdata.
- Leads produced: `X44-0236-01`, `X44-0236-02`, `X44-0236-03`.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all indexing operations in `libxl_json.c:1-1486` (`libxl__json_array_get:837-840`, `libxl__json_map_node_get:856-859`, `libxl__json_map_get:876-877`, `libxl__json_object_append_to:760`, `libxl__json_object_to_yajl_gen:1022-1048`, `is_decimal:1098-1102`, and IDL helpers).
- This file is dom0 userspace library code (`libxenlight.so`), not Xen hypervisor code; `array_index_nospec()`/`evaluate_nospec()` do not exist in `tools/libs/light/`, and QMP callers iterate with dom0 sequential indices (`0..count-1`) rather than guest-chosen array indices.
- Leads produced: none.

## c. Guest memory double fetch and guest handle copies
- Checked all input paths into `libxl_json.c:1-1486`: `libxl__json_parse` receives a dom0 userspace C string `const char *s` copied from the QMP Unix socket (`libxl_qmp.c:428,1622`) via `vchan-socket-proxy` or read from dom0 userdata files (`libxl_internal.c:522`). No guest shared memory, `copy_from_guest`, `copy_to_guest`, or `guest_handle_okay` exists here.
- Leads produced: none.

## d. Locking, lock order, lock hold time, RCU, teardown races, and use-after-free
- Checked `libxl_json.c:1-1486` for shared mutable state and locks: no internal locks or mutable globals exist (`static yajl_callbacks callbacks` at `1272-1284` is read-only).
- Traced caller locking on QMP paths: `libxl_osevent_occurred_fd` (`libxl_event.c:1509`) acquires `CTX_LOCK` before invoking `qmp_ev_callback_readable` -> `qmp_ev_get_next_msg` -> `libxl__json_parse` (`libxl_json.c:1359`) and `qmp_ev_handle_message` -> `JSON(resp)` -> `libxl__json_object_to_yajl_gen` (`libxl_json.c:991`). Both `libxl_osevent_occurred_fd` and `libxl_osevent_occurred_timeout` (`libxl_event.c:1525`) serialize on `CTX_LOCK`, so long synchronous CPU/memory work inside `libxl__json_parse` and `libxl__json_object_to_yajl_gen` holds `CTX_LOCK` across the entire stall and blocks timeout delivery and other `libxl` operations on that `libxl_ctx`.
- Checked object lifetime in `libxl__json_object_alloc`, `libxl__json_object_append_to`, `libxl__json_object_free` (no non-recursive callers), `yajl_ctx_free`, and `libxl__json_parse`: no use-after-free or double-free paths found.
- Leads produced: `X44-0236-01`, `X44-0236-02`.

## e. Reference counts and resource leaks on normal and error paths
- Checked YAJL parser handle (`yajl_ctx.hand`) and error string (`yajl_get_error`) lifecycle in `libxl__json_parse` (`1390-1424`) and `yajl_ctx_free` (`1287-1296`): `yajl_free` runs on both normal (`1408`) and error (`1423`) returns, and `yajl_free_error` runs at `1421`.
- Checked parsed tree memory ownership in `libxl__json_parse` (`1379`): assigns `yajl_ctx.gc = gc` directly to the caller's `gc` (`ao->gc` in `qmp_ev_get_next_msg`, `libxl_qmp.c:1658,1678`). Because `qmp_ev_handle_message` ignores `LIBXL__QMP_MESSAGE_TYPE_EVENT` (`libxl_qmp.c:1837-1839`) and continues reading in `qmp_ev_callback_readable`, every parsed event tree stays pinned in `ao->gc` without being freed until the whole async operation ends.
- Checked `HAVE_LIBJSONC` reference counts (`json_object_put`) in `not-built` functions (`115-988, 1455-1486`) for completeness; inactive in Qubes r44.
- Leads produced: `X44-0236-01`.

## f. Error paths leaving state half-updated
- Checked `libxl__json_parse` (`1390-1395`): `libxl__yajl_alloc` return value is not checked for `NULL` before passing `yajl_ctx.hand` to `yajl_parse` (`1393`) and `yajl_get_error` (`1418`).
- Checked `json_callback_number` (`1114-1132`): on negative double overflow (`-HUGE_VAL`), error branch is skipped and `-INFINITY` is stored in `JSON_DOUBLE`; stale `errno == ERANGE` from prior conversions corrupts subsequent `LLONG_MIN`/`LLONG_MAX` classification.
- Checked all other `json_callback_*` (`1065-1269`) and `libxl__json_object_to_yajl_gen` (`991-1057`): every `libxl__json_object_append_to` and `yajl_gen_*` failure propagates cleanly.
- Checked unreachable dom0 IDL parsers (`libxl__bitmap_parse_json`, `libxl__key_value_list_parse_json`, `libxl__string_list_parse_json`): partial allocations remain in `*p` on error for caller disposal, dom0-only.
- Leads produced: `X44-0236-01`, `X44-0236-03`.

## g. Continuations, preemption, and unbounded synchronous work
- Checked all loops and recursive traversals in `libxl_json.c:1-1486`:
  - `libxl__json_parse` (`1359-1425`) + `libxl__json_object_alloc` (`724-742`) perform unbounded synchronous per-token `gc` allocations on `ao->gc`, each triggering `libxl__ptr_add` (`libxl_internal.c:56-61`), which linearly scans `gc->alloc_ptrs[0..alloc_maxsize-1]` from index 0. A single 1 MiB message of empty maps performs ~1.04M allocations -> ~5.45e11 pointer scans synchronously with `CTX_LOCK` held and no preemption or timeout check.
  - `libxl__json_object_to_yajl_gen` (`991-1057`) traverses the entire untrusted JSON tree (recursion depth capped at `YAJL_MAX_DEPTH = 128`) into a beautified `yajl_gen` buffer with no output-size limit, expanding 1 MiB to ~252 MiB synchronously under `CTX_LOCK`.
  - `libxl__json_map_get` (`865-890`) is O(N) per lookup; QMP callers invoke it a constant number of times per message/element (bounded by message size).
- Leads produced: `X44-0236-01`, `X44-0236-02`.

## h. `ASSERT()`-only checks, `BUG()`, `panic()`, and `abort()` paths reachable by a guest
- Checked explicit `abort()` sites in `libxl_json.c:1-1486`:
  - `libxl__json_object_to_yajl_gen:1055`: `abort()` on invalid `obj->type` (or `JSON_ANY`). Verified no parser callback can produce `JSON_ANY` or an out-of-range enum value.
  - `yajl_gen_status_to_string:1431`: `case yajl_gen_status_ok: abort();`. Caller `libxl__object_to_json` (`1514`) guards with `if (s != yajl_gen_status_ok)` and is dom0-only.
- Checked indirect `abort()`/`assert()` sites reachable via allocation helpers from `libxl_json.c`:
  - `libxl__zalloc`/`libxl__calloc`/`libxl__realloc` call `libxl__alloc_failed` -> `abort()` (`libxl_internal.c:39`) on OOM, and `libxl__ptr_add` has `assert(new_maxsize < INT_MAX / sizeof(void*) / 2)` (`libxl_internal.c:63`). Reachable via unbounded `ao->gc` accumulation across QMP events (`X44-0236-01`) and via ~253x memory amplification in `libxl__json_object_to_yajl_gen` -> `libxl__strndup` (`X44-0236-02`).
- Leads produced: `X44-0236-01`, `X44-0236-02`.

## i. Data copied to a guest that was not fully initialized
- Checked outbound serialization to stubdom QEMU: `qmp_prepare_cmd` (`libxl_qmp.c:550-556`) calls `libxl__yajl_gen_asciiz` (`108-111`) and `libxl__json_object_to_yajl_gen` (`991-1057`) on `libxl__json_object` trees constructed with `libxl__zalloc` (`libxl__json_object_alloc:729`) and `libxl__qmp_param_add_*`. No raw struct padding or uninitialized stack buffers are serialized to the stubdom.
- Checked `libxl_uuid_gen_json` (`218-224`) and `libxl_mac_gen_json` (`523-528`): fixed stack buffers formatted with `snprintf` to exact length (`LIBXL_UUID_FMTLEN`, `LIBXL_MAC_FMTLEN`) and dom0-only.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked ABI and guest-mode reachability: `libxenlight.so` runs in 64-bit dom0 userspace (no 32-bit compat layer). Under Qubes defaults, PVH AppVMs have no QEMU device model and do not reach `libxl_json.c`; HVM qubes (`sys-net`, `sys-usb`, and user HVM VMs) run QEMU in a PV64 Linux stub domain (`linux-stubdom = True` default in `qubes-core-admin/templates/libvirt/xen.xml:196`) proxied over vchan (`vchan-socket-proxy`, `libxl_dm.c:2393`), reaching all 19 QMP-connected functions in `libxl_json.c`.
- Leads produced: none (mode preconditions documented under `X44-0236-01` through `X44-0236-03`).

## k. XSM checks for stub domains and driver domains
- Checked: `libxl_json.c` is dom0 userspace toolstack code without hypervisor XSM hooks. Security isolation relies on dom0 (`libxl_qmp.c`/`libxl_json.c`) treating all bytes received over the stubdomain QMP socket as untrusted input (`libxl_qmp.c:20`).
- Leads produced: none.

## l. Chunk XSA history
- Checked `xsa-history.tsv`: `tools/libs/light/libxl_json.c` has no historical XSA entries (`-`).
- Checked related QMP client `tools/libs/light/libxl_qmp.c` in `xsa-history.tsv`: `XSA-131` (`015a373351e5`, PCI permissive QMP property) and `XSA-258` (`d8f65e68a7c1`, explicit CDROM image format in QMP command); neither addressed JSON parsing/serialization DoS.
- Checked upstream commit history of `libxl_json.c`: commit `9dc145a582` (`libxl: correct strtod error check`, 2013) attempted to fix the duplicate `d == HUGE_VAL || d == HUGE_VAL` check in `json_callback_number` (`libxl_json.c:1117`) but replaced it with `d == HUGE_VALF || d == HUGE_VALL`, leaving `-HUGE_VAL` unchecked.
- Leads produced: `X44-0236-03` (incomplete fix at `9dc145a582`), plus `X44-0236-01` and `X44-0236-02` (bypassing `QMP_MAX_SIZE_RX_BUF` single-message cap).
