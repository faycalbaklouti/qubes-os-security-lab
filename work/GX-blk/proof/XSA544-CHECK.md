# XSA-544 check (12 Dec 2026)

- torvalds/linux master = c7e6e95444f8ce006354c276220cbcf1948d086a (git ls-remote, 12 Dec), the same base the kits and GX kernels use.
- Both XSA-544 Linux patches are already in that base: git apply -R --check succeeds for xsa544-linux-1.patch and xsa544-linux-2.patch.
  Upstream commits: d03e35d8317a "xen/events: take xenbus device reference for events" and
  9a4a429a9682 "xen/blkback: avoid freeing xenbus-device before end of use" (both committed 2026-12-09).
  xsa544-linux-2.patch result blob 63b8d5b743d2 equals the "index" pre-image of our blkback patch.
- So "on top of both XSA-544 patches" and "on the current upstream tree" are the same tree; our three patches git-am cleanly there
  (G-linux-rfc/kits/*/git-am.log, and GX-kernels/src-patched commits c759eba44, 5d8bc8995, c9a021298).
- Overlap: none. XSA-544 fixes a use-after-free on device teardown (device refcount in events_base.c; device_ref in
  connect_ring()/xen_blkif_disconnect()). Ours: blkfront talk_to_blkback() re-entry (1/2), blkfront_connect() in
  BLKIF_STATE_ERROR (2/2), blkback ring->active set in read_per_ring_refs() instead of xen_blkif_alloc_rings() (1/1).
  Different functions/hunks. With blkback 1/1 an inactive ring is skipped in the per-ring loop, but the XSA-544
  put_device() sits after the loop and still runs, so the reference taken in connect_ring() is still dropped.
- The GX test kernels (stock and patched) are built from c7e6e95444f8, so they include XSA-544.
