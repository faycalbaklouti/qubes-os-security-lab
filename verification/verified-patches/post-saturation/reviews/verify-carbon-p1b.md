# Independent Technical QA Review (`gemini-4-carbon`) — Lane P1B Xen 4.19.6 Patches (`0012..0017`)

- **Reviewed workspace (read-only):** `/srv/qubes-lab/runs/post-sat-20261204/p1b-xen-rest/`
- **QA output workspace:** `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p1b/`
- **Refined unified series (`0001..0017`):** `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p1b/patches-fixed/`
- **Base commit:** `6e3e1610fe51f6b4db54f6b6cd1254b349483891` (`Xen 4.19.6` + Qubes OS R4.3 patches)
- **Date:** 2026-12-05

---

## 1. Executive Summary

| Patch | Candidate | Component | Patch QA Verdict | Qubes Repo Placement (`01` QSB vs `02` Non-QSB) | Key QA Findings & Refinements |
|---|---|---|---|---|---|
| `0012` | **C6** | `xen/arch/x86/hvm/intercept.c`, `vioapic.c` | **PASS with minor debug-build refinement** (`patches-fixed/0012-...patch`) | **`02-outside-threat-model-worth-fixing`** *(reclassified from P1B's QSB label; valid upstream Xen XSA candidate, but pure host DoS is non-QSB per Qubes XSA policy)* | Core fix (`return false` after `domain_crash()` + runtime `!vioapic` checks) and nested-Xen logs verified authentic. Removed `ASSERT_UNREACHABLE()` inside `if ( !vioapic )` because a multi-IOAPIC PVH `hardware_domain` with two IO-APICs on the same 4 KiB page (`0xfec00000` & `0xfec00400`) can legitimately reach the inter-IOAPIC gap and hit `BUG()` on `CONFIG_DEBUG=y` builds (`t12-c6-qa`). |
| `0013` | **C4** | `xen/arch/x86/hvm/vmsi.c`, `msi.c`, `msi.h` | **PASS (unchanged)** (`patches-fixed/0013-...patch`) | **`02-outside-threat-model-worth-fixing`** *(reclassified from P1B's IN-THREAT-MODEL label; synthetic race test only, no live cross-domain impact demonstrated)* | Verified multi-MSI `alloc_msi_entry(nr)` vs `msi_free_irq()` (`&entry[0]` invariant), `rcu_barrier()` unneeded (and unsafe under `pcidevs_lock`), and zero unlocked `msi_desc->dev` dereferences in RCU readers. Pre-existing `msixtbl_entry->pdev` hot-remove race (`vmsi.c:156` `TODO`) is dom0-only and not introduced by `0013`. |
| `0014` | **C3** | `xen/arch/x86/hvm/mtrr.c` | **PASS with commit-trailer fix** (`patches-fixed/0014-...patch`) | **`02-outside-threat-model-worth-fixing`** *(reclassified from P1B's IN-THREAT-MODEL label; stubdom WBINVD DoS hardening, non-XSA upstream `d63b2c60f7e8`)* | Verified line-for-line against upstream `d63b2c60f7e8`; `if ( rc ) return rc;` addition is sound and leak-free (`xfree(newr)` precedes it). Restored Jan Beulich's `Signed-off-by:` and bracketed the 4.19 backport note. |
| `0015` | **C1** | `xen/common/hypfs.c` | **PASS (unchanged)** (`patches-fixed/0015-...patch`) | **`02-outside-threat-model-worth-fixing`** *(agrees with P1B; dom0-only `XSM_PRIV`)* | Verified `XEN_HYPFS_OP_get_version` ordering before `!arg2`, `ulen == 0` pointer-underflow UB guard, bounded `xmalloc_array` (`<= 1024` B), and leak-free `xfree(path)` on all paths. |
| `0016` | **C2** | `xen/arch/x86/hvm/mtrr.c` | **PASS (unchanged)** (`patches-fixed/0016-...patch`) | **`02-outside-threat-model-worth-fixing`** *(agrees with P1B; functional HVM save bug)* | Verified `m->var_ranges[i]` is strictly in bounds (`MTRR_VCNT == 8` allocated in `hvm_vcpu_cacheattr_init()`, capped at `<= 8` in save/load). |
| `0017` | **C5** | `tools/xenstored/core.c`, `domain.c` | **NEEDS FIX -> FIXED** (`patches-fixed/0017-...patch`) | **`02-outside-threat-model-worth-fixing`** *(agrees with P1B; recovery & live-update hardening)* | Found **3 bugs** masked by P1B's stubbed `db_delete()` in `t16-c5`: (1) wrong-domain `ACC_MEM` subtraction on orphaned transaction nodes (`perms[0].id` vs transaction owner), (2) re-entrant `corrupt()` -> `check_store()` mid-`hashtable_iterate` causing **ASan heap-UAF** when cleaning orphans owned by destroyed domains, and (3) `ignore_connection()` freeing `lu_status->in` via `conn->delayed` while leaving `lu_status` active (**ASan heap-UAF** + permanently stuck `lu_is_pending()`). Fixed and verified in `t17-c5-qa`. |

---

## 2. Detailed Technical QA of Patches `0012`–`0017`

### 2.1 Patch `0012` (`C6`: `hvm_mmio_accept()` + `vioapic_read`/`write`)

1. **Control-Flow Audit After `domain_crash(current->domain)` + `return false`:**
   - In `hvm_mmio_accept()` (`xen/arch/x86/hvm/intercept.c:24-44`), when `ops->check(current, first)` succeeds and `last != first && !ops->check(current, last)`, calling `domain_crash(current->domain)` marks an unprivileged domain (`!is_hardware_domain(d)`) with `d->is_shutting_down = 1` (`SHUTDOWN_crash`), puts its vCPUs to sleep (`vcpu_sleep_nosync`), and returns.
   - Returning `false` causes `hvm_find_io_handler()` to finish scanning remaining internal handlers (none match `0xfec000f0..0xfec00103` in standard HVM layouts; even if guest `vlapic` were relocated via `MSR_IA32_APICBASE` to `0xfec00000`, `vlapic_mmio_write`/`read` is fully bounds-checked on the already-crashed domain) and return `NULL`.
   - `hvm_io_intercept()` returns `X86EMUL_UNHANDLEABLE` to `hvmemul_do_io()` (`xen/arch/x86/hvm/emulate.c:284-424`).
   - In `hvmemul_do_io()`:
     - If no `ioreq_server` claims `0xfec000f0..0xfec00103` (`s == NULL`, standard for internal `vioapic` GPA `0xfec00000`), Xen runs `hvm_process_io_intercept(&null_handler, &p)` (discarding writes / reading all-ones), resets `vio->req.state = STATE_IOREQ_NONE`, returns `X86EMUL_OKAY`, and permanently deschedules the crashed `d1v0` on the VM-entry check path.
     - Even if an `ioreq_server` had registered an overlapping range (`s != NULL`), `ioreq_send()` (`xen/common/ioreq.c:1277`) calls `vcpu_start_shutdown_deferral(curr)` (`xen/common/domain.c:1154`), which checks `v->domain->is_shutting_down`, clears `v->defer_shutdown = 0`, and returns `0`, causing `ioreq_send()` to set `vio->suspended = true` and return `IOREQ_STATUS_RETRY` without forwarding the straddling request to the device model.
   - Verified `ioreq_mmio_first_byte()` / `ioreq_mmio_last_byte()` (`xen/include/xen/ioreq.h:61-75`) alongside `hvmemul_do_io()`'s 4 KiB page clipping (`emulate.c:268-278`): both `DF = 0` and `DF = 1` clip `p.count` within a single 4 KiB GFN (and set `p.count = 1` when `tail < p.size`), preventing unsigned wraparound.

2. **Provenance Verification of `logs/nested-c6-{pre,post}.log`:**
   - Checked ELF `.note.gnu.build-id` of Lane P1B's compiled hypervisor binaries via `readelf -n`:
     - `p1b-xen-rest/build/baseline-p11/xen`: `99c7f07f12bd9ef9673572cfb98ccada2f5e980b` — matches `logs/nested-c6-pre.log` (`git:173c453d`, `debug=n`) byte-for-byte.
     - `p1b-xen-rest/build/patched/xen`: `29428abec9f45f84d0bdc27f98a780631dc833a8` — matches `logs/nested-c6-post.log` (`git:0592b22e`, `debug=n`) byte-for-byte.
   - Note on SMP serial interleaving in `logs/nested-c6-pre.log`: because QEMU runs with `-smp 2`, `dom0` on CPU 0 observed `XEN_DOMINF_shutdown` set on `dom1` by `domain_crash()` (`intercept.c:38`) and began printing `[dom0-c6] PASS...` on `com1` simultaneously while CPU 1 continued past `return 1` into `vioapic_write+0x90/0x2f0` and panicked the hypervisor with `FATAL PAGE FAULT` at `cr2 = 0000000000000018`. In `logs/nested-c6-post.log` (and our independent QA rebuild `verify-carbon-p1b/logs/nested-c6-qa-post.log`, `build-id: 4cdb4cd208687c519542fc8fed693359e789150a`, `git:3375f000`), only `dom1` crashes (`SHUTDOWN_crash`) and Xen + `dom0` remain completely healthy.

3. **Audit of All Other `hvm_mmio_ops` and `hvm_io_ops` Handlers:**
   - **`vlapic_mmio_ops` (`xen/arch/x86/hvm/vlapic.c:1079-1093`):** Covers a full 4 KiB page (`offset < PAGE_SIZE`), `hvmemul_do_io()` clips `rep` at 4 KiB boundaries, and `vlapic_mmio_read`/`write` bounds-check `(alignment + len) <= 4 && offset <= APIC_TDCR`. Safe.
   - **`hpet_mmio_ops` (`xen/arch/x86/hvm/hpet.c:572-582`):** Covers `0xfed00000..0xfed003ff` (`0x400` bytes < 4 KiB, so pre-fix straddling `rep` *could* reach `hpet_read`/`write` with `addr >= 0xfed00400`), **but** both `hpet_read()` and `hpet_write()` immediately mask `addr &= HPET_MMAP_SIZE - 1` (`0x3ff`) and validate `hpet_check_access_length(addr, length)`. No OOB or NULL dereference pre-fix, and `0012` now stops straddling `hpet` accesses at `hvm_mmio_accept()`.
   - **`msixtbl_mmio_ops` (`xen/arch/x86/hvm/vmsi.c:556-630`):** Uses `struct hvm_io_ops` directly (`.accept = msixtbl_range`). `msixtbl_range()` checks `r->addr` on the 4 KiB page; `msixtbl_read()` and `msixtbl_write()` reject unaligned accesses (`!IS_ALIGNED(address, len)`), `_msixtbl_write()` always returns `X86EMUL_UNHANDLEABLE` (stopping `hvm_process_io_intercept()` after 1 iteration with `p->count = 1`), and `msixtbl_read()` routes any same-page out-of-table iteration (`address < gtable || address >= gtable + table_len`) into `adjacent_read()`, which safely checks `get_adjacent_idx()`. Safe.
   - **`stdvga_mem_ops` (`xen/arch/x86/hvm/stdvga.c:69-88`):** `stdvga_mem_accept()` explicitly requires `p->dir == IOREQ_WRITE && !p->data_is_ptr && p->count == 1` and checks both `ioreq_mmio_first_byte(p) >= VGA_MEM_BASE` and `ioreq_mmio_last_byte(p) < VGA_MEM_BASE + VGA_MEM_SIZE`. Safe.
   - **`vpci_msix_table_ops` (`xen/drivers/vpci/msix.c:632`, PVH hwdom) & `vpci_mmcfg_ops` (`xen/arch/x86/hvm/io.c:487`, PVH hwdom):** Both look up the target region on every iteration (`msix_find` / `vpci_mmcfg_find`) and return `X86EMUL_RETRY` (without `ASSERT_UNREACHABLE()`) when an address falls in an unmapped gap.

4. **Refinement in `patches-fixed/0012-...patch` (`CONFIG_DEBUG=y` Multi-IOAPIC PVH Dom0 Gap):**
   - For unprivileged HVM domUs, `vioapic_init()` hardcodes `nr_vioapics = 1`, so `first` and `last` both matching `vioapic_range()` guarantees every intermediate address matches.
   - However, for a PVH `hardware_domain` (`vioapic.c:707`: `nr_vioapics = is_hardware_domain(d) ? nr_ioapics : 1;`, `vioapic_reset()` line 674: `vioapic->base_address = mp_ioapics[i].mpc_apicaddr`), x86 chipsets place multiple IO-APICs on 1 KiB boundaries (`0xfec00000`, `0xfec00400`, `0xfec00800`) within the **same 4 KiB page**. A `rep` spanning `0xfec000f8..0xfec00403` satisfies `vioapic_range(first) == 1` (IO-APIC 0) and `vioapic_range(last) == 1` (IO-APIC 1), passes `hvm_mmio_accept()`, and calls `vioapic_read`/`write` at `0xfec00100` where `addr_vioapic()` returns `NULL`.
   - Lane P1B's `0012` placed `ASSERT_UNREACHABLE()` inside `if ( !vioapic )`, which aborts on `CONFIG_DEBUG=y` builds (`logs/t12-c6-qa-p1b.log`: `FAIL sig=6`). Removing `ASSERT_UNREACHABLE()` (matching `vpci_mmcfg` and `vpci_msix`) cleanly returns `X86EMUL_UNHANDLEABLE` on both release and debug builds (`logs/t12-c6-qa-post.log`: `PASS`).

---

### 2.2 Patch `0013` (`C4`: `msi.c` / `msi.h` / `vmsi.c` RCU `msi_list`)

1. **Multi-MSI (`nr > 1`) vs MSI-X (`nr == 1`) Allocation & Free Audit:**
   - `alloc_msi_entry(unsigned int nr)` (`xen/arch/x86/msi.c:479-499`) allocates a single contiguous array via `xmalloc_array(struct msi_desc, nr)` and initializes `entry->list` and `entry->rcu` on `&entry[0]`.
   - In `msi_capability_init()` (`msi.c:622-652`), only `&entry->list` (`&entry[0].list`) is linked onto `&dev->msi_list`; elements `entry[1..nvec-1]` have `entry_nr = i > 0` and are never linked onto `dev->msi_list`.
   - Checked all 4 callers of `msi_free_irq()` across the Xen tree (`msi.c:1242` `msi_free_irqs`, `irq.c:2264` & `2352` `map_domain_pirq` error cleanup, `irq.c:2490` `unmap_domain_pirq`, and `ns16550.c:482`): every caller passes `&entry[0]` (`unmap_domain_pirq()` at `irq.c:2410` explicitly rejects `msi_desc->msi_attrib.entry_nr != 0` with `-EBUSY`).
   - Therefore `call_rcu(&entry->rcu, free_msi_entry)` -> `xfree(container_of(rcu, struct msi_desc, rcu))` always receives and frees the base pointer `&entry[0]` of the contiguous `xmalloc_array` allocation. Pre-publication error paths in `msix_capability_init()` (`msi.c:882, 907`) occur before `list_add_tail_rcu()`, so direct `xfree(entry)` there remains safe.

2. **`rcu_barrier()` on Domain / PCI / CPU Teardown:**
   - `free_msi_entry()` only calls `xfree()` back to `xenheap`; it never dereferences `entry->dev`, `entry->mask_base`, or `struct domain`.
   - In `msi_free_irq()` (`msi.c:551-573`), `destroy_irq()`, `iommu_update_ire_from_msi()`, `msix_put_fixmap(entry->dev->msix, ...)`, and `list_del_rcu(&entry->list)` all execute **synchronously before** `call_rcu(&entry->rcu, free_msi_entry)` (matching `del_msixtbl_entry()` in `vmsi.c:657` and `hvm_set_mem_pinned_cacheattr()` in `mtrr.c:604`).
   - CPU hotplug teardown already invokes `rcu_barrier()` (`xen/common/cpu.c:62`). Conversely, adding `rcu_barrier()` inside `pci_remove_device()` (`drivers/passthrough/pci.c:892`) would be **unsafe** because `pci_remove_device()` holds `pcidevs_lock()` and `rcu_barrier()` spins on `process_pending_softirqs()`.

3. **RCU Reader Dereferences of `msi_desc->dev` vs `msixtbl_entry->pdev`:**
   - Audited all RCU readers under `msixtbl_rcu_lock` (`msixtbl_find_entry`, `msixtbl_addr_to_desc`, `msixtbl_range`, `msixtbl_read`, `msixtbl_write`, `msix_write_completion`):
     - **None** dereference `msi_desc->dev` or `msi_desc->mask_base` outside `desc->lock`.
     - In `msixtbl_write()`, `msi_desc` is held inside `rcu_read_lock(&msixtbl_rcu_lock)` across `spin_lock_irqsave(&desc->lock, flags)` and verified via `if ( desc->msi_desc != msi_desc ) goto unlock;`. Because `msi_desc` cannot be freed until the RCU grace period ends, `desc->msi_desc == msi_desc` is immune to heap-pointer ABA reuse; and because both `unmap_domain_pirq()` (`irq.c:2471`) and `destroy_irq()` (`irq.c:346`) clear `desc->msi_desc = NULL` under `desc->lock` *before* `msix_put_fixmap()` or `free_pdev()`, `guest_mask_msi_irq()` -> `msi_set_mask_bit()` is fully serialized against device/fixmap teardown.
   - Note: `msixtbl_entry->pdev` (dereferenced in `msixtbl_addr_to_desc` for `&entry->pdev->msi_list` and in `get_adjacent_idx` for `entry->pdev->msix`) has a pre-existing upstream `/* TODO: resolve the potential race by destruction of pdev */` (`vmsi.c:156`) if privileged dom0 calls `PHYSDEVOP_pci_device_remove` while an HVM guest is actively accessing the BAR. That is dom0-only, pre-existing, and not a regression in `0013`.
   - **Verdict:** **PASS (unchanged).**

---

### 2.3 Patches `0014` (`C3`), `0015` (`C1`), and `0016` (`C2`)

- **`0014` (`C3`, `xen/arch/x86/hvm/mtrr.c`):**
  - Compared line-for-line against upstream Xen commit `d63b2c60f7e8` (`"x86/HVM: restrict use of pinned cache attributes as well as associated flushing"`, Jan Beulich, 2025-06-18).
  - Adaptation to Xen 4.19's `memory_type_changed(d)` (`p2m_memory_type_changed(d)` + `flush_all(FLUSH_CACHE)` gated on `(is_iommu_enabled(d) || cache_flush_permitted(d)) && d->vcpu && d->vcpu[0]`) is exact.
  - Lane P1B's addition of `if ( rc ) return rc;` after `xfree(newr);` and before `finish:` is leak-free and closes a real gap in upstream `d63b2c60f7e8` where failed `-EBUSY`/`-ENOSPC`/`-ENOMEM` registrations on passthrough domains still executed `memory_type_changed(d)` (`WBINVD` across all pCPUs).
  - Minor metadata fix in `patches-fixed/0014-...patch`: restored `Signed-off-by: Jan Beulich <jbeulich@suse.com>` from `d63b2c60f7e8` alongside an explicit `[backported from upstream commit d63b2c60f7e8 to Xen 4.19; ...]` note.
- **`0015` (`C1`, `xen/common/hypfs.c`):**
  - `cmd == XEN_HYPFS_OP_get_version` (which requires `arg2 == 0`) is handled prior to `if ( !arg2 || arg2 > XEN_HYPFS_MAX_PATHLEN ) return -EINVAL;`.
  - Rejecting `!ulen` in `hypfs_get_path_user()` eliminates pointer-underflow UB in `buf + ulen - 1`.
  - `xmalloc_array(char, arg2)` is capped at `XEN_HYPFS_MAX_PATHLEN` (`1024` bytes), gated behind `xsm_hypfs_op(XSM_PRIV)`, and freed unconditionally via `xfree(path)` at `out:`.
  - **Verdict:** **PASS (unchanged).**
- **`0016` (`C2`, `xen/arch/x86/hvm/mtrr.c`):**
  - `hvm_vcpu_cacheattr_init()` allocates `num_var_ranges = MTRR_VCNT` (`8`) elements in `m->var_ranges` for all domUs and sets `m->mtrr_cap` VCNT to `num_var_ranges`; `hvm_load_mtrr_msr()` and `hvm_save_mtrr_msr()` both reject `VCNT > 8` with `-EINVAL` before indexing `m->var_ranges[i]`. Zero OOB, zero leaks.
  - **Verdict:** **PASS (unchanged).**

---

### 2.4 Patch `0017` (`C5`: `tools/xenstored`) — 3 Defects Found & Fixed

Lane P1B's unit test (`tests/t16-c5-xenstored/test_c5.c`) replaced `db_delete()` with a 1-line `hashtable_remove(nodes, name)` stub and omitted `lu.c`. Testing Lane P1B's `0017` against the real `tools/xenstored/{core.c, domain.c, lu.c, talloc.c, hashtable.c}` (`verify-carbon-p1b/tests/t17-c5-qa/`, log: `logs/t17-c5-qa-pre.log`) exposed three bugs:

1. **Defect 17-A — Wrong-Domain `ACC_MEM` Quota Corruption in `clean_store_()`:**
   - Per `core.c:598-606` (`get_acc_domid`), transaction nodes (`"<gen>/<path>"`) are charged at `db_write(conn, ...)` time to **`conn->id` (the transaction owner)**, *not* `perms_from_node_hdr(hdr)->id` (the node permission owner, often `domid 0`).
   - When `clean_store_()` calls `db_delete(NULL, "99/local/domain/0/backend", NULL)` with `conn == NULL` and `acc == NULL`, `get_acc_domid(NULL, name, acc->domid)` returns **`acc->domid` (`perms[0].id`)** and subtracts `acc->memory + strlen(name)` from the wrong domain's `ACC_MEM` (`[17a-orphan-tx-wrong-dom-mem] FAIL: Dom0 ACC_MEM corrupted (4969 != expected 5029)!`). Unlike `ACC_NODES`, `domain_check_acc()` does not recompute `ACC_MEM`.
2. **Defect 17-B — Re-entrant `corrupt()` -> `check_store()` Heap-UAF in `hashtable_iterate()`:**
   - When `clean_store_()` calls `db_delete(NULL, name, ...)` on orphaned nodes whose `perms[0].id` belongs to an already-destroyed domain (`find_domain_struct(domid) == NULL`), `domain_memory_add_nochk()` -> `domain_acc_add()` calls `corrupt(NULL, "Missing domain %u", domid)`, which **re-enters `check_store()` while the outer `hashtable_iterate(nodes, clean_store_, ...)` is mid-walk**.
   - In `hashtable.c:269-271`, the outer `hashtable_iterate()` has already cached `e = f->next`. When a second orphan `e` shares the same hash bucket, the inner `check_store()` deletes and `talloc_free()`s `e`; upon unwinding, the outer `hashtable_iterate()` reads `e->next` -> **deterministic `AddressSanitizer: heap-use-after-free` at `hashtable.c:270`** (`logs/t17-c5-qa-pre.log`).
3. **Defect 17-C — Dangling `lu_status->in` Heap-UAF & Permanently Stuck `lu_is_pending()` in `ignore_connection()`:**
   - When a privileged connection starts a live-update (`lu_begin(conn)` -> `lu_start(conn)`), `lu_status` is talloc-parented on `conn`, `lu_status->in = conn->in`, and `do_lu_start` is queued on `conn->delayed` with `dreq->in = lu_status->in`.
   - In P1B's `0017`, `ignore_connection(conn, err)` frees `dreq->in` on `conn->delayed`, but for a privileged domain ring connection (`conn->fd == -1`) or a `target`-referenced connection, `conn` is not freed. Consequently `lu_status` survives with **`lu_is_pending() == true` forever** (stalling/delaying `XS_TRANSACTION_START` host-wide with `do_lu_start` removed) and **`lu_status->in` dangling** -> **`AddressSanitizer: heap-use-after-free` in `lu_write_response()`** (`logs/t17-c5-qa-pre.log`).

- **Fixes Applied in `patches-fixed/0017-...patch`:**
  1. In `clean_store_()` (`core.c`): pass a zeroed `struct node_account_data acc = {};` (`slash ? &acc : NULL`) to `db_delete()` so orphaned transaction nodes are removed from `nodes` without mis-attributing `ACC_MEM` subtraction to `perms[0].id`.
  2. In `check_store()` (`core.c`): add a `static bool checking;` re-entrancy guard so `corrupt()` called during `check_store()` logs the error and returns without re-entering `check_store()` mid-iteration.
  3. In `ignore_connection()` (`domain.c`): include `"lu.h"` and abort `lu_status` (`if (conn == lu_get_connection()) talloc_free(lu_status);` under `#ifndef NO_LIVE_UPDATE`) before draining `conn->delayed`.
- **Verification:**
  - `tests/t17-c5-qa/run.sh` (`ASan+UBSan`): Pre-fix `FAIL (fails=3)` (`logs/t17-c5-qa-pre.log`) -> Post-fix `PASS (fails=0)` (`logs/t17-c5-qa-post.log`).
  - Full `-Werror` build of `tools/xenstored/xenstored` (`logs/build-xenstored-qa.log`: `XENSTORED_MAKE_RC=0`).

---

## 3. Strict Qubes OS Threat-Model & QSB vs Non-QSB Placement (`C1`–`C6`)

Under Qubes OS's official security policy and XSA tracker rules (`https://www.qubes-os.org/security/xsa/`):

> *"For the purpose of this tracker, we do **not** classify mere denial-of-service (DoS) attacks as affecting the **security** of Qubes OS. Therefore, if an XSA pertains **only** to DoS attacks against Qubes, the value in the 'Is Qubes Affected?' column will be **No**."*

Furthermore, under the standing workspace QSB & Claim Bar (`advisories/01-in-qubes-threat-model-qsb/` vs `advisories/02-outside-threat-model-worth-fixing/`), **`01-in-qubes-threat-model-qsb/`** is reserved strictly for vulnerabilities with **demonstrated real-world security impact (privilege escalation, cross-domain memory corruption, or information disclosure) in common Qubes OS installations**.

Applying both rules strictly to `C1`–`C6`:

1. **`C6` (`0012`, `hvm_mmio_accept` + `vioapic` NULL dereference) -> `02-outside-threat-model-worth-fixing` (NOT QSB):**
   - **Reachability:** Genuinely reachable from any unprivileged x86 HVM qube in default Qubes OS R4.3 (`sys-net`, `sys-usb`, PCI-passthrough qubes, standalone/Windows HVMs), though *not* PVH AppVMs (`XEN_X86_EMU_LAPIC` only).
   - **Impact ceiling:** In 64-bit x86 Xen, HVM VM-exits execute on Xen's own hypervisor page tables (`L4[0x000] = 0`, entire lower canonical address space unmapped, plus SMEP/SMAP). Every out-of-range vIO-APIC register switch arm (`VIOAPIC_REG_SELECT` write/read at `NULL+0x18`, `VIOAPIC_REG_WINDOW` indirect read/write reading `vioapic->ioregsel` at `NULL+0x18`, `VIOAPIC_REG_EOI` taking `v->domain` without dereferencing `vioapic`) deterministically faults on unmapped `0x0000000000000018` and panics Xen. There is **zero** privilege-escalation, controlled write, or information-leak primitive.
   - **Classification:** Valid **upstream Xen XSA candidate** (guest-triggered host crash on `CONFIG_DEBUG=n` release builds), **but non-QSB (`Is Qubes Affected? No`) under Qubes OS's DoS policy**. Must be placed in `advisories/02-outside-threat-model-worth-fixing/` (clearly labeled as an upstream Xen XSA candidate / pure host DoS, non-QSB).

2. **`C4` (`0013`, `msi.c` / `vmsi.c` non-RCU `pdev->msi_list` walk & stale IRQ check) -> `02-outside-threat-model-worth-fixing` (NOT QSB):**
   - **Impact & Evidence Bar:** Reachable in principle on HVM PCI-passthrough qubes (`sys-net`, `sys-usb`) across a few-instruction race window between guest MSI-X table MMIO (`msixtbl_addr_to_desc`) and MSI-X teardown (`PHYSDEVOP_unmap_pirq` -> `msi_free_irq()`). However, (a) `list_del()` immediately poisons `next = LIST_POISON1` (`0x00100100`), making a host crash (DoS) or transient wrong-IRQ mask the realistic outcome, and (b) `C4` was **only reproduced in a synthetic source-bound race harness (`t12-c4-vmsi-rcu`), not live in Xen**, with **no cross-domain compromise or leak demonstrated**.
   - **Classification:** Worth reporting upstream to Xen, but must be placed in `advisories/02-outside-threat-model-worth-fixing/` (non-QSB).

3. **`C3` (`0014`, `mtrr.c` `hvm_set_mem_pinned_cacheattr`, upstream `d63b2c60f7e8`) -> `02-outside-threat-model-worth-fixing` (NOT QSB):**
   - **Impact:** Stubdom-reachable (`XSM_DM_PRIV`) `WBINVD` cache-flush pCPU stall (DoS) and uncachable-attribute restriction. Upstream Xen merged `d63b2c60f7e8` without issuing an XSA, and host CPU stall DoS is outside Qubes OS's QSB scope.
   - **Classification:** Place in `advisories/02-outside-threat-model-worth-fixing/` (non-QSB).

4. **`C1` (`0015`, `hypfs.c`), `C2` (`0016`, `mtrr.c` save), `C5` (`0017`, `xenstored` recovery/LU) -> `02-outside-threat-model-worth-fixing` (NOT QSB):**
   - `C1` is dom0-only (`XSM_PRIV`); `C2` is a non-security HVM save/migration functional bug; `C5` is `check_store()` recovery and `xenstored` live-update hardening (neither reachable as a cross-domain security boundary violation in Qubes OS). All three belong in `advisories/02-outside-threat-model-worth-fixing/`.

---

## 4. Build, `git am`, and Artifact Summary (`verify-carbon-p1b/`)

- **Refined unified patch series (`17/17` patches onto `6e3e1610fe51f6b4db54f6b6cd1254b349483891`):**
  - Directory: `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p1b/patches-fixed/` (`0001..0017*.patch` + `SHA256SUMS.txt`)
  - `0001`–`0011`: unchanged from `p1b-xen-rest/patches/` (identical SHA256s)
  - `0013`, `0015`, `0016`: code unchanged from `p1b-xen-rest/patches/`
  - `0012`: refined `vioapic.c` (`ASSERT_UNREACHABLE()` removed for multi-IOAPIC PVH hwdom debug-build safety)
  - `0014`: restored upstream `Signed-off-by: Jan Beulich <jbeulich@suse.com>` and backport bracket note
  - `0017`: fixed `clean_store_()` transaction-node `ACC_MEM` accounting, `check_store()` re-entrancy UAF guard, and `ignore_connection()` `lu_status` abort
- **Verification logs (`/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p1b/logs/`):**
  - `git-am-17.log`: `git am --whitespace=error` cleanly applied all `17/17` patches onto detached `6e3e1610` with zero diff
  - `t17-c5-qa-pre.log` -> `t17-c5-qa-post.log`: deterministic `ASan+UBSan` pre-fix FAIL (`fails=3`, 2 heap-UAFs + `ACC_MEM` corruption) -> post-fix PASS (`fails=0`)
  - `t12-c6-qa-p1b.log` -> `t12-c6-qa-post.log`: deterministic `ASan+UBSan` `CONFIG_DEBUG=y` dual-IOAPIC gap FAIL (`sig=6`) -> post-fix PASS (`fails=0`)
  - `build-xen-qa.log`: full `-j2` `-Werror` Xen 4.19.6 hypervisor build (`XEN_MAKE_RC=0`, `check-endbr.sh` passed)
  - `nested-c6-qa-post.log`: live nested Xen 4.19.6 (`CONFIG_DEBUG=n`, `-m 512M -smp 2`) unprivileged HVM `dom1` straddling `rep stosl` test (`[dom0-c6] PASS ... Xen hypervisor ALIVE!`)
  - `build-xenstored-qa.log`: full `-j2` `-Werror` `tools/xenstored/xenstored` build (`XENSTORED_MAKE_RC=0`)
