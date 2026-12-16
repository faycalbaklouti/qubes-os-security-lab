With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, a lazy region has no host mapping, so its slices carry a placeholder address (null plus the offset). `PtrGuard` maps the grant pages on each access. Operations that skip the guard or pass the wrong length crash the backend with SIGSEGV on first use. The affected operations are slice-to-slice copies, atomic loads and stores (used for virtio queue indexes), copying a `u64` array across a page, and overlapping copies within the region. An empty slice at a page boundary panics. `get_host_address()` returns the placeholder, which looks valid and faults when used.

Copies and atomic loads and stores now map their pages through the existing guard. Array guards are sized in bytes, and an empty access maps nothing. Overlapping copies within one lazy region use a temporary buffer because the two mappings are separate. `get_atomic_ref()`, `aligned_as_ref()` and `aligned_as_mut()` return an `Unsupported` I/O error for lazy memory, because the reference would outlive the mapping. `get_host_address()` returns `HostAddressNotAvailable`.  

The same code is in rust-vmm main.

[collapsed: Testing and verification]

[collapsed: Before (stock os-handle)]

[collapsed: After (this branch)]

[collapsed: Regression (normal use, all three builds)]

[collapsed: Unit tests (cargo test -p vm-memory --features xen,backend-bitmap)]

Related to rust-vmm/rust-vmm#221

Written with AI assistance: AI models found the bugs, wrote the patch, the tests and this text, and ran the unit and live tests, with no step checked by hand.
