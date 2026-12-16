# QubesOS/qubes-core-qubesdb#88: rewrite, narrowed to the storage limit

Head read: `d6b5e283` (tree `a68426ed`), base `main` `ec6e8299`. No comments or reviews.
Written by Claude Opus 5.5 in this lane (RESUBMIT-V3-core-qubesdb).

## Why not keep the code

The one commit does five things:

1. Per-VM entry and byte quota in dom0's daemon (proven live on 12 Dec).
2. Stop reading the vchan once 1 MiB of replies is queued (not tested live;
   starius's open PR #80 already bounds the queued output, so this part would duplicate it).
3. Non-blocking Xen vchan in `init_vchan()` plus exact-length `libvchan_recv()`
   checks (what QubesOS/qubes-issues#7269 asks for; not tested live).
4. Reject, instead of truncate, a 64-byte path without a NUL in `verify_hdr()`.
5. Disconnect a local client that sends `data_len >= QDB_MAX_DATA`.

That breaks "one problem per PR" (C1.6), and items 2, 3 and 5 ship untested.
Item 1 also counts the store twice: `qubesdb_vm_quota_allows()` searches for the
key before `qubesdb_insert()` searches it again, and a per-entry `from_vm` flag
plus two counters are kept in step in three places.

The original code's writer can't be traced to a readable Claude transcript, so
the rule asks for every changed line to be written again here anyway.

## What the revision does

Only item 1, the problem the PR's live proof shows: root in a qube can make
that qube's daemon in dom0 store, and hold in memory, everything it writes.

- `struct qubesdb` keeps one `size` counter (bytes of entries and values),
  updated by `qubesdb_write()` and `qubesdb_remove()`, the owner of the entries.
- `handle_write()` refuses a write from the VM (dom0's daemon, vchan side) that
  would take `size` past 16 MiB, through the existing `discard_data_and_send_error()`.
  Only when the cheap check fails does it look the key up, so a replacement is
  credited with the old value (council round 2). The connection stays up. dom0's own
  writes are never refused.
- No per-entry flag, no second counter, no new helper, no lookup on normal writes.
  Entry count is bounded by the same byte limit because each entry is charged its
  struct size.

Final: commit `ecd32b7a`, tree `f8f46463`, 3 files +26 (old head 4 files +80/-11).
Shape round 3: ship. Code written by Claude Opus 5.5 in this lane; nothing reused
from the old head or from RESUBMIT-CODE-core-qubesdb-w2 (which wrote no code).

## What moves to tracker notes

Items 2-5 go to `TRACKER-NOTES.md` (item 2 as covered by PR #80). The PR no
longer says "Related to QubesOS/qubes-issues#7269": that issue is about blocking
vchans, which this PR no longer touches.

## Commit layout and tests

One fix commit. The repository has no unit-test target and CI only builds
packages (guide section 3), so there is no test commit; the patch is checked
by building the packages and the end-to-end run in a qube.

Title: `daemon: limit how much a VM can store in dom0's qubesdb [bug:low]`.
Kind `pr-revision` (code, commit and title change).
