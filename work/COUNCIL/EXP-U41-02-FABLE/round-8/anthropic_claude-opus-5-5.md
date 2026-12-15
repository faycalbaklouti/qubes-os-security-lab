1. The smallest fix for the reported symptoms has two parts. Patch 1 calls the existing CLR loop from `igb_vf_reset()`. Patch 2 stops `igb_mac_entry_can_be_used()` from reusing a RAR entry that another pool owns, unless a steering filter is involved. The diff does only that. Patch 1 lifts the CLR loop into `igb_clear_vf_mac_filters()` without changing it, so the reset path and the CLR request share one copy instead of two. Patch 2 adds one condition, threads the `queue` argument it needs through the function, and adds one comment sentence explaining why.

2. Two functions own the state.
   - The VF filter list (`adapter->vf_macs`) is owned by `igb_set_vf_mac_filter()`. After the series the only code that walks it to drop a VF's entries is `igb_clear_vf_mac_filters()` (ctx-after-series.c 8070-8081). Its callers are `igb_vf_reset()` (7802) and the CLR case (8109). The ADD case (8113-8118) searches for a free slot, which is a different operation.
   - The RAR table (`mac_table`) is owned by `igb_add_mac_filter_flags()` and `igb_del_mac_filter_flags()`. The reuse decision lives only in `igb_mac_entry_can_be_used()` (7920-7922). `igb_del_mac_filter_flags()` already matches on `queue` (7997). The new check makes add agree with delete, and it is not a second copy of the delete logic.
   - Locking is the same on all paths. Both reset paths and the mailbox path run under `vfs_lock` (real tree `igb_msg_task()`, igb_main.c 8126-8140; the reset message is handled at 8065).

3. Searched in /var/tmp/exp-u41-02-fable/linux at 548a0565220f, using grep for `vf_macs`, `igb_vf_reset*`, `vfs_lock`, `IGB_MAC_STATE_QUEUE_STEERING`, `igb_add_mac_steering_filter`, `igb_mac_entry_can_be_used`, and for `ixgbe_set_vf_macvlan` / `ixgbe_vf_reset_event` in ixgbe_sriov.c.
   - The only helper that already clears a VF's filters is the CLR loop, and patch 1 reuses it.
   - ixgbe does the same thing on reset: `ixgbe_set_vf_macvlan(adapter, vf, 0, NULL)` at ixgbe_sriov.c:745. That matches the claim in patch 1's commit message.
   - Steering filters are created only on i210 (`igb_add_mac_steering_filter()`, igb_main.c:7887, `hw->mac.type != e1000_i210` returns -EOPNOTSUPP). That matches patch 2's claim that i210 behaviour doesn't change.
   - The kernel has no selftest that covers igb SR-IOV, and no in-tree test fixture exists for this.

4. I would delete nothing.
   - The forward declaration (patch 1, igb_main.c hunk at 155-158) is needed because the helper is defined after `igb_vf_reset()`. It matches the sibling declaration of `igb_restore_vf_multicasts`.
   - In patch 2, the `entry->state |` half of the condition (7921) looks removable, but removing it would change i210 behaviour. A non-steering filter would then get a new entry instead of overwriting a steering entry for the same address. That is untested scope, so the half stays.
   - The diff adds no tests, so no test exercises a guard instead of a behaviour. The QEMU checks in ctx-results.txt exercise behaviour: PF frame counts and the RAR owner before and after.

5. Changes beyond the bug:
   - No operators, defaults or existing tests change.
   - Public behaviour changes in two ways, both disclosed in the commit messages:
     - Patch 1: an untrusted VF whose MAC the host has set loses, at its next reset, the filters it added earlier, and it can't add them again.
     - Patch 2: a VF request for an address that another pool holds now takes its own RAR entry, so it can fail with -ENOSPC when the table is full.
   - On i210 and on PFs without VFs nothing changes. All non-steering filters there use the PF queue, and steering keeps its old reuse rule.

BLOCKING: none

NON-BLOCKING:
- Patch 2: how a real 82576 or I350 delivers a frame whose address sits in two RAR entries with different pools is unknown. Only the emulated part was observed. The commit message already says so | none, keep the sentence.
- Patch 1, `static void igb_clear_vf_mac_filters(struct igb_adapter *adapter, int vf)`: it takes `int vf`, while its caller `igb_vf_reset()` passes `u32 vf`. This matches `igb_set_vf_mac_filter(..., const int vf, ...)` and the `int` type of `entry->vf`, and it is harmless | none.
- The style-check shape warnings are not removal candidates. WARN size (37 lines) comes from moving the loop. WARN same-stmt at 7907 is the existing signature pattern that `igb_add_mac_filter_flags()` and `igb_del_mac_filter_flags()` also use | none.

CHOICE: n/a

VERDICT: ship
