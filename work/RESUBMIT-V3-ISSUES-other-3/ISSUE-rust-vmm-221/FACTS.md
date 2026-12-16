# FACTS: rust-vmm/rust-vmm#221

Kind and tag: bug, [bug:mid] (kept). No security claim; no security-grounds paragraph.

Title (new): vm-memory: accessing lazy Xen grant mappings can crash the process [bug:mid]
Lead (round 1): symptom first (accessing guest memory through lazy Xen grant mappings can crash the calling process), the flag combination in the next sentence, no possessive.

What breaks: in vm-memory's lazy Xen grant mode (`MmapXenFlags::GRANT | NO_ADVANCE_MAP`, pages mapped only when accessed), several accesses use the unmapped placeholder address instead of mapping the grant pages first. A process using such a region crashes with `SIGSEGV` on slice, array and atomic accesses, and `get_host_address` returns the placeholder as if it were a host address.

Who uses this mode: a vhost-user backend (device model) that maps guest memory with `GRANT | NO_ADVANCE_MAP`. A crash of such a backend on guest requests is an inference: the live run used a dom0 test process calling vm-memory directly, not a backend.

Defects shown (one short list, four items; each has before-fix evidence):
1. `MmapRegion::get_slice` offsets the placeholder pointer, which starts at null; Miri reports undefined behaviour ("in-bounds pointer arithmetic failed ... got null pointer").
2. Slice copies (`copy_to_volatile_slice`, including overlapping copies across grant pages) and atomic `load`/`store` dereference the placeholder: `SIGSEGV`.
3. `VolatileArrayRef` maps `nelem` bytes instead of `nelem * size_of::<T>()`: a cross-page array copy crashes, and the length test sees 1024 where 8192 are needed.
4. `get_host_address` returns `Ok(placeholder + offset)` (live: `Ok(0x100)`) instead of `Err(HostAddressNotAvailable)`.
Dropped (no before-fix evidence on any proof page): the zero-length `mmap(..., 0)` case; the claim that overlapping copies "defeat memmove overlap detection" (only the crash is observed).

Cause pointer: https://github.com/rust-vmm/rust-vmm/blob/e2a837dd28310c102e2204cb97e63de74dc8cdc2/vm-memory/src/mmap/xen.rs#L358-L380 (`get_slice`; the file is unchanged on current main e7976dd).

Observed, live (bare-metal Qubes OS 4.3.2, Xen 4.19.6, kernel 6.18.64; a Fedora 44 guest exported 16 grant pages with `/dev/xen/gntalloc`, dom0 mapped them through `/dev/xen/gntdev` with `GuestMemoryMmap`), on the Qubes fork's `os-handle` branch f811a5d vs QubesOS/rust-vmm#1 (14af345), which carries the same fixes:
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
(CRASH is the process dying with SIGSEGV, as the PR and proof table say.)

Observed, mocked Xen ioctls on upstream main e2a837d (decisive lines, verbatim from the logs):
```
test mmap::xen::tests::test_lazy_grant_slice_copy ... error: Undefined Behavior: in-bounds pointer arithmetic failed: attempting to offset pointer by 256 bytes, but got null pointer
  process didn't exit successfully: `... test_lazy_grant_atomic_access` (signal: 11, SIGSEGV: invalid memory reference)
thread 'mmap::xen::tests::test_lazy_grant_array_guard_uses_byte_length' panicked at vm-memory/src/mmap/xen.rs:1380:9:
  left: 1024
 right: 8192
```
After the patch: the 7 lazy-grant tests pass under Miri (Tree Borrows); `cargo test -p vm-memory --all-features` 143 + 36 doc tests pass; clippy shows no new warnings.

Expected: lazy accesses map the grant pages they touch first; `get_host_address` returns `Err(HostAddressNotAvailable)` when there is no host mapping.

Steps: the patch adds the tests that show this (`test_lazy_grant_*` in `vm-memory/src/mmap/xen.rs`). The logs on the proof page show them failing on main e2a837d without the fix (native and nightly Miri) and passing with it. Commands recorded for the runs: `cargo test -p vm-memory --all-features`, the same with `--no-default-features --features xen,backend-mmap,backend-atomic`, and nightly Miri with Tree Borrows; the exact command lines are in the logs. Do not present any other command as run.

Fix: patch https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/patches/verified/ecosystem-xenstored-20261211/28-rust-vmm-upstream-lazy-grant-safety-v2.diff (keeps lazy accesses behind guards that map the exact byte range first, uses wrapping arithmetic for placeholder offsets, maps array byte lengths, returns `HostAddressNotAvailable`).
Why no PR here (first person): I can't provide the DCO sign-off this project requires, so I've linked the patch here for a maintainer to take over.
Same fixes, tested live: QubesOS/rust-vmm#1 (draft PR on the Qubes fork), https://github.com/QubesOS/rust-vmm/pull/1
Workaround: none.
Affected: vm-memory in rust-vmm main e2a837d (tested) and current e7976dd (xen.rs unchanged).
Proof pages: live: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/QubesOS__rust-vmm__1/README.md ; mocked-test logs: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5eafd3b0422fd595b86fd53547278c7ba931453d/proofs/rust-vmm__rust-vmm__issue-221/README.md

Disclosure facts: AI models found the bugs by code reading, wrote the patch and its tests, ran the mocked and live tests, and wrote this text; nobody re-ran the tests by hand.
