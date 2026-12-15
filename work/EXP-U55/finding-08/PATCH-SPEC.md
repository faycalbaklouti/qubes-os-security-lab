# Internal Patch Specification: EXP-U39-08 (`x86/msi`: RCU lifetime for `struct msi_desc` on `pdev->msi_list`)

**Note for upstream Xen Project:** Per Stefano Stabellini's guidance on `xen-devel` (2026-12-15), we send **bug reports without patches** to Xen Project lists (`xen-devel`, `security@xenproject.org`). This internal specification documents the exact fix requirements for our tracker / any Fable 5.2 writer if a local or downstream patch is later requested.

## Owner & State
- **Owner of `pdev->msi_list` mutations:** `xen/arch/x86/msi.c` (`msi_capability_init()`, `msix_capability_init()`, `msi_free_irq()`), serialized by `pcidevs_lock()` (and `d->event_lock` on `unmap_domain_pirq()`).
- **Lock-free RCU reader:** `xen/arch/x86/hvm/vmsi.c` (`msixtbl_addr_to_desc()`, called under `rcu_read_lock(&msixtbl_rcu_lock)` from `msixtbl_range()`, `msixtbl_read()`, `msixtbl_write()`, and `msix_write_completion()`).
- **Existing Xen helpers to reuse:** `list_add_tail_rcu()`, `list_del_rcu()`, `list_for_each_entry_rcu()`, `INIT_RCU_HEAD()`, `call_rcu()`, `read_atomic()`, `cf_check`.

## Required Changes (3 files, verified on Xen 4.19.6-7; line offsets noted for 4.22.0 and staging `e1b61f9f54f7`)
1. `xen/arch/x86/include/asm/msi.h`:
   - Include `<xen/rcupdate.h>` (note: header context differs slightly between 4.19.6 and 4.22.0/staging).
   - Add `struct rcu_head rcu;` to `struct msi_desc` alongside `struct list_head list;`.
2. `xen/arch/x86/msi.c`:
   - In `alloc_msi_entry()`: call `INIT_RCU_HEAD(&entry->rcu);` right after `INIT_LIST_HEAD(&entry->list);`.
   - Add `static void cf_check free_msi_entry(struct rcu_head *rcu) { xfree(container_of(rcu, struct msi_desc, rcu)); }`.
   - In `msi_free_irq()`: replace `list_del(&entry->list); xfree(entry);` (line 564-565 across 4.19.6-7, 4.22.0, and staging) with `list_del_rcu(&entry->list); call_rcu(&entry->rcu, free_msi_entry);`.
   - In `msi_capability_init()` (4.19/4.22: line 646; staging: line 645) and `msix_capability_init()` (4.19: line 920; 4.22: line 901; staging: line 900): replace `list_add_tail(&entry->list, &dev->msi_list);` with `list_add_tail_rcu(&entry->list, &dev->msi_list);`.
   - Early error-path `xfree(entry)` calls inside `msix_capability_init()` happen before `list_add_tail_rcu()` and remain direct `xfree(entry)`.
3. `xen/arch/x86/hvm/vmsi.c`:
   - In `msixtbl_addr_to_desc()` (line 216 across all three trees): replace `list_for_each_entry( desc, &entry->pdev->msi_list, list )` with `list_for_each_entry_rcu( desc, &entry->pdev->msi_list, list )`.
   - In `msixtbl_write()` (4.19: lines 509-521; 4.22/staging: lines 467-479): read `irq = read_atomic(&msi_desc->irq);` once, check `if ( irq < 0 ) goto out;`, look up `desc = irq_to_desc(irq);`, and under `desc->lock` replace `if ( !desc->msi_desc ) goto unlock; ASSERT(msi_desc == desc->msi_desc);` with `if ( desc->msi_desc != msi_desc ) goto unlock;` (handles concurrent unmap + IRQ reuse cleanly without hitting `ASSERT`).

## Upstream `Fixes:` Commits (verified in `xen.git`)
- `Fixes: a35137373aa9 ("x86: allow guest to set/clear MSI-X mask bit (try 2)")`
- `Fixes: 43147e03e8f4 ("x86/MSI-X: cleanup")`

## Must-Keep-Working List
- Normal Linux HVM `e1000e` passthrough with 3 MSI-X vectors (`eth0-rx-0`, `eth0-tx-0`, `eth0`) and 0% packet loss.
- Repeated HVM create/destroy (`sys-net` restart) and assign/deassign cycles without IRQ or `msi_desc` leaks.
- High-rate guest-driven MSI-X enable/disable toggling concurrent with MMIO table reads and mask/unmask writes on both debug and release builds.
