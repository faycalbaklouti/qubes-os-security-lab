# Findings: X44-0235 (`tools/libs/light/libxl_internal.h:3541-4857`, tree `r44`)

No leads.

## Why the bug-class pass found nothing

Chunk `X44-0235` covers the final 1,317 lines of the internal dom0 `libxl` header (`tools/libs/light/libxl_internal.h:3541-4857`), containing struct declarations, function prototypes, convenience/boilerplate macros, and 20 small `static inline` helper functions:

- None of the 20 inline functions read xenstore nodes, parse QMP JSON messages, or process attacker-controlled data from an HVM/PVH guest, a stub domain, or a driver domain:
  - 3 generic device-type offset accessors (`libxl__device_type_get_ptr`, `libxl__device_type_get_elem`, `libxl__device_type_get_num`) perform pointer arithmetic using compile-time `offsetof`/`sizeof` constants from `DEFINE_DEVICE_TYPE_STRUCT` on dom0-owned `libxl_domain_config` pointers with dom0-bounded loop indices.
  - 1 save-helper state predicate (`libxl__save_helper_inuse`) checks `shs->child.pid >= 0` for dom0 domain save/restore streams, which no untrusted domain invokes under Qubes OS defaults (and whose caller files `libxl_save_callout.c`, `libxl_stream_read.c`, and `libxl_stream_write.c` are excluded as dom0-only in `tools-selection.tsv`).
  - 2 recursive mutex wrappers (`libxl__ctx_lock`, `libxl__ctx_unlock`) lock/unlock `&ctx->lock` (initialized as `PTHREAD_MUTEX_RECURSIVE` in `libxl_internal.c:365-370`) with no guest-controlled arguments.
  - 5 NUMA placement helpers (`libxl__numa_candidate_{init,alloc,dispose,get_nodemap,put_nodemap}`) manage dom0-local host NUMA node bitmaps during domain creation.
  - 6 IDL default/emptiness predicates (`libxl__defbool_is_default`, `libxl__hwcap_is_default`, `libxl__string_list_is_empty`, `libxl__key_value_list_is_empty`, `libxl__timer_mode_is_default`, `libxl__string_is_default`) are called by generated `_libxl_types.c` (`*_copy_deprecated`, `*_gen_jso`/`*_gen_json`) and `libxl__domain_build_info_setdefault` on dom0 structs.
  - 2 domain-build config helpers (`libxl__get_targetmem_fudge`, `libxl__acpi_defbool_val`) read only dom0-owned `libxl_domain_build_info` fields (with both callers of `libxl__acpi_defbool_val` guarded by `LIBXL_DOMAIN_TYPE_HVM` at `libxl_create.c:538` and `libxl_dm.c:1096`).
  - 1 QMP socket path formatter (`libxl__qemu_qmp_path`) formats compile-time `XEN_RUN_DIR` and a dom0-assigned `domid`, with path length validated by `libxl__prepare_sockaddr_un` (`libxl_utils.c:1253`).
- Auditing all macros in lines 3541-4857 (`LIBXL_DEFINE_*`, `ARRAY_SIZE_OK`, `GCNEW`, `GCNEW_ARRAY`, `GCREALLOC_ARRAY`, `LIBXL_TAILQ_INSERT_SORTED`, `CTYPE`, `COMPARE_*`) and their call sites across `tools/libs/light/` found no guest-, stubdom-, or Qubes-driver-domain-triggerable overflow, NULL dereference, `assert()` abort, or untrusted-xenstore read:
  - `LIBXL_DEFINE_DEVID_TO_DEVICE` (3800-3835) and `LIBXL_DEFINE_UPDATE_DEVID` (3772-3783) operate on dom0-owned `/libxl/<domid>/` xenstore paths rather than guest-writable `/local/domain/<domid>/`.
  - `GCREALLOC_ARRAY` (4331-4334) call sites in `flexarray.c:54` (reachable from QMP JSON parsing via `libxl_json.c`) are bounded by `QMP_MAX_SIZE_RX_BUF` in `libxl_qmp.c:1612`; call sites in `libxl_usb.c:934,1023` belong to PVUSB (`vusb`), which Qubes OS does not use (Qubes uses `qubes-app-linux-usb-proxy` over qrexec) and whose node count is bounded by xenstore quotas far below `ARRAY_SIZE_OK`.
  - `COMPARE_DISK` (4726) compares `vdev` strings read from dom0-owned `/libxl/.../dev` and checked non-NULL in `libxl__disk_from_xenstore` (`libxl_disk.c:681-686`).
- XSA history checks (`XSA-57`, `XSA-175`, `XSA-258`, `XSA-368`, `XSA-409`, `XSA-443`) confirmed the two sites inside 3541-4857 (`struct libxl__bootloader_state::time` at line 3698 from XSA-443; `libxl__domain_set_paging_mempool_size` prototype at lines 4833-4834 from XSA-409) are present and no XSA-175-style untrusted frontend xenstore reads exist in this chunk.

## Verification of `scope.tsv` reachability note

`scope.tsv` assigns class `G` to `tools/libs/light/libxl_internal.h` with the note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.

Checked against lines 3541-4857:
- The file-level `G` classification is inherited from the `libxl_*.c` compilation units that include `libxl_internal.h`.
- Within chunk `X44-0235` specifically, none of the 20 inline functions read xenstore nodes or QMP replies or accept untrusted guest/stubdom/driver-domain parameters. Only `libxl__ctx_lock` and `libxl__ctx_unlock` execute on guest/stubdom/driver-domain event callbacks (operating strictly on dom0's `ctx->lock`), and `libxl__save_helper_inuse` is unreachable from untrusted domains under Qubes OS defaults. Effectively, all 20 functions in this chunk are toolstack-internal (D0-equivalent in input trust), even though the header as a whole is shared with class-G compilation units.

## Comparison with `r43`

Diffing `trees/r43/tools/libs/light/libxl_internal.h` against `trees/r44/tools/libs/light/libxl_internal.h` over this chunk's range showed only two changes:
1. `r44` added `struct libxl__qemu_available_opts` and `qemu_opts`/`dm` fields to `struct libxl__dm_spawn_state` (lines 4098-4116).
2. `r44` fixed `libxl__get_targetmem_fudge` (lines 4710-4713) to guard `info->video_memkb != LIBXL_MEMKB_DEFAULT` before adding to `mem_target_fudge` (in `r43`, `info->video_memkb` was added unconditionally; still dom0-configured only, not guest-controlled).
