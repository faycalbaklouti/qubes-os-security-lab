# Findings — X44-0233 (`tools/libs/light/libxl_internal.h:1269-2293`, tree `r44`)

No leads.

## Why the bug-class pass found nothing

Chunk `X44-0233` covers lines `1269-2293` of `tools/libs/light/libxl_internal.h`, which consists mostly of internal function prototypes, callback typedefs, state struct definitions, and 19 short `static inline` helper functions (3 unused and uncompiled, 16 compiled):

1. `libxl__ev_devstate_init` (`1661-1664`), `libxl__spawn_inuse` (`1908-1909`), and `libxl__json_object_is_double` (`2166-2169`) have zero callers anywhere in `r44` and are not emitted into `libxenlight.so.4.22.0` (`built=no`).
2. `libxl__ev_devstate_cancel` (`1666-1670`) is a one-line wrapper around idempotent `libxl__xswait_stop(gc, &ds->w)` (`libxl_aoutils.c:31-35`) with no untrusted arguments or partial-update paths.
3. The 13 built `libxl__json_object_{is,get}_*` helpers (`2150-2165`, `2170-2181`, `2187-2232`) are read-only tag predicates and union accessors. Every predicate checks `o != NULL` before reading `o->type`, and every getter gates its union field access (`u.b`, `u.string`, `u.map`, `u.array`, `u.i`) behind the matching `libxl__json_object_is_*` predicate, returning `false`, `NULL`, or `-1` on mismatch without arithmetic, indexing, allocation, or mutation. `libxl__json_object_get_integer` returns `long long` matching `o->u.i`, so no truncation occurs inside the accessor itself.
4. `libxl__stubdomain_is_linux_running` (`2279-2284`) calls `libxl__device_model_version_running(gc, domid)` (`libxl_internal.c:381-397`), which reads dom0-only `/libxl/<domid>/dm-version` (`noperm`, `libxl_create.c:877`) and returns `-1` on error (`!= LIBXL_DEVICE_MODEL_VERSION_QEMU_XEN`). Its callers (`libxl_dom_suspend.c:85-91` and `libxl_domain.c:1328-1329`) check stubdomain presence independently, and the `target_domid` read in `libxl_domain.c:1328` comes from dom0-writable-only `/local/domain/<dm_domid>/target` (`roperm`, `libxl_create.c:871`).
5. `libxl__stubdomain_is_linux` (`2287-2293`) is only called during dom0 domain creation (`libxl_create.c:258`, `libxl_dm.c:2171, 2380`) on dom0-owned `libxl_domain_build_info` after `libxl_defbool_setdefault(&b_info->device_model_stubdomain, false)` (`libxl_create.c:140`).
6. Preprocessor macros in this range (`NEW_EVENT` `1295-1296`, `LIBXL__EVENT_DISASTER` `1315-1316`, `JSON` `2272-2273`) evaluate arguments once, are properly parenthesized, and `JSON(o)` is only passed to `%s` log specifiers.

## Verification of `scope.tsv` reachability note

`scope.tsv` assigns `tools/libs/light/libxl_internal.h` class `G` with note: "libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies".

- Class `G` is accurate for chunk `X44-0233`: 10 of the 19 functions (`libxl__json_object_is_{bool,string,integer,map,array}` and `libxl__json_object_get_{bool,string,map,array,integer}`) are directly reached on parsed QMP JSON replies from a stub domain QEMU, and `libxl__ev_devstate_cancel` is reached from `devstate_callback` (`libxl_event.c:1060`) when a driver-domain or stubdomain backend updates its XenStore `state` node.
- Narrower details within this chunk: 3 functions are unbuilt (`built=no`), 1 (`libxl__stubdomain_is_linux`) is dom0-only (`unreachable`), 3 built JSON helpers (`libxl__json_object_is_null`, `libxl__json_object_is_number`, `libxl__json_object_get_number`) are currently only inlined in `libxl_json.c` for dom0 JSON config parsing rather than QMP, and `libxl__stubdomain_is_linux_running` reads dom0-only `/libxl/<domid>/dm-version` (not `/local/domain/$domid/dm-version`, despite the stale comment at `libxl_internal.h:2275`).

## Comparison with `r43`

Diffing `trees/r43/tools/libs/light/libxl_internal.h` against `trees/r44/tools/libs/light/libxl_internal.h` confirms all 19 inline functions in this chunk have identical bodies in `r43` (differences between `r43` and `r44` in this region are only removed deprecated prototypes, `STRINGIFY`/`TOSTRING` removal, and `HAVE_LIBJSONC` guards around JSON generator prototypes).
