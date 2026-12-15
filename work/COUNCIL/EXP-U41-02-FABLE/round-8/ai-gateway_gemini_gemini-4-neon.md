1. Patch 1 extracts the existing VF unicast MAC filter clearing loop into a shared helper and calls it from `igb_vf_reset()`, and Patch 2 adds a pool-ownership check (preserving queue-steering overrides) to `igb_mac_entry_can_be_used()`; yes, the diff does only that (27 insertions, 10 deletions in `drivers/net/ethernet/intel/igb/igb_main.c` on tree `b4085f3dfdf89999fdbc2fb1269a233d0e1f235a`, 14 of those lines being a verbatim move of the existing 7-line loop).

2. Two functions own the two pieces of state:
- `igb_clear_vf_mac_filters()` (`drivers/net/ethernet/intel/igb/igb_main.c:8070-8081`) owns clearing a VF's entries in `adapter->vf_macs.l` and deleting their RAR entries. It is called from `igb_vf_reset()` (`drivers/net/ethernet/intel/igb/igb_main.c:7802`, which owns per-VF reset cleanup for both `igb_vf_reset_event()` and `igb_vf_reset_msg()` under `adapter->vfs_lock`) and from `igb_set_vf_mac_filter()` under `E1000_VF_MAC_FILTER_CLR` (`drivers/net/ethernet/intel/igb/igb_main.c:8109`). No other place in the diff clears `adapter->vf_macs.l`.
- `igb_mac_entry_can_be_used()` (`drivers/net/ethernet/intel/igb/igb_main.c:7906-7925`) owns deciding whether an `adapter->mac_table` slot can be used for a new filter, and has one caller, `igb_add_mac_filter_flags()` (`drivers/net/ethernet/intel/igb/igb_main.c:7949-7950`). No other place in the diff checks `entry->queue` or `IGB_MAC_STATE_QUEUE_STEERING`; the check aligns `igb_add_mac_filter_flags()` with the existing queue checks in `igb_del_mac_filter_flags()` (`drivers/net/ethernet/intel/igb/igb_main.c:7997`) and `igb_available_rars()` (`drivers/net/ethernet/intel/igb/igb_main.c:7878` post-series).

3. Searched `drivers/net/ethernet/intel/igb/igb_main.c` (`vf_macs`, `vf_mac_filter`, `igb_vf_reset`, `igb_clear_vf`, `igb_set_vf_mac`, `igb_add_mac_filter`, `igb_del_mac_filter`, `igb_mac_entry_can_be_used`, `IGB_MAC_STATE_`, `mac_table`, `igb_available_rars`, `igb_rar_set_index`, `igb_set_rx_mode`, `igb_enable_sriov`, `igb_disable_sriov`, `vfs_lock`), `drivers/net/ethernet/intel/igb/igb.h`, `drivers/net/ethernet/intel/igbvf/netdev.c` and `vf.c`, and `drivers/net/ethernet/intel/ixgbe/ixgbe_sriov.c` and `ixgbe_main.c`.
- Reused as-is: `igb_del_mac_filter()`, `igb_mac_entry_can_be_used()`, `ether_addr_equal()`, and `IGB_MAC_STATE_QUEUE_STEERING` (`drivers/net/ethernet/intel/igb/igb.h:541`).
- `igb_set_vf_mac_filter()` already had the clear loop, but cannot be called from `igb_vf_reset()`: since commit "igb: Fix removal of unicast MAC filters of VFs" (Message-Id `<20211215193434.3253664-2-anthony.l.nguyen@intel.com>`), `igb_set_vf_mac_filter()` rejects untrusted VFs with `IGB_VF_FLAG_PF_SET_MAC` (`igb_main.c:8092-8098`) and checks `is_valid_ether_addr(addr)` (`igb_main.c:8099-8104`) before `switch (info)`. Extracting the loop avoids both those mailbox-request checks and duplicating the loop.
- No in-tree kernel selftest fixture covers `igb` SR-IOV.

4. None. Every hunk in Patch 1 (forward declaration at `igb_main.c:158`, call in `igb_vf_reset()` at `igb_main.c:7802`, helper definition at `igb_main.c:8070-8081`, and replacement call at `igb_main.c:8109`) and Patch 2 (updated comment and `queue` parameter at `igb_main.c:7903-7908`, queue/steering guard at `igb_main.c:7920-7922`, and call-site argument at `igb_main.c:7950`) is needed. Moving `igb_clear_vf_mac_filters()` above `igb_vf_reset()` would still need a forward declaration for `igb_del_mac_filter()`, and removing `entry->state |` from `igb_main.c:7921` would change untested `i210` behavior when a unicast address collides with an existing steering entry. No tests are added or changed in the diff.

5. Beyond the reported symptoms:
- Patch 1: an untrusted VF whose MAC the PF has set (`IGB_VF_FLAG_PF_SET_MAC`) and that still holds filters added earlier (while trusted or before the PF set its MAC) now loses them on reset and cannot add them back; clearing the VF's filters before `igb_set_rx_mode()` in `igb_vf_reset()` also lets `__dev_uc_sync()` use freed RAR slots during that reset.
- Patch 2: when another pool requests a MAC address already held by a different pool, it now allocates a separate RAR entry (or returns `-ENOSPC` if no RAR slot is free), restoring pre-`872f923c5b38` allocation behavior. Non-SR-IOV adapters (where all non-steering entries use queue 0) and `i210` (which has no VFs, `igb_main.c:4083`, and where steering entries are kept reusable via `(entry->state | flags) & IGB_MAC_STATE_QUEUE_STEERING`) see no behavior change. No operators, defaults, or existing tests change.

BLOCKING: none

NON-BLOCKING:
- `drivers/net/ethernet/intel/igb/igb_main.c:8108` keeps the pre-existing comment above `igb_clear_vf_mac_filters(adapter, vf)` that now restates the helper name | Optional 1-line deletion if Patch 1 is ever respun; not worth a respin on its own.

CHOICE: n/a

VERDICT: ship
