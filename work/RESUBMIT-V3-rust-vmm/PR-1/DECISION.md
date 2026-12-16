# DECISION: QubesOS/rust-vmm#1 - rewrite

PR: https://github.com/QubesOS/rust-vmm/pull/1 (draft, open, 0 reviews, 0 comments; head seen `14af3454e61b36c5cc2005a609ba8d685ebde7d6`, branch `fix/vm-memory-lazy-xen-grant-safety`, base `os-handle` at `f811a5d0`, unchanged since the PR).

## Why rewrite, not keep

- The patch was written by Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json, DEEP-ATTRIB: session "Carbon adversarial verify a1 rust-vmm patch" wrote 173 of 192 added lines of commit 14af3454). Gemini code isn't submitted, so every line was written again in this lane by Claude Opus 5.5 (Fable 5.2 access constrained; PI_MODEL=claude-opus-5-5).
- The PR was one commit that mixed six fixes with 180 test lines. The 15 Dec rules need tests in their own commit and one logical change per commit.
- Several parts went beyond what the bug needs (C3): a `lazy_grant_range` trait method plus two cfg'd wrappers and two chunked copy loops for overlap, over-mapping limits in `VolatileArrayRef::copy_to/copy_from` and `copy_slice_impl` (no failure shown), a new public error variant on an exhaustive enum, and `PROT_READ|PROT_WRITE` on every write guard.

## Owner of the state

`PtrGuard`/`PtrGuardMut` own "map this range for this access"; `MmapXen::mmap` owns how a lazy range is mapped. Every fix routes an access through them. Places changed: `VolatileSlice::copy_to_volatile_slice` (the array variant now calls it through `to_slice()`), `VolatileArrayRef::ptr_guard{,_mut}`, `Bytes::{store,load}` for `VolatileSlice`, `VolatileMemory::{get_atomic_ref, aligned_as_ref, aligned_as_mut}` (one shared check, `VolatileSlice::check_permanently_mapped`), `MmapXen::mmap`, `GuestRegionMmap::get_host_address`, and four `add`/`offset` calls on placeholder addresses.

Duplication counts (C3.7):
- "is the slice lazily mapped" check: 0 places on base, 1 helper on head (called from 3 methods).
- get_slice + check_alignment pairs: 3 on base (aligned_as_ref, aligned_as_mut, get_atomic_ref), 5 on head (store and load now do their own, because they must hold a guard instead of a reference). Reason: the guard has to live for the access, which the reference-returning method can't provide.
- copy routines: 2 raw `copy` calls on base (slice and array); 1 on head (the array delegates).

## Commits (base..head)

| commit | change | shortstat |
|---|---|---|
| c53b69c8 | vm-memory: don't offset null lazy Xen mapping pointers | +4 -4 |
| ba1b57f2 | vm-memory: don't mmap empty lazy Xen grant ranges | +3 -1 |
| 5b2591b9 | vm-memory: size VolatileArrayRef guards in bytes | +2 -2 |
| 3d02d75b | vm-memory: copy lazy Xen memory through mapping guards | +19 -12 |
| c94a8297 | vm-memory: map lazy Xen memory for atomic accesses | +35 -12 |
| e831649b | vm-memory: report no host address for lazy Xen regions | +11 -7 |
| 074c68ac | vm-memory: test lazy Xen grant memory accesses (tests only) | +107 |

Fixes first, then tests: every new test fails on the base (crash or assertion), so the tests commit comes last (C4.7). The empty-range fix precedes the guarded copy because guarded copies of empty slices would otherwise hit the mmap(0) panic.

`git diff --shortstat` against `os-handle`: before 4 files, +337 -46; after 3 files, +181 -38 (non-test +74 -38, test +107). Changed non-test lines are above 30 because the bug sits in six separate access paths. Each commit is the smallest change for its path, and none of the six can cover another.

## Things a judge must know

- Routing: the repository guide (rust-vmm.md sections 1, 6 and 8) says general vm-memory bugs belong upstream. The same bugs are in upstream rust-vmm main (`volatile_memory.rs` is identical, `git diff os-handle up/main -- vm-memory/src/volatile_memory.rs` is empty). They are reported there as rust-vmm/rust-vmm#221 (issue-edit queued by RESUBMIT-V3-ISSUES-other-3). We can't open the upstream PR because rust-vmm requires a real-name DCO `Signed-off-by:`. This lane reworks the open fork PR as tasked; withdrawing it is a call for the orchestrator or a maintainer.
- No `Signed-off-by:`: we have no real-name identity and never write a pseudonymous one. The fork runs no commit-format CI (only `release-*.yml` workflows). Val Packett's `os-handle` commits do carry a DCO sign-off, so a maintainer who takes this series upstream would add their own.
- Title changes to `vm-memory: fix crashes on lazy Xen grant memory access [bug:mid]` (title file). Kind `bug`: no boundary crossing is shown; a guest can at most crash its own backend. Priority `mid`, as the issue and the orchestrator have it.
- The PR stays a draft, because Qubes OS 4.3.2 ships no vhost-user Xen-grant frontend to run a real device backend end to end (unchanged from the PR).
