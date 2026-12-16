BLOCKING: none

NON-BLOCKING:
- The smallest fix is to treat lazy grant addresses as offsets, map exactly the bytes each operation needs and reject references that would outlive the mapping. | The diff stays within that scope.
- `vm-memory/src/mmap/xen.rs:381-395,1153-1164` owns the mapping decision. `vm-memory/src/volatile_memory.rs:345-367,387-389` owns its lifetime. Offset calculations at `xen.rs:392` and `volatile_memory.rs:525,553,1197` construct distinct views. | Keep all four wrapping operations. Reverting them passes the unit tests, but those tests cannot establish that arithmetic on an unmapped pointer is valid.
- `volatile_memory.rs:1159,1164` repeats the byte calculation in `to_slice()` at `1178`. | Keep the direct calculations. Delegating through `to_slice()` would clone the bitmap at `1179` just to obtain a guard.
- `volatile_memory.rs:626-649,1291` computes the copy length once and delegates the array copy. | Keep the overlap branch. Removing it alone fails `unit-arms.log:75-76`. The existing copy helpers at `1463-1488` require non-overlapping memory and guard the entire supplied slice, so both bounded subslices are necessary.
- `volatile_memory.rs:207,244,274,719-724` shares the permanent-mapping check. The atomic operations at `880-886,891-898` repeat the size and alignment checks but require different guards. `mmap/mod.rs:165-178` checks the region address before rejecting a missing mapping. | Keep these checks. The existing `get_atomic_ref()` cannot hold a temporary mapping for the returned reference.
- I searched `vm-memory/src` for guard constructors, byte-length conversions, overlap checks, atomic helpers and grant fixtures. | `MmapRange::initialized`, `page_size()` and the mock ioctl already supply the test setup. `bytes.rs:433-447` has a shared atomic test, but it uses relaxed ordering and does not exercise the three reference-returning APIs.
- `mmap/xen.rs:1368` explicitly clears a newly extended temporary file. | This initialization is redundant and could be dropped. Keep all six tests. The guard-length assertions at `1404-1405` check public byte counts, and `1441-1442` reproduce the empty-access panic. Neither merely checks a private guard condition.
- Public behavior changes beyond the crashing operations: array guards report bytes on every backend, lazy reference requests return `Unsupported` before alignment checks, and null-backed regions return `HostAddressNotAvailable` after bounds validation. | These follow from the corrected contracts. The diff changes no mapping defaults, atomic ordering, existing tests or unrelated operators.

CHOICE: n/a

VERDICT: ship
