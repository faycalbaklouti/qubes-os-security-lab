# PLAN: QubesOS/qubes-core-qubesdb#88 revision

## Problem

dom0 runs one `qubesdb-daemon` per qube. Every write the qube's daemon forwards
over the vchan is stored in dom0's copy with no limit: on 12 Dec, 40,000 writes of
3,000 bytes from root in a qube grew that dom0 process from 2 MB to 124 MB RSS.

## Options

A. Keep the current PR: per-entry `from_vm` flag, two counters (entries, value
   bytes), `qubesdb_vm_quota_allows()` doing its own lookup, a queued-reply cap,
   plus non-blocking vchan and validation changes. +80/-11, five changes, three untested.

B. One size counter in `struct qubesdb`, owned by `qubesdb_write()`/`qubesdb_remove()`
   (each entry charged `sizeof(struct qubesdb_entry) + value_len`); `handle_write()`
   refuses a vchan write in dom0's daemon when `size + sizeof(entry) + data_len`
   exceeds 16 MiB, with `discard_data_and_send_error()`. Counts dom0's own entries too
   (a few KB in practice) but never refuses dom0 writes. Slightly conservative on
   overwrites at the cap (the old value isn't subtracted in the check). About 20 lines.

C. Like B but with the check inside `qubesdb_write()` (new `from_vm` argument):
   exact on overwrites, but every caller changes signature and the store learns
   about the vchan, and `handle_write()` already turns a `qubesdb_write()` failure
   into a disconnect, which a limit shouldn't do.

## Trade-offs

- B vs A: one problem, one counter, no second search; loses the separate entry
  limit (the per-entry charge bounds it: at most ~170k empty entries) and the
  VM/dom0 split (dom0's entries are tiny; dom0 writes are never refused).
- B vs C: C is exact at the cap, but the cap is a safety bound no real qube gets
  near, and C spreads the change over every `qubesdb_write()` caller.
- Logging: one `fprintf(stderr, ...)` per refused write, like the file's other
  VM-triggered recovery paths ("invalid data received from peer"); no static flag.

## Maintainers' preference (evidence)

- Reuse `discard_data_and_send_error` for refusals, keep request/response pairing
  (marmarek on #72: "Or, simply use `discard_data_and_send_error` here").
- Split unrelated changes (#38); smallest change, no new helpers (guide section 8).
- PR #80 (starius, open) bounds the vchan output queue; we don't duplicate it.

## Choice

B. Tests: no unit-test target in the repository; verify by RPM builds and the
end-to-end flood on bare-metal Qubes OS 4.3.2 (stock, patched, reverted, normal use).
