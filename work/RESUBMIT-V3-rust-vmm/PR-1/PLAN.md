# PLAN: QubesOS/rust-vmm#1 rework (lazy Xen grant mappings)

Author: Claude Opus 5.5 (Fable 5.2 access constrained). Base `os-handle` f811a5d (unchanged since the PR), PR head 14af345.

## Problem

With `MmapXenFlags::GRANT | NO_ADVANCE_MAP`, a `MmapRegion` has no mapping of its own (`as_ptr()` is null) and each access maps the grant pages for its duration through `PtrGuard`. Several `vm-memory` paths skip the guard and dereference the slice's placeholder address (null + offset), so a backend that copies between slices, uses atomic `load`/`store` (virtio-queue does), or copies a `VolatileArrayRef` across a page faults with SIGSEGV; `get_host_address` hands out that placeholder.

The open PR fixes this in one Gemini-written commit (+337/-46) that mixes six fixes with 180 test lines. Rules: the code is rewritten in this lane, tests go in their own commit, and the diff must not grow.

## Owner of the state

`PtrGuard`/`PtrGuardMut` (volatile_memory.rs) own "map this range for this access"; `MmapXen::mmap` owns how a lazy range is mapped. Every fix routes an access through those two instead of adding a second mapping path. Places to change: `VolatileSlice::copy_to_volatile_slice`, `VolatileArrayRef::{ptr_guard, ptr_guard_mut, copy_to_volatile_slice}`, `Bytes::{store, load}` for `VolatileSlice`, `VolatileMemory::{get_atomic_ref, aligned_as_ref, aligned_as_mut}`, `MmapXen::mmap`, `GuestRegionMmap::get_host_address`, four `add`/`offset` calls on placeholder addresses.

## Options

A. Keep the PR code, split commits. Not allowed: the patch was written by Gemini 4 Carbon (attribution.json, DEEP-ATTRIB), so every line is rewritten here.

B. Rewrite with the PR's design: compute physical grant ranges (`lazy_grant_range` trait method plus two cfg'd wrappers) and copy overlapping ranges in chunks with `copy_nonoverlapping`; limit `VolatileArrayRef::copy_to/copy_from` and `copy_slice_impl` to the copied count to avoid over-mapping. About 150 non-test lines.

C. Rewrite smaller at the owners (chosen):
 - Overlapping copy: when both slices are lazy views of the same region and the ranges overlap, map one guard covering both and `copy` (memmove) inside it; otherwise one read guard and one write guard. Same result as B with no new trait method or chunk loops. Write guards map `PROT_READ | PROT_WRITE` because this window is read too.
 - `VolatileArrayRef::copy_to_volatile_slice` calls `self.to_slice().copy_to_volatile_slice(slice)` (reuse, no second copy routine).
 - Atomic `store`/`load` go through `ptr_guard`/`ptr_guard_mut`; the APIs that return a plain reference (`get_atomic_ref`, `aligned_as_ref`, `aligned_as_mut`) return a new `volatile_memory::Error` variant for lazy slices, since the reference would outlive the mapping.
 - Zero-length lazy guard: `MmapXen::mmap` returns a dangling pointer instead of `mmap(0)` failing and `unwrap()` panicking.
 - `get_host_address` returns the existing `HostAddressNotAvailable` when the region has no mapping.
 - `wrapping_add` where a placeholder address is offset.
 - Dropped from the PR: the over-mapping limits (resource use, no failure shown) and the chunked copy.
 Estimate: 60-70 non-test lines, 80-100 test lines.

D. Split into several PRs. Rejected: one PR exists, the upstream issue rust-vmm/rust-vmm#221 frames one problem (lazy mappings accessed without a guard), and each fix is a few lines.

## Commits (C), each building and passing on its own

1. `vm-memory: don't offset null lazy Xen mapping pointers` (4x `wrapping_add`)
2. `vm-memory: don't mmap empty lazy Xen grant ranges`
3. `vm-memory: size VolatileArrayRef guards in bytes`
4. `vm-memory: copy lazy Xen memory through mapping guards`
5. `vm-memory: map lazy Xen memory for atomic accesses`
6. `vm-memory: report no host address for lazy Xen regions`
7. `vm-memory: test lazy Xen grant memory accesses` (tests only; they fail on the base, so they come after the fixes)
Commit 2 precedes 4 because guarded copies of empty slices would otherwise hit the `mmap(0)` panic. Prefix and body style follow the guide (`vm-memory:` prefix, lowercase, body). No Signed-off-by: we have no real-name DCO identity; the existing PR commit has none either.

Tests: one tests commit in `mmap/xen.rs` `mod tests` (existing mocked gntdev ioctls and `TempFile` fixture), one helper building a lazy grant region, one test per behaviour: guarded slice copy, overlapping copy, array guard length, atomics plus reference rejection, empty slices, host address.

Maintainers' preference, evidence: the guide (references/repos/rust-vmm.md) records median 1 file per commit, `vm-memory:` prefixes, every `unsafe` block with `// SAFETY:`, clippy `-D clippy::undocumented_unsafe_blocks`, and upstream bug routing. No QubesOS/rust-vmm maintainer has reviewed this PR (0 reviews, 0 comments), so the guide and upstream history are the only evidence.

## Proof

Unit: three arms per test (base red, branch green, fix reverted red), the crate's fmt/clippy/doc commands, and the full vm-memory suite. Live: re-run the PR's two-domain gntalloc/gntdev harness on bare-metal Qubes OS 4.3.2 against stock, this branch and the branch with the fixes reverted, if a bare-metal host is reachable; otherwise state the live gap.

## Text

The body is written by prose_writer.py from FACTS.md. Visible: what breaks for a backend using lazy grant mappings, the cause in one sentence, what changed in behaviour terms. Bold Testing and verification fold: where it ran, before and after, regression, untested scope (no vhost-user Xen-grant frontend in 4.3.2), proof link. One plain fold with the decisive before/after lines. Then `Related to rust-vmm/rust-vmm#221` and the disclosure sentence. Title kept: `vm-memory: fix lazy Xen grant pointer, slice, and array UB [bug:mid]`, unless the plan round prefers a symptom title.

## Decision after round 1 (RESPONSES.md in council round-1)

Option C, modified:
- No PROT change. The overlap case keeps a read guard and a write guard and copies through a temporary buffer when two views of the same lazy region overlap.
- No new error variant. The reference-returning methods return the existing `IOError(ErrorKind::Unsupported)` for lazy slices.
- Tests add both overlap directions, a multi-byte array crossing a page, an empty access at a nonzero page-aligned offset, all three rejected reference methods, and unequal copy lengths.
- The full CI command set runs on base and branch. The live two-domain run is mandatory (bare metal is reachable).
- Folds per run. Title: `vm-memory: fix crashes on lazy Xen grant memory access [bug:mid]`.
- Target: stays QubesOS/rust-vmm `os-handle` as tasked. The routing note and the DCO limit go to the judge in DECISION.md.
