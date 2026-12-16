BLOCKING: none

NON-BLOCKING:
- The smallest fix is to let initialization continue without a Xen control handle and reject MFN mappings when that handle is unavailable. | Both hunks serve that purpose. Keep both.
- `try_init()` owns `xc_hnd` at `shmoverride/shmoverride.c:520-529`. `mmap_mfns()` checks it at lines 98-105 before its only mapping use at line 113. | Keep both checks. The first reports initialization failure; the second prevents an invalid mapping call. The repeated `#ifdef` accounts for the pointer and integer APIs, where zero is a valid descriptor.
- I searched the supplied source for `xc_hnd`, `XENCTRL_HAS_XC_INTERFACE`, the mapping and sizing helpers, `assign_off`, `EINVAL` and `MAP_FAILED`. | Reuse is already in place. `mmap_grant_refs()` uses the supplied descriptor at lines 124-132, and `mmap()` converts `NULL` to `MAP_FAILED` at lines 219-220. No existing handle validator or applicable C fixture appears in the supplied material.
- No hunk, branch or test remains to delete. No added test exercises only a guard. | Keep the separate cleanup defect at lines 583-593 outside this patch. The reported `locked` harness case fails on both trees.
- Any `xc_interface_open()` failure now permits grant initialization to continue, not just `EACCES`. The diagnostic identifies the unavailable mapping type. | Keep this scope: grant mappings do not use the handle. No existing comparison operator, default, device permission, protocol limit or test changes.

CHOICE: n/a

VERDICT: ship
