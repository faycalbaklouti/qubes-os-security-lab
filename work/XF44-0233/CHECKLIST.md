# Bug-Class Checklist — X44-0233 (`tools/libs/light/libxl_internal.h:1269-2293`, tree `r44`)

Scope reviewed: all lines `1269-2293` of `/srv/lanes/xenwave/trees/r44/tools/libs/light/libxl_internal.h` (19 `static inline` functions, 8 struct/enum/typedef declarations, 9 preprocessor macros, and function prototypes).

## a. Sizes, counts, and indices from a guest
- Checked all 19 inline functions (`libxl_internal.h:1661-1664, 1666-1670, 1908-1909, 2150-2181, 2187-2232, 2279-2293`), struct definitions (`libxl__file_reference` `1347-1356`, `libxl__domain_build_state` `1369-1409`, `libxl__dm_resume_state` `1460-1476`, `libxl__xswait_state` `1621-1631`, `libxl__ev_devstate` `1652-1659`, `libxl__domaindeathcheck` `1688-1696`, `libxl__spawn_state` `1889-1906`, `libxl__xen_console_reader` `2017-2023`, `libxl__json_object` `2122-2135`), and enum `libxl__json_node_type` (`2109-2120`).
- Checked `libxl__json_object_get_integer` (`2226-2232`): return type is `long long`, matching `o->u.i` (`long long` at `2126`), with no arithmetic or narrowing in the helper itself.
- Checked `libxl__json_node_type` (`2109-2120`): flags `1 << 0` through `1 << 7` match `JSON_ANY = 255`.
- None of the 19 inline functions or macros in `1269-2293` compute buffer sizes, counts, or array indices.
- Leads: none.

## b. Guest-controlled array indices without speculation barriers
- Checked all 19 inline functions and macros (`1269-2293`): this is a dom0 userspace `libxenlight` header (`tools/libs/light/libxl_internal.h`), and no function or macro in this range performs array indexing.
- Leads: none.

