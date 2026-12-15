BLOCKING: none

NON-BLOCKING:
- Smallest fix | Clear the VF's extra MAC filters on reset and prevent non-steering filters from taking another pool's entry. Both patches do only that.
- Cleanup ownership | `igb_main.c:7802,8109` call `igb_clear_vf_mac_filters()` at `8070–8081`. It owns the single VF cleanup loop. Reset and explicit clear share it without sharing mailbox validation.
- Allocation ownership | `igb_main.c:7906–7924` owns entry eligibility. `7949–7950` passes the queue to that predicate. The existing queue comparison at `7997` identifies an entry for deletion, a different operation.
- Existing helpers | I searched for `E1000_VF_MAC_FILTER_CLR`, `igb_del_mac_filter`, `igb_mac_entry_can_be_used` and `IGB_MAC_STATE_QUEUE_STEERING`. The extracted loop and extended predicate reuse the existing mechanisms. The repeated parameter declaration at `7907` duplicates no logic. ([kernel.googlesource.com](https://kernel.googlesource.com/pub/scm/linux/kernel/git/krzk/linux/%2B/189f164e573e18d9f8876dbd3ad8fcbe11f93037/drivers/net/ethernet/intel/igb/igb_main.c))
- Deletions and tests | Delete no hunk or branch. Neither patch changes tests. The supplied checks measure register ownership, packet delivery and reset behavior. The five explicit-clear failures occur on both the base and final tree.
- Public behavior | A conflicting pool now consumes a separate entry or gets `-ENOSPC`. Reset removes previously accepted filters even after trust changes. Steering behavior, administrative checks and defaults remain unchanged. The emulated guest still receives matching frames alongside the PF. Real hardware and i210 remain untested.

CHOICE: n/a

VERDICT: ship
