# Bug-Class Checklist — X43-0076 (`tools/libs/light/libxl_internal.h:1268-2344`)

Scope reviewed: `tools/libs/light/libxl_internal.h:1268-2344` in tree `r43` (Xen 4.19.6 + Qubes `release4.3` rel 9 patches, 1,077 lines, 19 `static inline` functions, 6 preprocessor macros, 10 struct/enum/typedef declarations, and function prototypes).

## a. Sizes, counts and indices from a guest
- Checked all 19 inline functions (`libxl__ev_devstate_init:1662-1665`, `libxl__ev_devstate_cancel:1667-1671`, `libxl__spawn_inuse:1909-1910`, `libxl__json_object_is_*:2207-2238`, `libxl__json_object_get_*:2244-2289`, `libxl__stubdomain_is_linux_running:2330-2335`, `libxl__stubdomain_is_linux:2338-2344`) and macros (`NEW_EVENT:1294-1295`, `LIBXL__EVENT_DISASTER:1314-1315`, `JSON:2322-2323`).
- None of the functions or macros in this range perform buffer sizing, array indexing, length arithmetic, or integer narrowing. `libxl__json_object_get_integer` (`2283-2289`) returns full-width `long long` matching `o->u.i` (`2183`), and returns `-1` if `o` is NULL or not `JSON_INTEGER`. Verified all QMP call sites (`libxl_qmp.c:190,242-246,1053,1692,1747`, `libxl_disk.c:1149`, `libxl_domain.c:1831,1860`, `libxl_pci.c:1370,1376`) and confirmed `libxl__qmp_ev_qemu_compare_version` (`libxl_qmp.c:291-308`) expects `-1` as the missing-version sentinel.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 19 inline functions and all macros in `1268-2344`.
- This is dom0 userspace `libxl` header code containing no array indexing, lookup tables, or hypervisor speculative-execution barriers.
- Leads: none.

## c. Guest memory read twice (double fetch) / unchecked guest handles
- Checked all 19 inline functions and struct definitions (`libxl__file_reference:1345-1354`, `libxl__domain_build_state:1369-1410`, `libxl__dm_resume_state:1460-1477`, `libxl__xswait_state:1622-1632`, `libxl__ev_devstate:1653-1660`, `libxl__domaindeathcheck:1689-1697`, `libxl__spawn_state:1889-1907`, `libxl__xen_console_reader:2082-2088`, `libxl__json_object:2179-2192`, `libxl__json_map_node:2202-2205`).
- No Xen guest-handle copies (`copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`) exist in this userspace header. Untrusted QMP inputs are parsed into private dom0 heap `libxl__json_object` nodes by `libxl__json_parse` (`libxl_json.c:916`) before any `libxl__json_object_is_*` or `libxl__json_object_get_*` helper reads them. All macros (`NEW_EVENT`, `LIBXL__EVENT_DISASTER`, `JSON`) evaluate their arguments once (`JSON(o)` at `2322-2323` uses the GNU ternary omission `?:` so `libxl__json_object_to_json(gc, (o))` executes once).
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `libxl__ev_devstate_init` (`1662-1665`), `libxl__ev_devstate_cancel` (`1667-1671`), `libxl__spawn_inuse` (`1909-1910`), `libxl__stubdomain_is_linux_running` (`2330-2335`), and all `libxl__json_object_*` accessors (`2207-2289`).
- `libxl__ev_devstate_cancel` delegates to `libxl__xswait_stop` (`libxl_aoutils.c:31-35`), which idempotently deregisters timer and watch handles; every caller (`libxl_event.c:1060,1087`, `libxl_device.c:1243`) initializes `ds->w` via `libxl__ev_devstate_wait` (`libxl_event.c:1071`) before cancelling.
- `libxl__json_object_*` functions read immutable parsed objects allocated on a GC/NOGC pool and perform no freeing or lock manipulation.
- Traced `libxl__stubdomain_is_linux_running` in `libxl_domain.c:1327` (`dm_destroy_cb`) during `libxl__domain_destroy` (`libxl_domain.c:1137-1158`), where stubdom and target domain teardown run concurrently; no memory safety or UAF hazard occurs in `libxl__stubdomain_is_linux_running` or `libxl__device_model_version_running`.
- Leads: none.