## c. Guest memory double-fetch and copy helpers
- Checked all lines `1269-2293`: no hypervisor guest-memory copy primitives (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`) or shared-memory reads exist in this userspace header.
- Checked all 14 `libxl__json_object_{is,get}_*` helpers (`2150-2232`): they read process-local `libxl__json_object` nodes allocated in dom0 heap by yajl callbacks (`libxl_json.c:1065-1260`).
- Checked macro `JSON(o)` (`2272-2273`): uses GNU C `?:` so `libxl__json_object_to_json(gc, (o))` and `(o)` are evaluated once; checked `NEW_EVENT` (`1295-1296`) and `LIBXL__EVENT_DISASTER` (`1315-1316`) for single argument evaluation.
- Checked `libxl__stubdomain_is_linux_running` (`2279-2284`): invokes `libxl__device_model_version_running` (`libxl_internal.c:381-397`), which performs one XenStore read of dom0-only `/libxl/<domid>/dm-version`.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `libxl__ev_devstate_cancel` (`1666-1670`) and its callers (`libxl_device.c:1243`, `libxl_event.c:1060, 1087`) plus callee `libxl__xswait_stop` (`libxl_aoutils.c:31-35`): deregisters `time_ev` and `watch_ev` idempotently within libxl AO/EGC callbacks under `CTX_LOCK`.
- Checked `libxl__ev_devstate_init` (`1661-1664`) and `libxl__spawn_inuse` (`1908-1909`): zero callers in `r44`, not compiled into `libxenlight.so.4.22.0`.
- Checked `libxl__json_object_{is,get}_*` (`2150-2232`): read-only `const libxl__json_object *` accessors with no mutation or deallocation; lifetime is owned by caller `gc` or `libxl__json_object_free`.
- Checked `libxl__stubdomain_is_linux_running` (`2279-2284`) and `libxl__stubdomain_is_linux` (`2287-2293`): no lock acquisition/release or borrowed references retained past return.
- Leads: none.

## e. Reference counts and error-path leaks
- Checked all 19 inline functions (`1269-2293`): no page, domain, RCU, or grant reference counts, and no direct heap allocations or file descriptor acquisitions in this range.
- Checked `libxl__stubdomain_is_linux_running` (`2279-2284`) -> `libxl__device_model_version_running` (`libxl_internal.c:381-397`): temporary XenStore strings are allocated on `gc` and freed on `gc` cleanup.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `libxl__ev_devstate_cancel` (`1666-1670`): delegates to idempotent void `libxl__xswait_stop` (`libxl_aoutils.c:31-35`).
- Checked all 8 `libxl__json_object_is_*` predicates (`2150-2181`) and 6 `libxl__json_object_get_*` accessors (`2187-2232`): read-only; return `false`, `NULL`, or `-1` on `o == NULL` or mismatched `o->type` without mutating state.
- Checked `libxl__stubdomain_is_linux_running` (`2279-2284`): if `libxl__device_model_version_running` returns `-1` on read/parse error, comparison with `LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` (`2`, `libxl_types.idl:110`) returns `false` without altering state.
- Checked `libxl__stubdomain_is_linux` (`2287-2293`): pure read-only predicate.
- Leads: none.

## g. Hypercall continuations, preemption, and unbounded work
- Checked all lines `1269-2293`: userspace `libxenlight` header; no hypercall handlers, continuations, or loops appear in any of the 19 functions or macros. Every function executes in O(1) time.
- Leads: none.

## h. Debug-only `ASSERT()` checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all 19 functions and macros (`1269-2293`): none contain `assert()`, `abort()`, `BUG()`, `BUG_ON()`, or `LIBXL__EVENT_DISASTER`.
- Checked callees: `libxl__stubdomain_is_linux` (`2291`) calls `libxl_defbool_val` (`libxl.c:335-339`, which asserts `!libxl_defbool_is_default(db)`), reached only from dom0 domain creation (`libxl_create.c:258`, `libxl_dm.c:2171, 2380`) after `libxl_defbool_setdefault(&b_info->device_model_stubdomain, false)` (`libxl_create.c:140`).
- Checked `libxl__ev_devstate_cancel` (`1669`) -> `libxl__xswait_stop` (`libxl_aoutils.c:31-35`): contains no assertion.
- Checked all `libxl__json_object_{is,get}_*` helpers (`2150-2232`): enforce `o != NULL` and `o->type` via runtime `if`/boolean checks rather than assertions.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked all 19 inline functions and structs (`1269-2293`): no function in this chunk serializes or copies structures to a guest, stub domain, or driver domain; return values are scalars or dom0-internal pointers consumed by `libxl`.
- Leads: none.

## j. 32-bit compat translation, PV/HVM/PVH path differences, and other vCPU state
- Checked all lines `1269-2293`: dom0 userspace header with no 32-bit hypercall compat translation or per-vCPU state.
- Checked PV/HVM/PVH and stubdomain handling in `libxl__stubdomain_is_linux_running` (`2279-2284`) vs `libxl__stubdomain_is_linux` (`2287-2293`): `libxl__stubdomain_is_linux_running` tests only `dm-version == LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN` without checking stubdomain existence, and both callers guard it (`libxl_dom_suspend.c:84-91` checks `type != LIBXL_DOMAIN_TYPE_HVM` and `dm_domid != 0`; `libxl_domain.c:1328` checks `libxl_is_stubdom(CTX, domid, &target_domid)` first).
- Leads: none.

## k. XSM checks and privilege boundaries
- Checked all lines `1269-2293`: no hypervisor `xsm_*` checks live in this userspace header.
- Checked XenStore permission boundaries for every path referenced via this chunk:
  - `/libxl/<domid>/dm-version` read through `libxl__stubdomain_is_linux_running` (`2282`) -> `libxl__device_model_version_running` (`libxl_internal.c:387-389`) inherits `noperm` (`id=0, XS_PERM_NONE`) set on `/libxl/<domid>` (`libxl_create.c:856-857, 877`), readable and writable only by dom0.
  - `/local/domain/<dm_domid>/target` read by `libxl_is_stubdom` before `dm_destroy_cb` (`libxl_domain.c:1328-1329`) calls `libxl__stubdomain_is_linux_running` inherits `roperm` (`0: XS_PERM_NONE, domid: XS_PERM_READ`, `libxl_create.c:859-862, 871`), writable only by dom0.
- Leads: none.

## l. Chunk XSA history and Qubes patch touchpoints
- Checked all six XSAs listed for `tools/libs/light/libxl_internal.h` in `xsa-history.tsv`:
  - `XSA-57` (`28d386fc4341`): added `char **ro_fents` to `libxl__device_generic_add` (`1516-1517`) so sensitive frontend keys are guest-read-only; declaration remains intact.
  - `XSA-175` (`e4dccc73a36f` + 14): moved trusted device/backend metadata under dom0-only `/libxl/<domid>` (`1524-1527`, plus Qubes patch 605 at `1527`). Verified no inline function in `1269-2293` trusts a guest-writable XenStore path; `libxl__stubdomain_is_linux_running` (`2279-2284`) reads `/libxl/<domid>/dm-version` despite the stale comment at `2275` still referring to `/local/domain/$domid/dm-version`.
  - `XSA-258` (`d8f65e68a7c1`): added `libxl__qemu_disk_format_string` declaration (`1497`); declaration remains intact.
  - `XSA-368` (`dae3c3e8b2` / `b0d7739f10dc`): added `libxl__domain_suspend_dispose` outside `1269-2293` (line ~3618); checked init/cancel pairing in `libxl__ev_devstate_{init,cancel}` (`1661-1670`).
  - `XSA-409` (`7c3bbd940dd8`, line ~4867) and `XSA-443` (`9c114178ffd7`, lines 105 and ~3748): touched declarations outside `1269-2293`.
- Checked Qubes patches touching this chunk (`meta/r44/patch-lines.json`): patch `605` (`1527`, prototype `libxl__live_device_backend_path`) and patch `606` (`1733-1735`, prototype `libxl__add_pcis`); neither adds inline code in `1269-2293`.
- Leads: none.
