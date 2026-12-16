# FACTS: QubesOS/rust-vmm#1 (rework), for the PR body

Title: `vm-memory: fix crashes on lazy Xen grant memory access [bug:mid]`
Target: QubesOS/rust-vmm, base `os-handle` (f811a5d0), branch `fix/vm-memory-lazy-xen-grant-safety`, 7 commits (6 fixes, then 1 tests-only commit). The PR stays a draft.

## Symptom (visible)
A backend that maps guest memory with `MmapXenFlags::GRANT | NO_ADVANCE_MAP` (grant pages mapped only for the duration of each access) crashes with SIGSEGV on several ordinary `vm-memory` operations: copying between a guest slice and another slice, atomic loads and stores (the path virtio queue indexes go through), copying a `u64` array that crosses a page, and an overlapping copy inside the region. An empty slice at a page boundary panics. `get_host_address()` returns null plus the offset, which looks valid and faults when used.

## Who and when (visible)
Any process using vm-memory's lazy Xen grant mapping, which is what a vhost-user device backend on Xen uses for grant-based guest memory. It happens on the first such access, with no special input from the guest.

## Cause (visible, one sentence)
A lazy region has no host mapping, so its slices carry a placeholder address (null plus the offset). `PtrGuard` maps the real pages when an access goes through it, but these paths dereference the placeholder directly or give the guard a wrong length.

## The change (visible, behaviour terms; commits)
1. Placeholder addresses are computed with wrapping pointer arithmetic (`add`/`offset` on null is undefined behaviour).
2. An empty access to a lazy region maps nothing instead of calling `mmap()` with length 0.
3. `VolatileArrayRef` guards are sized in bytes, not in elements.
4. Slice copies map both sides through guards; the array copy reuses the slice copy. When both sides are overlapping parts of the same lazy region, the two guards map the shared pages at different addresses, so the copy goes through a temporary buffer.
5. Atomic `store`/`load` go through a guard. `get_atomic_ref()`, `aligned_as_ref()` and `aligned_as_mut()` return an `Unsupported` I/O error for lazy memory, because a reference would outlive the mapping. No new error variant (the enum is exhaustive).
6. `get_host_address()` returns the existing `HostAddressNotAvailable` for a lazy region.
Ordinary (non-lazy) mappings keep their behaviour: the guards there are no-ops.

## Why this design (only if asked; visible at most one clause)
Every fix routes the access through the existing guard instead of adding a second mapping path. The earlier version of this PR had a separate grant-range computation and chunked copy loops; `git diff --shortstat` against `os-handle` was 4 files, +337 -46 and is now 3 files, +185 -38 (fixes +74 -38, tests +111).

## Verification (Testing and verification fold)
- Live, bare-metal Qubes OS 4.3.2 (Xen 4.19.6, dom0 kernel 6.18.64, KSM off): a Fedora 44 qube exported 16 contiguous grant pages with `/dev/xen/gntalloc`; dom0 mapped them through vm-memory's lazy grant mapping, one probe process per case, built against stock `os-handle`, this branch, and this branch with the six fixes reverted.
- Before (stock) and reverted: SIGSEGV on `copy_to_volatile_slice`, atomic store, `get_atomic_ref`, the page-crossing `u64` array and the 16 KiB overlapping copy; panic (`EINVAL` from mmap) on an empty slice at 0x1000; `get_host_address(0x100)` -> `Ok(0x100)`. Guest memory after the stock array write shows only the first 16 of 32 bytes; the atomic store never reaches the guest.
- After (branch): all cases complete; guest memory shows `efbeedfe` at 0x200 after the store of 0xfeedbeef and all 32 array bytes; overlapping copy `mismatches=0/16384`; `get_host_address` -> `Err(HostAddressNotAvailable)`; `get_atomic_ref` -> `Err(IOError(Kind(Unsupported)))`.
- Normal use: reading the guest's marker and `write_obj`/`read_obj` across pages work the same on all three builds.
- Unit: six new tests in the existing `mmap::xen` test module (mocked gntdev ioctls); each fails on the base, passes on the branch, and fails again with its own fix reverted. Every commit passes `cargo test -p vm-memory --all-features` and `--features xen,backend-bitmap` on its own. The fix for placeholder pointer arithmetic has no observable outside Miri.
- Clippy, rustdoc, the Windows check, Miri and the non-xen feature sets fail on `os-handle` itself (unused imports, missing `RawFd` without the xen feature); the branch adds no new findings.
- Not tested: a real vhost-user device backend, because Qubes OS 4.3.2 ships no vhost-user Xen-grant frontend. That is why the PR stays a draft.
- Proof link: PROOF_URL

## Decisive lines (plain folds)
Before (stock os-handle):
```
[stock    copy_out          ] SIGSEGV
[stock    host_address      ] exit 0  | get_host_address(0x100) -> Ok(0x100)
[stock    atomic            ] SIGSEGV
[stock    array_cross_page  ] SIGSEGV
    guest memory at 0xff0, 32 bytes: 4444333322221111888877776666555500000000000000000000000000000000
[stock    empty_page_aligned] panic   | ... called `Result::unwrap()` on an `Err` value: Mmap(Os { code: 22, kind: InvalidInput, ...
[stock    overlap_copy      ] SIGSEGV
```
After (this branch):
```
[branch   copy_out          ] exit 0  | copy_to_volatile_slice into a local buffer: GUEST_GRANT_MAGIC_FROM_TEST_QUBE
[branch   host_address      ] exit 0  | get_host_address(0x100) -> Err(HostAddressNotAvailable)
[branch   atomic            ] exit 0  | atomic store/load at 0x200 -> 0xfeedbeef
    guest memory at 0x200, 4 bytes: efbeedfe
[branch   array_cross_page  ] exit 0  | u64 array at 0xff0 (crosses a page): [1111222233334444, 5555666677778888, 9999aaaabbbbcccc, ddddeeeeffff0001]
    guest memory at 0xff0, 32 bytes: 44443333222211118888777766665555ccccbbbbaaaa99990100ffffeeeedddd
[branch   empty_page_aligned] exit 0  | empty slice at 0x1000: ptr_guard().len() -> 0
[branch   overlap_copy      ] exit 0  | 16 KiB copy shifted by +16 bytes within the region: mismatches=0/16384
```
Regression (all three builds):
```
[stock    read_magic        ] exit 0  | guest magic: GUEST_GRANT_MAGIC_FROM_TEST_QUBE
[branch   write_obj         ] exit 0  | write_obj/read_obj across pages: [1000000000000000, 1000000000000001, 1000000000000002, 1000000000000003]
```
Unit (cargo test -p vm-memory --features xen,backend-bitmap):
```
base + tests commit: all 6 new tests fail (SIGSEGV, panic or assertion)
branch:              test result: ok. 130 passed; 0 failed
```

## Limits
No vhost-user device backend run end to end (no frontend in 4.3.2). No upstream PR: the same code is in rust-vmm main and reported as rust-vmm/rust-vmm#221; upstream needs a real-name DCO sign-off, which these commits don't carry.

## References
Related to rust-vmm/rust-vmm#221

## Security grounds
None: `bug`. A guest can at most make its own backend crash; no boundary crossing is shown.
