### Affected version

vm-memory on rust-vmm main at e2a837d (tested). `vm-memory/src/mmap/xen.rs` is unchanged on current main e7976dd.

### Brief summary

Accessing guest memory through lazy Xen grant mappings can crash the calling process. This is the `MmapXenFlags::GRANT | NO_ADVANCE_MAP` mode, where grant pages are mapped only when accessed. Several accesses use the unmapped placeholder address instead of mapping the grant pages first:

1. `MmapRegion::get_slice` offsets the placeholder pointer, which starts at null; Miri reports this as undefined behaviour.
2. `copy_to_volatile_slice` (including overlapping copies across grant pages) and atomic `load`/`store` dereference the placeholder, and the process dies with `SIGSEGV`.
3. `VolatileArrayRef` maps `nelem` bytes instead of `nelem * size_of::<T>()`, so an array copy that crosses a page crashes.
4. `get_host_address` returns `Ok(placeholder + offset)` instead of `Err(HostAddressNotAvailable)`.

The code is at [`get_slice` in xen.rs](https://github.com/rust-vmm/rust-vmm/blob/e2a837dd28310c102e2204cb97e63de74dc8cdc2/vm-memory/src/mmap/xen.rs#L358-L380). A vhost-user backend that maps guest memory this way would probably crash on a guest request; I tested with a dom0 process calling vm-memory directly, not with a backend. I know of no workaround.

Patch: [28-rust-vmm-upstream-lazy-grant-safety-v2.diff](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/patches/verified/ecosystem-xenstored-20261211/28-rust-vmm-upstream-lazy-grant-safety-v2.diff). It keeps lazy accesses behind guards that map the exact byte range first, uses wrapping arithmetic for placeholder offsets, maps array byte lengths, and returns `HostAddressNotAvailable`. I can't provide the DCO sign-off this project requires, so I've linked the patch here for a maintainer to take over. The same fixes are in [QubesOS/rust-vmm#1](https://github.com/QubesOS/rust-vmm/pull/1), where they were run against real grant pages.

### Steps to reproduce

1. Check out main at e2a837d and apply only the test hunks of the patch (`test_lazy_grant_*` in `vm-memory/src/mmap/xen.rs`).
2. Run:

```
cargo test -p vm-memory --all-features
```

3. Run the same tests under nightly Miri with Tree Borrows.

### Expected behavior

Lazy accesses map the grant pages they touch first, and `get_host_address` returns `Err(HostAddressNotAvailable)` when there is no host mapping.

### Actual behavior

The slice, array and atomic tests kill the test process with `SIGSEGV` (undefined behaviour under Miri), and `get_host_address` returns `Ok(0x100)`.

### Additional information

Decisive lines from the mocked-ioctl runs on main e2a837d:

```
test mmap::xen::tests::test_lazy_grant_slice_copy ... error: Undefined Behavior: in-bounds pointer arithmetic failed: attempting to offset pointer by 256 bytes, but got null pointer
  process didn't exit successfully: `... test_lazy_grant_atomic_access` (signal: 11, SIGSEGV: invalid memory reference)
thread 'mmap::xen::tests::test_lazy_grant_array_guard_uses_byte_length' panicked at vm-memory/src/mmap/xen.rs:1380:9:
  left: 1024
 right: 8192
```

With the patch, the 7 lazy-grant tests pass under Miri, `cargo test -p vm-memory --all-features` passes (143 unit + 36 doc tests), the same with `--no-default-features --features xen,backend-mmap,backend-atomic`, and clippy shows no new warnings. Full logs: [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/rust-vmm__rust-vmm__issue-221/README.md).

I also ran the same cases on real grant pages: bare-metal Qubes OS 4.3.2 (Xen 4.19.6), a Fedora 44 guest exporting 16 grant pages through `/dev/xen/gntalloc`, dom0 mapping them through `/dev/xen/gntdev` with `GuestMemoryMmap`. The stock Qubes fork (`os-handle` f811a5d) crashed on the atomic, cross-page array and overlapping copy cases and returned `Ok(0x100)` from `get_host_address`; with QubesOS/rust-vmm#1 all four pass. Details: [live proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__rust-vmm__1/README.md).

<details><summary>Live run, decisive lines</summary>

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

CRASH is the process dying with `SIGSEGV`.

</details>

AI models found these bugs by reading the code, wrote the patch and its tests, ran the mocked and live tests, and wrote this text; nobody re-ran the tests by hand.
