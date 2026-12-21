# Findings — X44-0136 (`xen/common/page_alloc.c:2974-3179`)

No leads.

## Why the Bug-Class Pass Found Nothing

Every function in chunk `X44-0136` (`free_domstatic_page`, `prepare_staticmem_pages`, `acquire_staticmem_pages`, `assign_domstatic_pages`, `acquire_domstatic_pages`, `acquire_reserved_page`) sits inside `#ifdef CONFIG_STATIC_MEMORY` (`xen/common/page_alloc.c:2946-3169`), followed only by trailing editor comments (`3171-3179`).

In `xen/common/Kconfig:194-196`, `CONFIG_STATIC_MEMORY` requires `DOM0LESS_BOOT && HAS_DEVICE_TREE_DISCOVERY`. Qubes OS builds Xen for x86_64 (`xen/.config` sets `CONFIG_X86_64=y` and leaves `CONFIG_DOM0LESS_BOOT`, `CONFIG_HAS_DEVICE_TREE_DISCOVERY`, and `CONFIG_STATIC_MEMORY` unset), matching `built=no` for all six functions in `chunks/X44-0136.tsv`. The sole shared caller in common code (`populate_physmap` at `xen/common/memory.c:334`) is guarded by `is_domain_using_staticmem(d)`, which evaluates to compile-time constant `0` because `CDF_staticmem` is `0` when `CONFIG_STATIC_MEMORY` is unset (`xen/include/xen/domain.h:70`). All other callers live in ARM, RISC-V, or device-tree files.

The `r43` copy (`xen/common/page_alloc.c:2743-2948`) is byte-identical to `r44:2974-3179` and is likewise excluded from the Qubes build. One minor logic quirk observed in the uncompiled code (`acquire_domstatic_pages:3125` passing `memflags & MEMF_no_scrub` as `need_scrub` to `unprepare_staticmem_pages`) is not a lead: the function is `__init`, device-tree-only, called with `memflags = 0`, and never built on Qubes OS.

## Scope Note Check

`scope.tsv` classifies `xen/common/page_alloc.c` as class `G` (guest-reachable memory operations), which holds for the file as a whole. For chunk `X44-0136` specifically (`2974-3179`), no domain type under Qubes OS defaults reaches any code in this range because the entire block is guarded by `#ifdef CONFIG_STATIC_MEMORY` and is not built.
