With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, grant pages are mapped on access. Several operations use the unmapped placeholder address instead, which can crash the calling process:

1. `MmapRegion::get_slice` offsets a null placeholder pointer, which Miri reports as undefined behaviour.
2. `copy_to_volatile_slice` (including overlapping copies across grant pages) and atomic loads and stores dereference the placeholder, causing `SIGSEGV`.
3. `VolatileArrayRef` maps `nelem` bytes instead of `nelem * size_of::<T>()`, so cross-page array copies crash.
4. `get_host_address` returns `Ok(placeholder + offset)` instead of `Err(HostAddressNotAvailable)`.

See [`get_slice` in xen.rs](https://github.com/rust-vmm/rust-vmm/blob/e2a837dd28310c102e2204cb97e63de74dc8cdc2/vm-memory/src/mmap/xen.rs#L358-L380). The file is unchanged on current main. A vhost-user backend that maps guest memory this way would probably crash on a guest request. I tested vm-memory directly in dom0, not in a backend.

The patch adds `test_lazy_grant_*` tests in `vm-memory/src/mmap/xen.rs`. With mocked Xen ioctls on main `e2a837d` they fail natively and under nightly Miri. With the fix they pass, and so does `cargo test -p vm-memory --all-features`. For the live tests, a Fedora 44 guest on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) exported 16 grant pages to dom0. The Qubes fork crashed on atomic access, cross-page array copies and overlapping copies. `get_host_address` returned `Ok(0x100)`. All four pass with the same fixes in [QubesOS/rust-vmm#1](https://github.com/QubesOS/rust-vmm/pull/1).

Patch: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/patches/verified/ecosystem-xenstored-20261211/28-rust-vmm-upstream-lazy-grant-safety-v2.diff. It keeps lazy accesses behind guards that map the exact byte range first, uses wrapping arithmetic for placeholder offsets, and maps array byte lengths. I can't provide the required DCO sign-off, so a maintainer would need to take over the patch.

Logs: [mocked runs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/rust-vmm__rust-vmm__issue-221/README.md), [live run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__rust-vmm__1/README.md).

[collapsed: Decisive lines: mocked runs on main, live runs on the fork]

Written with AI assistance: AI models found these bugs by code reading, wrote the patch and its tests, ran the mocked and live tests, and wrote this text, and nobody re-ran the tests by hand.
