# xen-blkback: rings of one disk share a barrier drain flag, so one ring can end another's drain early [bug:low]

On a multi-queue virtual disk, a write barrier on one ring can clear the drain flag that another ring is waiting on. That ring then stops waiting for its own requests in flight and lets the barrier pass early. Only the ordering of the frontend's own writes to its own disk is affected, so this is a correctness bug without a security boundary.

## Where it is

Identical in Linux 6.18.68 and 7.3.9 (`drivers/block/xen-blkback/`):

- `drain` and `drain_complete` belong to `struct xen_blkif` (one per disk), while `inflight` belongs to each ring (`common.h`).
- `xen_blk_drain_io()` sets `blkif->drain = 1`, waits until its own ring's `inflight` is zero or until `blkif->drain` is cleared, and then clears `blkif->drain`. A second ring that starts and finishes a barrier with nothing in flight clears the flag while the first ring still waits, and the first ring's loop exits on `!atomic_read(&blkif->drain)`.
- `overflow_max_grants` is a one-bit field written without a lock from the ring threads. The other bits in that word are set only at connect time, so a lost update can only affect this hint.

## What a fix has to do

Make the drain state per ring, next to `inflight`, so each ring's barrier waits only for its own requests. No patch was written for this note.

Written with AI assistance: Gemini 4 Neon found the shared state by source review, and Claude Opus 5.5 re-read the code, checked the bitfield's neighbours and wrote this note. Nothing was run.