## e. Reference counts and resource leaks on error paths
- Checked all 19 inline functions in `1268-2344`.
- None of the 19 functions acquire or release Xen domain/page/grant references, file descriptors, locks, or heap allocations; `libxl__ev_devstate_cancel` only calls idempotent `libxl__xswait_stop`.
- Leads: none.

## f. Error paths that leave state half-updated
- Checked all 19 inline functions in `1268-2344`.
- All 17 non-void functions are pure read-only predicates/accessors that mutate no state. `libxl__ev_devstate_init` (unused, `built=no`) initializes both `time_ev` and `watch_ev` via `libxl__xswait_init`; `libxl__ev_devstate_cancel` deregisters both via `libxl__xswait_stop` with no early-return error path.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked all 19 inline functions and prototypes in `1268-2344`.
- None implement hypercall handlers, loops, or continuation state; every inline function is O(1) (at most one xenstore read in `libxl__device_model_version_running` from `libxl__stubdomain_is_linux_running`).
- Leads: none.

## h. `ASSERT()`-only checks and guest-reachable `BUG()` / `assert()` / `abort()` paths
- Checked all 19 inline functions and direct callees in `1268-2344`.
- None of the 19 functions contain `ASSERT()`, `assert()`, `BUG()`, or `abort()`.
- Checked the transitive `assert(!libxl_defbool_is_default(db))` in `libxl_defbool_val` (`libxl.c:337`) called by `libxl__stubdomain_is_linux` (`2342`): all three callers (`libxl_create.c:293`, `libxl_dm.c:2413,2623`) run on dom0 `b_info` after `libxl_defbool_setdefault(&b_info->device_model_stubdomain, false)` at `libxl_create.c:140`, with no guest-controlled input.
- Checked `libxl__json_object_get_*` (`2244-2289`): all enforce NULL and exact `o->type` checks via `libxl__json_object_is_*` rather than assertions, so mismatched or missing QMP fields return safe fallback values (`false`, `NULL`, `-1`) without crashing.
- Leads: none.

## i. Uninitialised data copied to a guest (padding, partial structures)
- Checked all 19 inline functions and all struct definitions in `1268-2344`.
- None copy data to a guest or serialize raw C structures across a trust boundary. `struct libxl__json_object` (`2179-2192`) is zero-allocated via `libxl__zalloc` in `libxl__json_object_alloc` (`libxl_json.c:451`) and every union member read by `libxl__json_object_get_*` is guarded by its matching `type` tag (`JSON_BOOL`, `JSON_STRING`, `JSON_NUMBER`, `JSON_MAP`, `JSON_ARRAY`, `JSON_INTEGER`), preventing union type confusion or uninitialized union reads.
- Leads: none.

## j. 32-bit compat translation; PV/HVM/PVH path differences; other vCPU state
- Checked all 19 inline functions and struct definitions in `1268-2344`.
- No 32-bit compat translation or vCPU-state handling exists in this dom0 userspace header.
- Checked `libxl__stubdomain_is_linux_running` (`2330-2335`) and `libxl__stubdomain_is_linux` (`2338-2344`) across PV, PVH, and HVM configurations: `libxl__stubdomain_is_linux_running` only checks `dm-version == QEMU_XEN` without checking stubdom existence itself, whereas `libxl__stubdomain_is_linux` checks both `device_model_stubdomain` and `QEMU_XEN`; verified both call sites of `libxl__stubdomain_is_linux_running` (`libxl_domain.c:1326` via `libxl_is_stubdom`, `libxl_dom_suspend.c:84-90` via `type == HVM` and `dm_domid != 0`) guard against non-stubdom domains.
- Leads: none.

