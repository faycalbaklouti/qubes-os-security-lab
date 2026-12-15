1. The smallest fix has three parts. When a VF resets, remove its MAC filters (`igb_vf_reset()` calls the existing clear loop). Check the address only for `E1000_VF_MAC_FILTER_ADD`. And stop `igb_mac_entry_can_be_used()` from handing an in-use entry to another pool unless steering is involved. The series does only that, with one patch per symptom. The 50 changed lines are mostly the loop moved in 0001; the new logic is 1 call, 1 moved check and 1 condition. ctx-results.txt shows each symptom group turning green only with its own patch (p1, p12, p13, p123).

2. The VF filter list (`vf_macs.l`) is owned by `igb_set_vf_mac_filter()`, and after 0001 its clearing lives in `igb_clear_vf_mac_filters()` (ctx-after-series.c 8070-8081). That helper has two callers: `igb_vf_reset()` at 7802 and the CLR case at 8103. No other place in the diff clears the list. The RAR table is owned by `igb_add_mac_filter_flags()` and `igb_del_mac_filter_flags()`. The only place that decides reuse is `igb_mac_entry_can_be_used()` (7906-7925), and the new condition sits there (7920-7922). The delete path already matches on `queue` (base igb_main.c 7857), so add and delete now apply the same rule. `igb_available_rars()` (7724-7746) already treats in-use entries of other queues as unavailable, which agrees with 0003. No duplicate logic.

3. I searched igb_main.c (tree `/var/tmp/exp-u41-02-fable/applychk-torvalds-master`) for `vf_macs.l`, `igb_vf_reset(`, `igb_mac_entry_can_be_used`, `IGB_MAC_STATE_QUEUE_STEERING`, `igb_del_mac_filter_flags(`, `E1000_VF_MAC_FILTER` and `is_valid_ether_addr`. I also checked the ixgbe siblings `ixgbe_vf_reset_event()` and `ixgbe_set_vf_macvlan()`. 0001 reuses the existing CLR loop instead of copying it, as ixgbe does at ixgbe_sriov.c 745. 0003 reuses the existing `IGB_MAC_STATE_QUEUE_STEERING` flag and the `queue` argument that `igb_add_mac_filter_flags()` already receives. No existing helper does any more of this. The diff contains no tests; the test scripts live outside the tree.

4. I would delete nothing.
   - In 0003, the `entry->queue != queue` part is needed. Without it, a same-queue add of an existing address would create a duplicate entry. `igb_uc_sync()` with `vfn` meets the default entry's queue `vfs_allocated_count`.
   - The `entry->state |` part is needed too. Without it, a plain add on top of an i210 steering entry would take a new slot, which changes i210.
   - The forward declaration in 0001 (patch line 158) is needed because the helper is defined after `igb_vf_reset()`.
   - There are no in-tree tests, so no test checks a guard instead of a behaviour.

5. These changes go beyond the reported symptom:
   - 0001: an untrusted VF whose MAC the host has set now loses its filters at reset and can't add them again. The commit message says so.
   - 0003: a VF request for an address that another pool already uses now gets its own entry, or `-ENOSPC` when the table is full, instead of taking the entry over. The PF's entry 0 no longer moves.
   - 0002: the "invalid MAC filter" warning no longer appears on clear requests.
   - No operators, defaults, module parameters or existing tests change.

BLOCKING: none

NON-BLOCKING:
- 0001, forward declaration at igb_main.c line 158 | It goes away if `igb_clear_vf_mac_filters()` is defined just above `igb_vf_reset()`. That only reorders code, so I don't require it.
- 0003, the residual case where a VF asks for an address with no host-set MAC, and the hardware decides delivery (paragraph 3 of the commit message) | This can move below `---`. It describes behaviour the patch doesn't change.
- 0003, the second paragraph of the "Not new and not changed here" note below `---` (i210 unicast over a steering entry) | Keep it to one sentence. It is out of scope, and maintainers only need the pointer.

CHOICE: n/a

VERDICT: ship
