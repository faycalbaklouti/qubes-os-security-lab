# xen-blkback shares barrier drain state and a grant overflow bitfield across rings

On multi-queue virtual disks, the block backend updates two device-wide fields from separate per-ring kernel threads without synchronization. One ring can clear the barrier drain flag while another ring still has I/O in flight, and concurrent rings race on a shared bitfield word.

This correctness and data-race bug shows no memory corruption and stays low priority and tracker-only.

## Root cause

1. The barrier drain counter and completion (`drivers/block/xen-blkback/common.h:314-315`) belong to the whole device rather than each ring. In `xen_blk_drain_io()` (`blkback.c:1019-1041`), a barrier request on ring 1 with no in-flight I/O resets the shared drain flag to zero at line 1040. Ring 0 then exits its drain wait at line 1037 while its own I/O is still pending.
2. The `overflow_max_grants` flag (`common.h:233`) is a 1-bit field in `struct xen_vbd` written without a lock from per-ring kernel threads at lines 177, 400, and 874 of `blkback.c`. Concurrent rings race on the bitfield word, and a purge on one ring clears the flag for another ring.

## Affected versions

- Linux `v6.18.68`, Linux `v7.3.9`, and `linux-next` (`3d13cb0c61f3`)

## Duplicate check

Absent from existing tracker advisories, submission records, and xenbits advisories through XSA-552.

Written with AI assistance: Gemini 4 Neon performed the static source audit of Linux 6.18.68 and 7.3.9 without running a live test.
