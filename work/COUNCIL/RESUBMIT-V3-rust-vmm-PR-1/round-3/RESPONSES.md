# Round 3 (shape) responses, author Claude Opus 5.5

Tree reviewed and shipped: `39d6c238565bd47029e57145c600ebc5c8ff3639` (TREE_HASH in this folder), head `f013c2af82887de06a3db98d05fc6e1396cf3165`. Verdict: ship, 0 blocking. `git diff --shortstat origin/os-handle`: 3 files, +185 -38. No edits after this round.

## NON-BLOCKING

- Scope matches the smallest fix: agreed, no change.
- Keep the four wrapping operations: agreed. They stay, and the proof says they have no observable outside Miri.
- Keep the direct byte calculation in the array guards instead of going through `to_slice()`: agreed, unchanged.
- Keep the overlap branch and both bounded subslices: agreed, unchanged.
- Shared permanent-mapping check, atomic guards, host-address order: agreed, unchanged.
- Existing fixtures reused (`MmapRange::initialized`, `page_size()`, mock ioctl): agreed. The relaxed-ordering atomic test in `bytes.rs` doesn't cover lazy memory, so it isn't a substitute.
- `xen.rs:1368`, `lazy.copy_from(&[0u8; 0x100])` looks redundant: rejected, kept. It is a guarded write into a lazy slice, the `copy_from` path, which no other test exercises on lazy memory. It also makes the zero suffix that the next assertion checks come from the test itself rather than from a fresh file's contents. Removing it would also change the tree after the shape review.
- Public behaviour beyond the crashes (array guard lengths in bytes on every backend, `Unsupported` before the alignment check for lazy references, `HostAddressNotAvailable` after the bounds check): agreed. These are the corrected contracts. FACTS.md says ordinary mappings keep their behaviour, and the array guard length is a fix on every backend, not only Xen.
