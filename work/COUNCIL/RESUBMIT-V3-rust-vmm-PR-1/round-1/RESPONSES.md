# Round 1 (plan) responses, author Claude Opus 5.5

## BLOCKING

1. Wrong repository. Rejected for this lane, recorded for the judge. The task is to rework the PR that is already open on QubesOS/rust-vmm, not to choose a new target. The fork's `os-handle` branch is the one Qubes builds on: its three commits (Val Packett) add the Xen grant `get_os_handle`/dmabuf path, which uses the same `MmapXenFlags::GRANT` regions, so the crashes reach the code Qubes consumes. Upstream already has the report (rust-vmm/rust-vmm#221, issue-edit queued by another lane); we can't open an upstream PR because rust-vmm requires a real-name DCO sign-off (point 2). DECISION.md and SUMMARY.md tell the judge the guide's routing note, so withdrawing remains the orchestrator's or the maintainer's call.

2. DCO. Rejected, with evidence. QubesOS/rust-vmm runs no commit-format CI: `.github/workflows/` holds only the `release-*.yml` jobs and Buildkite isn't wired to the fork. QubesOS repositories take OpenPGP-signed commits (the judge signs). We never write a pseudonymous `Signed-off-by:` (AGENTS.md section 7), and the PR's existing commit has none. If a maintainer wants the series upstream, they can certify it with their own sign-off. DECISION.md records this.

3. Overlap test. Accepted in part. The invariant: within one `GuestRegionCollection`, regions can't overlap (`region.rs:258`, `MemoryRegionOverlap`), and the grant references come from the guest address, so two regions of one guest memory never alias. Two independently built memories over the same grants would alias just as two `MmapRegion`s over the same file do on the ordinary Unix backend, which vm-memory doesn't handle either. The plan's wording changes to "overlapping views of one region". Both copy directions get a test.

4. PROT widening. Accepted. A combined read-write window can include source pages the guest granted read-only (virtio driver-to-device buffers), and mapping those writable fails. New design: keep one read guard for the source and one write guard for the destination, and leave the PROT values alone. When both are views of the same lazy region and the offsets overlap, copy through a temporary buffer, because the two mappings are separate virtual addresses and `copy` can't see the overlap. That's three lines, at the cost of an allocation only in that case.

5. New public error variant. Accepted. `volatile_memory::Error` is exhaustive. The reference-returning methods return the existing `Error::IOError(io::ErrorKind::Unsupported.into())` for lazy slices. It converts to `GuestMemoryError::IOError` through the existing `From`, and each method's `# Errors` doc says so.

6. Tests. Accepted in part. Added: a multi-byte array crossing a page, both overlap directions, an empty access at a nonzero page-aligned offset, all three rejected reference methods, and a copy with unequal lengths. Dirty tracking, bounds and alignment on ordinary mappings are already covered by `test_volatile_slice_dirty_tracking`, `test_volatile_array_ref_dirty_tracking`, `test_volatile_ref_dirty_tracking` and the bitmap `test_bytes` helper. Those code paths keep the same `mark_dirty` calls, so the existing suite stays the regression control (run on base and branch). New tests only where a lazy-specific behaviour changes (C4.3, test-ratio).

7. Proof. Accepted. Running on base and branch: fmt, `RUSTFLAGS=-D warnings` release build of all targets, all-features tests, clippy with `-D warnings -D clippy::undocumented_unsafe_blocks`, rustdoc with `-D warnings`, the Windows check and Miri for vm-memory as CI runs them. `cargo audit` is skipped because no dependency changes. The commit-format check is recorded as failing on Signed-off-by for the reason in point 2. Live: the bare-metal Qubes OS 4.3.2 hosts are reachable, so the two-domain gntalloc/gntdev run is mandatory (stock, branch, fixes reverted) with the virtio ring round-trip as the normal-use control. The frontend gap stays a separate limitation.

8. Folds. Accepted. Bold Testing and verification fold first, then plain folds for before, after, regression and unit/CI, each with its command and decisive lines only. Full logs stay on the proof page.

## NON-BLOCKING

- Ownership in the guards and `MmapXen::mmap`: accepted, unchanged. Array copy goes through `to_slice()`.
- Guarded atomics: accepted. The guard lives for the whole operation and each `// SAFETY:` comment says so. `HostAddressNotAvailable` is reused.
- Empty range: accepted. `MmapXenSlice::raw` with `NonNull::dangling()`; ordinary (non-lazy) guards keep the original pointer because the match only changes the `Some(_)` lazy case.
- Over-mapping wording: accepted ("No failure from mapping the unused tail has been demonstrated"). After the byte-length fix, `copy_to` with a shorter buffer maps the whole array, as the u8 fast path and `VolatileSlice` already do. Kept out.
- One series, not several PRs: accepted. The shape round compares the real production and test diffs.
- Title: accepted. New title `vm-memory: fix crashes on lazy Xen grant memory access [bug:mid]`. Kind stays `bug`: no cross-domain effect is shown (a guest can make its own backend crash at most).
- Plan wording that opened with code: accepted for the body; FACTS.md opens with the user-visible failure.
- Body plan: accepted, unchanged.
