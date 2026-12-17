BLOCKING: none

NON-BLOCKING:
- Smallest fix | Clear the VF's extra MAC filters on reset and prevent reuse of another pool's entry unless either filter uses queue steering. The two commits do only that.
- State ownership | `igb_main.c:8070-8081` owns the cleanup loop. Reset at `7802` and explicit clear at `8109` call it. `igb_mac_entry_can_be_used()` at `7906-7925` owns the reuse decision; the allocator at `7949-7950` supplies the queue. No duplicated decision or scheduling.
- Existing helpers | I searched the supplied driver source for `vf_macs.l`, `E1000_VF_MAC_FILTER_CLR`, `igb_del_mac_filter`, `igb_mac_entry_can_be_used` and `IGB_MAC_STATE_QUEUE_STEERING`. The extracted loop reuses the existing deletion path. The other list walk at `8113` finds a free slot for allocation.
- Removals | Keep both hunks and the steering exception. The 37 changed lines include moving the existing cleanup loop. The repeated parameter declaration at `7907` duplicates no logic. Neither patch adds or changes tests; the supplied reset and ownership checks measure register state and frame delivery.
- Behaviour | Different pools now need separate entries for matching addresses and can receive `-ENOSPC` when the table is full. Trust defaults, address validation, same-pool reuse and steering remain unchanged. The five explicit-clear checks fail on the base, both patches and the reverted tree. Neither commit claims to fix them.
- Rebase | No listed commit changes either affected path relative to the old base. The only difference under `igb` and `igbvf` is the AF_XDP copy length in `igb_xsk.c:303`. Both commit messages, diffs and the final `igb_main.c` blob match. The earlier runtime results still support these changes, but they were not rerun on tree `0a534dfe095d909bf8a0df2c1a1262d1a93bdb39`. Both recorded `W=1` driver builds passed on that tree. Real hardware and i210 remain untested.

CHOICE: n/a
VERDICT: ship
