# PATCH-SPEC for EXP-U69-07 (for Claude patch writer)

Read `drivers/block/xen-blkback/{common.h,blkback.c,xenbus.c}`.

## Required fix (in words)
- Move `drain` (`atomic_t`) and `drain_complete` (`struct completion`) from `struct xen_blkif` into `struct xen_blkif_ring` (initializing `init_completion(&ring->drain_complete)` in `xen_blkif_alloc_rings()` and checking `ring->drain` / completing `&ring->drain_complete` in `xen_blkbk_unmap_and_respond_callback()`), or serialize cross-ring drains if barrier semantics across all rings are desired.
- Move `overflow_max_grants` from `struct xen_vbd` into `struct xen_blkif_ring` (as a `bool` owned exclusively by that ring's `xenblkd` kthread), eliminating the cross-ring bitfield race and cross-ring flag clobbering.