## k. XSM / privilege checks for stub domains and driver domains
- Checked all xenstore paths and trust boundaries touched by functions in `1268-2344`.
- `libxl__stubdomain_is_linux_running` (`2330-2335`) calls `libxl__device_model_version_running` (`libxl_internal.c:381-399`), which reads `/libxl/<domid>/dm-version` (not `/local/domain/<domid>/dm-version` as the stale comment at `libxl_internal.h:2325` claims). Verified at `libxl_create.c:878-899` that `/libxl/<domid>` is created with `noperm` (`id=0, XS_PERM_NONE`), so neither an HVM/PVH guest, a stub domain, nor a driver domain can write or read it. Also verified `/local/domain/<dm_domid>/target` inherits `roperm` (`id=0 XS_PERM_NONE, id=dm_domid XS_PERM_READ`, `libxl_create.c:881-893`), writable only by dom0.
- `libxl__ev_devstate_cancel` (`1667-1671`) can be invoked during driver-domain backend state watch callbacks (`libxl_event.c:1060`), but executes only local dom0 event deregistration.
- `libxl__json_object_is_*` / `libxl__json_object_get_*` read QMP replies from stubdomain QEMU without granting any privilege or crossing trust boundaries unsafely.
- Leads: none.

## l. Chunk XSA history (`xsa-history.tsv`) and Qubes patch history
- Reviewed all six XSAs listed for `tools/libs/light/libxl_internal.h` in `xsa-history.tsv`:
  - `XSA-57` (`28d386fc4341`): added `ro_fents` parameter to `libxl__device_generic_add` prototype (now at line `1515`) and `libxl__xs_writev_perms` (outside this chunk) to restrict PV console xenstore node permissions. Verified prototype at line `1514-1515` still carries `char **ro_fents`; no guest-writable xenstore metadata is trusted by any function in this chunk.
  - `XSA-175` (`e4dccc73a36f`): added `be_ptr_path` to `struct libxl__evgen_disk_eject` (outside this chunk) to avoid trusting frontend xenstore `backend` pointer. Checked this chunk for any similar reliance on guest-writable xenstore paths: `libxl__stubdomain_is_linux_running` reads dom0-only `/libxl/<domid>/dm-version` (`noperm`), not guest-writable `/local/domain/`.
  - `XSA-258` (`d8f65e68a7c1`): added `libxl__qemu_disk_format_string` prototype (now at line `1499`). Prototype only; implementation is outside this chunk.
  - `XSA-368` (`b0d7739f10dc` in `xsa-history.tsv`, not present in `dev-qubes` git history on `aws`): touched `libxl_create.c`, `libxl_dom_suspend.c`, and `libxl_internal.h`. Checked `libxl__domain_build_state` (`1369-1410`), `libxl__dm_resume_state` (`1460-1477`), and `libxl__stubdomain_is_linux_running` (`2330-2335`) in this chunk for suspend/create state handling issues.
  - `XSA-409` (`7c3bbd940dd8`): added `libxl__domain_set_paging_mempool_size` prototype (outside this chunk, near EOF).
  - `XSA-443` (`9c114178ffd7`): added `LIBXL_BOOTLOADER_TIMEOUT` and `libxl__ev_time time` in `libxl__bootloader_state` (both outside this chunk).
- Reviewed Qubes `release4.3` patches touching `libxl_internal.h` inside lines `1268-2344` (`meta/r43/patch-lines.json`):
  - Patch `606` (`0606-libxl-do-not-require-filling-backend_domid-to-remove.patch`): adds prototype `libxl__live_device_backend_path` at line `1528` (declaration only).
  - Patch `607` (`0607-libxl-add-pcidevs-to-stubdomain-earlier.patch`): adds prototype `libxl__add_pcis` at lines `1734-1736` (declaration only).
- Leads: none.
