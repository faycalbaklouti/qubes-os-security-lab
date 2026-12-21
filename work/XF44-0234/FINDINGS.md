No leads

The chunk (`tools/libs/light/libxl_internal.h:2294-3540`) is a dom0 libxl internal header section consisting of struct/typedef declarations, comments, 10 convenience macros (`DEVICE_MODEL_XS_PATH`, `EGC_GC`, `LIBXL_INIT_EGC`, `EGC_INIT`, `CTX_UNLOCK_EGC_FREE`, `AO_CREATE`, `AO_INPROGRESS`, `AO_CREATE_FAIL`, `AO_GC`, `STATE_AO_GC`), and 4 trivial `static inline` functions (`libxl__device_disk_local_init`, `libxl__conversion_helper_inuse`, `libxl__stream_read_inuse`, `libxl__stream_write_inuse`).

The bug-class pass found nothing for two reasons:
1. All 4 compiled inline functions sit strictly on dom0-only paths (`libxl_bootloader.c` when `info->bootloader` is configured, and `libxl_convert_callout.c` / `libxl_stream_read.c` / `libxl_stream_write.c` for migration/save-restore/COLO/Remus), take no untrusted inputs, and perform only a single field write (`dls->rc = 0`) or boolean read (`chs->child.pid >= 0`, `stream->running`). No untrusted qube, stub domain, or driver domain can reach or influence them under Qubes OS defaults.
2. The 10 macros that are expanded in guest-facing libxl `.c` files (`DEVICE_MODEL_XS_PATH`, `EGC_*`, `AO_*`, `STATE_AO_GC`) were audited along with their call sites and `libxl_event.c` locking/cleanup paths: none introduce arithmetic/size bugs, double-evaluation side effects, lock-ordering/UAF defects, uninitialized-state bugs, or guest-triggerable assertions.

Note on `scope.tsv`: the file-level `G` classification and reachability note for `tools/libs/light/libxl_internal.h` are accurate for the header as a whole (and for the macros/structs in this range used by guest-facing `.c` files), but none of the 4 compiled inline functions in lines `2294-3540` are guest-, stubdom-, or driver-domain-reachable under Qubes defaults.
