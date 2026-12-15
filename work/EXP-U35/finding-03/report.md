# finding-03: rutabaga_gfx cross-domain: a ring blob with no memory entries panics the device server

**What breaks.** A guest can create its cross-domain query ring as a guest blob with zero memory entries. The first reply rutabaga writes into the ring indexes `iovecs[0]` of an empty list and panics, which kills the vring worker and leaves the guest without a GPU device.

| | |
|---|---|
| Component | rutabaga_gfx 0.1.85 `src/cross_domain/common.rs:155-158` (`write_to_ring`); the same line in upstream main 5b1daf8 (`common.rs:159`) |
| Who triggers it | the qube that owns the device |
| Effect | the qube's own device server thread panics. Self-only availability |
| Affected setup | none shipped (unreleased Qubes code) |
| Kind (suggested) | `bug:low` |
| Evidence tier | harness (server's real `Renderer`, crates.io rutabaga_gfx 0.1.85) and target 1 fuzzing |

## Mechanism

`RESOURCE_CREATE_BLOB` accepts `nr_entries = 0` for a guest blob; the server passes an empty iovec list, rutabaga's cross-domain component accepts it, `INIT` accepts it as the query ring, and

```rust
let slice = unsafe { std::slice::from_raw_parts_mut(iovecs[0].base as *mut u8, iovecs[0].len) };
```

panics with "index out of bounds: the len is 0 but the index is 0".

The same function copies 8 bytes into `opaque_data_slice[0..8]` for a readable eventfd without checking the slice length (`common.rs:205-207`), which panics the rutabaga worker when the channel ring is shorter than the reply header plus 8 bytes and the compositor passed an eventfd. This second case was found by reading the code; no run demonstrates it.

## Result (build host, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, KSM on)

| Run | Stock 0.1.85 | Fix | Fix reverted |
|---|---|---|---|
| `poc/xdomain.rs emptyring` | panic `common.rs:158:59 index out of bounds`, exit 101 | `Err(InvalidIovec)`, exit 0 | same panic, exit 101 |
| target 1 reproducer `poc/t1-rutabaga-empty-ring.bin` (806 B, `-runs=3`) | rutabaga's `cross domain` worker thread panics at `common.rs:158:59` | hardened build (also carries ledger e4 and fix 02): runs in 14 ms | |

In the `xdomain.rs` run the panic happens in the vring thread, when rutabaga writes a reply to the ring synchronously; in the fuzzer reproducer it happens in rutabaga's own worker thread, when it writes the compositor's reply. Target 1 stage A2 found it 30 times (`../fuzzing/A2-buckets.txt`). Logs: `../evidence/xdomain-pinned-stock-vs-fixed.log`, `third-arm-revert.log` (rutabaga-only comparison), `t1-empty-ring-replay.log` (fuzzer reproducer).

## Fix

`patch/0002-cross_domain-don-t-index-an-empty-ring-iovec-list-or.patch` (+5 -1): use `iovecs.first()` and return `InvalidIovec`; check the event slice length before copying. Applies to upstream main 5b1daf8.

## Duplicate check (14 Dec 2026)

Not in tracker submissions, advisories, proofs or the judge queue; no issue or PR at magma-gpu/rutabaga_gfx or google/crosvm.

## Recommendation

Low priority. Send with finding-02 and finding-04 as one upstream series if the judge sends finding-02; otherwise tracker-only.
