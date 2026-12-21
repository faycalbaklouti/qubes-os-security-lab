# Findings — X43-0078

No leads.

## Why the bug-class pass found nothing

Chunk `X43-0078` covers lines `3592-4898` of `tools/libs/light/libxl_internal.h` in tree `r43`. Across all 1307 lines (20 `static inline` functions plus struct definitions, function prototypes, and helper macros), no function or macro consumes untrusted data from an HVM/PVH guest, a stub domain, or a driver domain:

- Every one of the 20 inline functions operates solely on trusted dom0 toolstack state: compile-time `offsetof`/`sizeof` lookups on `libxl_domain_config` (`libxl__device_type_get_{ptr,elem,num}`), a dom0 child PID check (`libxl__save_helper_inuse`, unreachable under Qubes defaults because Qubes does not use save/restore), recursive `pthread_mutex` lock/unlock wrappers on `libxl_ctx` (`libxl__ctx_{lock,unlock}`), dom0 NUMA placement bitmap helpers (`libxl__numa_candidate_*`), IDL default/emptiness predicates for dom0 config serialization (`libxl__defbool_is_default`, `libxl__hwcap_is_default`, `libxl__string_list_is_empty`, `libxl__key_value_list_is_empty`, `libxl__timer_mode_is_default`, `libxl__string_is_default`), dom0 HVM memory fudge and ACPI defbool helpers (`libxl__get_targetmem_fudge`, `libxl__acpi_defbool_val`), and formatting the dom0 QMP socket path from compile-time `XEN_RUN_DIR` and dom0-assigned `domid` (`libxl__qemu_qmp_path`).
- Every macro in lines `3592-4898` (`LIBXL_DEFINE_DEVICE_*`, `LIBXL_DEFINE_UPDATE_DEVID`, `LIBXL_DEFINE_DEVID_TO_DEVICE`, `DEFINE_DEVICE_TYPE_STRUCT`, `ARRAY_SIZE_OK`, `GCNEW`, `GCNEW_ARRAY`, `GCREALLOC_ARRAY`, `GCSPRINTF`, `LOG*`, `CTX_LOCK`/`CTX_UNLOCK`, `LIBXL_TAILQ_INSERT_SORTED`, `CTYPE`, `COMPARE_*`) was checked across all expansion and call sites in `r43/tools/libs/light/`. Xenstore-reading macros (`LIBXL_DEFINE_DEVID_TO_DEVICE`, `LIBXL_DEFINE_UPDATE_DEVID`) read exclusively from dom0-only `/libxl/<domid>/...` paths, `COMPARE_DISK` only compares `vdev` strings validated non-NULL from `/libxl/<domid>/...`, `LIBXL_TAILQ_INSERT_SORTED` runs under `CTX_LOCK` on dom0-managed queues, and `GCREALLOC_ARRAY` / `ARRAY_SIZE_OK` call sites cannot be driven to `nmemb <= 0` or overflow by guest/stubdom input (`libxl__ev_qmp` caps QMP messages at 1 MB).
- All 6 XSAs in `xsa-history.tsv` (`XSA-57`, `XSA-175`, `XSA-258`, `XSA-368`, `XSA-409`, `XSA-443`) and both Qubes patches touching lines `3592-4898` (`0612` at line `3632`, `1014` at lines `4853-4854`) introduce only struct fields or prototypes in this chunk, with no defect in `libxl_internal.h:3592-4898`.

## Verification of `scope.tsv` reachability note

`scope.tsv` classifies `tools/libs/light/libxl_internal.h` as class `G` with the note: *"libxl reads xenstore nodes a guest (its own /local/domain/<id>/ tree), a stub domain (device-model/<id>/) or a driver-domain backend (sys-net, sys-usb) can write, or QMP replies"*.

For the header file as a whole, class `G` follows the wave rule that a header inherits the highest class of the `.c` units using its inline functions (`libxl_event.c`, `libxl_qmp.c`, `libxl_dm.c`, `libxl_domain.c`, `libxl_create.c`, `libxl_device.c`). However, for this specific chunk (`3592-4898`), the reachability note overstates guest data exposure:

- None of the 20 inline functions in `3592-4898` reads xenstore or QMP replies or takes guest-, stubdom-, or driver-domain-controlled arguments.
- Only `libxl__ctx_lock`, `libxl__ctx_unlock`, `libxl__qemu_qmp_path`, `libxl__device_type_get_{ptr,elem,num}`, and `libxl__get_targetmem_fudge` execute along dom0 code paths that also handle guest/stubdom xenstore or QMP events, and even there they operate strictly on dom0-owned pointers, compile-time offsets/paths, or dom0-assigned domids.
- `libxl__save_helper_inuse` (`4291-4294`) is only called by dom0 save/restore stream code (`libxl_save_callout.c`, `libxl_stream_read.c`, `libxl_stream_write.c`), which Qubes does not use under defaults (`unreachable`), and the remaining 12 inline functions are dom0-only domain creation, NUMA placement, and config JSON serialization helpers.
