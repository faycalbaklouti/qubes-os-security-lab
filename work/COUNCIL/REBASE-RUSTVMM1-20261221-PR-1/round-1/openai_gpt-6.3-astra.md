BLOCKING: none

NON-BLOCKING:
- Smallest fix | Keep lazy Xen addresses as offsets until access, map the required bytes for the duration of each operation, and reject references that would outlive the mapping. The diff does only that.
- State ownership | `vm-memory/src/mmap/xen.rs:374–399` identifies lazy slices; `MmapXen::mmap` at 1153–1165 handles empty mappings. `volatile_memory.rs:345–364` owns guard construction. Placeholder arithmetic occurs at `mmap/xen.rs:392` and `volatile_memory.rs:525,553,1197`. The copy and overlap decision lives at 626–650; the array delegates at 1291. Reference checks at 207, 244 and 274 share the predicate at 719–724. Atomic stores and loads at 879–899 need separate write and read guards. `mmap/mod.rs:165–179` handles host-address availability.
- Existing helpers | Searched for byte-length, mapping, alignment, overlap and atomic helpers. The array guards at `volatile_memory.rs:1159,1164` repeat the byte calculation in `to_slice()` at 1178, but avoid cloning the bitmap. `fds_overlap()` at `mmap/xen.rs:317` compares file ranges, not slice offsets. Keep the existing guard calls and overlap check.
- Tests | Delete none. `mmap/xen.rs:1352–1359` reuses `MmapRange::initialized(true)` and the mocked ioctl fixture. The array assertions at 1404–1405 check public byte lengths before the cross-page copy. The empty-access test at 1436–1444 exercises the former mapping panic. The reference and host-address tests check public errors, not private predicates. `bytes.rs:433–447` covers ordinary atomic accesses but not lazy reference rejection.
- Public behaviour and rebase | Multi-byte array guards now report bytes on every backend. Lazy references return `Unsupported`, and valid lazy host-address requests return `HostAddressNotAvailable` without changing bounds-error precedence. No defaults, atomic orderings or existing tests change. All seven range-diff entries are identical. Val’s `OwnedFd` change at `mmap/mod.rs:251–261` uses the separate non-Xen export path through `udmabuf.rs:123–177`; no patch hunk duplicates or conflicts with it. The reconstructed tree matches `89aaaeca2d67d61d4faca5dd14f0fc25e06337c8`.

CHOICE: n/a

VERDICT: ship
