Accessing guest memory through lazy Xen grant mappings can crash the calling process. This is the `MmapXenFlags::GRANT | NO_ADVANCE_MAP` mode, where grant pages are mapped only when accessed. Several accesses use the unmapped placeholder address instead of mapping the grant pages first:

1. `MmapRegion::get_slice` offsets the placeholder pointer, which starts at null, and Miri reports this as undefined behaviour.
2. `copy_to_volatile_slice` (including overlapping copies across grant pages) and atomic `load`/`store` dereference the placeholder, and the process dies with `SIGSEGV`.
3. `VolatileArrayRef` maps `nelem` bytes instead of `nelem * size_of::<T>()`, so an array copy that crosses a page crashes.
4. `get_host_address` returns `Ok(placeholder + offset)` instead of `Err(HostAddressNotAvailable)`.

See [`get_slice` in xen.rs](https://github.com/rust-vmm/rust-vmm/blob/e2a837dd28310c102e2204cb97e63de74dc8cdc2/vm-memory/src/mmap/xen.rs#L358-L380) for the first case. The file is unchanged on current main. A vhost-user backend that maps guest memory this way would probably crash on a guest request. But I tested with a dom0 process calling vm-memory directly, not with a backend.

The patch adds `test_lazy_grant_*` tests in `vm-memory/src/mmap/xen.rs`. With mocked Xen ioctls on main `e2a837d` they fail natively and under nightly Miri. With the fix they pass, and so does `cargo test -p vm-memory --all-features`. I also ran the same cases on real grant pages, with a Fedora 44 guest on bare-metal Qubes OS 4.3.2 (Xen 4.19.6) exporting 16 pages to dom0. There the Qubes fork crashed on the atomic, cross-page array and overlapping copy cases and returned `Ok(0x100)` from `get_host_address`, and all four pass with the same fixes in [QubesOS/rust-vmm#1](https://github.com/QubesOS/rust-vmm/pull/1).

Patch: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/patches/verified/ecosystem-xenstored-20261211/28-rust-vmm-upstream-lazy-grant-safety-v2.diff. It keeps lazy accesses behind guards that map the exact byte range first, uses wrapping arithmetic for placeholder offsets, and maps array byte lengths. I can't provide the DCO sign-off this project requires, so I've linked the patch here for a maintainer to take over.

Logs: [mocked runs](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/rust-vmm__rust-vmm__issue-221/README.md), [live run](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__rust-vmm__1/README.md).

<details><summary>Decisive lines: mocked runs on main, live runs on the fork</summary>

Mocked Xen ioctls, main `e2a837d`, without the fix:

```
test mmap::xen::tests::test_lazy_grant_slice_copy ... error: Undefined Behavior: in-bounds pointer arithmetic failed: attempting to offset pointer by 256 bytes, but got null pointer
  process didn't exit successfully: `... test_lazy_grant_atomic_access` (signal: 11, SIGSEGV: invalid memory reference)
thread 'mmap::xen::tests::test_lazy_grant_array_guard_uses_byte_length' panicked at vm-memory/src/mmap/xen.rs:1380:9:
  left: 1024
 right: 8192
```

Real grant pages, fork `os-handle` `f811a5d` (stock) and QubesOS/rust-vmm#1 (`14af345`). CRASH is the process dying with `SIGSEGV`.

```
stock:  [case host_addr             ] EXIT 0   | get_host_address(0x100) -> Ok(0x100)
stock:  [case unguarded_ref         ] CRASH Some(-1)
stock:  [case array_cross_page      ] CRASH Some(-1)
stock:  [case overlap_copy          ] CRASH Some(-1)
#1:     [case host_addr             ] EXIT 0   | get_host_address(0x100) -> Err(HostAddressNotAvailable)
#1:     [case unguarded_ref         ] EXIT 0   | get_atomic_ref -> Err(UnsupportedLazyMapping)
#1:     [case array_cross_page      ] EXIT 0   | array_cross_page copy_to=[0x1111222233334444, ...]
#1:     [case overlap_copy          ] EXIT 0   | overlap_copy (16 KiB shifted +16B across real Xen grant pages): mismatches=0/16384
```

</details>

Written with AI assistance: AI models found these bugs by code reading, wrote the patch and its tests, ran the mocked and live tests, and wrote this text, and nobody re-ran the tests by hand.
