# Xen 4.19.6 `guest_physmap_add_page()` missing page-reference race can corrupt global M2P entries

> **Relabelled (12 December 2026): robustness issue, no security impact demonstrated.** The interleaving is possible by source reading, but no path from the stale M2P value to harm to Xen or another domain was found, and the `pthreads` program below is a model, not a test of Xen. It needs a PV guest with two or more vCPUs, which Qubes OS does not run by default. The filename keeps its old MEDIUM label so links do not break. Re-check: [note](../../verification/xen-recheck-2026-12-12/h10-02-physmap-m2p-race.md).

| | |
|---|---|
| **Finding ID** | `H10-02` |
| **Severity** | **No security impact demonstrated** (robustness issue in upstream Xen; relabelled 12 December 2026, was MEDIUM) |
| **Why this is outside the QSB folder** | Verified line-by-line against Xen 4.19.6 (`xen-hypervisor-4.19.6-6.fc41.x86_64`) and modeled deterministically under `pthreads` + ASan/UBSan ([Trace 17](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt)), but downgraded to non-QSB by opposite-family verifier `v10-xen-kernel-tcb` (`CONFIRMED_NON_QSB`) for four concrete reasons: **1)** default Qubes user qubes (`personal`, `untrusted`, `vault`, `sys-firewall`, `sys-whonix`) run as `PVH`, and `hvm_grant_table_op()` rejects `GNTTABOP_transfer` (`-ENOSYS`), so triggering this in default Qubes requires **two cooperating compromised 1-vCPU PV stubdomains** (`sys-net-dm` + `sys-usb-dm`) or a non-default multi-vCPU `virt_mode=pv` qube; **2)** lasting PV `dom0` corruption requires winning a **nested second-order race** (the freed page must be reallocated by `dom0` and have its M2P set *before* the stale `set_gpfn_from_mfn()` executes); **3)** Qubes Patch 1015 caps grant tables to v1 (`virt_caps: gnttab-v1`), capping `gnttab_transfer`'s attacker value to 32-bit GFNs (not the 64-bit `SHARED_M2P_ENTRY`/`INVALID_M2P_ENTRY` values of the blind `memory_exchange` path); and **4)** it was **not demonstrated live** in nested KVM on AWS (model + source verification only). |
| **How it was proven** | Line-by-line Xen 4.19.6 & Linux 6.18.63 source audit + live `dom0` hypervisor/stubdom configuration check (`xen-hypervisor-4.19.6-6.fc41`, `CONFIG_XEN_PV_DOM0=y`, `CONFIG_XSM` unset, `gnttab-v1`, active 1-vCPU PV stubdomains `sys-usb-dm` and `sys-net-dm`) + deterministic `pthreads` + ASan/UBSan state-machine harness (`reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_02_xen_physmap_m2p_race.c`, [Trace 17](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt)). |
| **Affected packages** | Xen hypervisor `4.19.6` (`xen-hypervisor-4.19.6-6.fc41.x86_64`, `qubes-vmm-xen-r4.3`; confirmed unpatched by XSA-535; also not covered by XSA-543 / QSB-126 — `h10-02` still applies on `4.19.6-7`) |
| **Adversarial review** | Hunter [`h10-xen-kernel-tcb`](../../verification/adversarial-review/third-pass/h10-xen-kernel-tcb-result.json) -> Opposite-family verifier [`v10-xen-kernel-tcb`](../../verification/adversarial-review/third-pass/v10-xen-kernel-tcb-verdict.json) (`CONFIRMED_NON_QSB`, `MEDIUM`) |
| **Reproducer & trace** | [`reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_02_xen_physmap_m2p_race.c`](../../reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_02_xen_physmap_m2p_race.c), [Trace 17](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt) |
| **Built & sanitizer-verified Xen 4.19.6-6 fix** | [`h10-02-xen-419-physmap-m2p-race.patch`](../../patches/verified/xen-qemu/h10-02-xen-419-physmap-m2p-race.patch) (compiled into Qubes R4.3 `xen.gz` with `-Werror` + real-source ASan `exit=1 -> 0` + multi-page ref balance verified: [build](../../verification/verified-patches/xen-qemu/build-xen-hypervisor.log), [ASan](../../verification/verified-patches/xen-qemu/asan-h10-02-physmap-m2p-race.log); original [`09-xen-4.19`](../../patches/third-pass/09-xen-4.19-physmap-add-page-m2p-race.patch)) |

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-d-xen).

## Plain-English summary

In Xen 4.19.6, when a PV domain receives a page through `gnttab_transfer()` (or `memory_exchange()` / `populate_physmap()`), Xen assigns ownership of the page to the target domain without holding a caller page reference across the subsequent `guest_physmap_add_page()` call. For PV domains without IOMMU page-table sync (such as Qubes's PV QEMU stubdomains `sys-net-dm` and `sys-usb-dm`), `guest_physmap_add_page()` skips `get_page()` and unconditionally writes the global machine-to-physical (`M2P`) table. If a second vCPU frees that page with `XENMEM_decrease_reservation` during the narrow window between assignment and `guest_physmap_add_page()`, and PV `dom0` reallocates that exact machine frame in time, the stale hypercall overwrites `dom0`'s M2P entry.

## Technical details

### Root cause

1. **No caller reference held across `assign_pages()` -> `guest_physmap_add_page()`:**
   - `xen/common/grant_table.c:2458-2516` (`gnttab_transfer`), `xen/common/memory.c:263-278` (`populate_physmap`), and `xen/common/memory.c:739-786` (`memory_exchange`) assign the page via `assign_pages(..., MEMF_no_refcount)` (`xen/common/page_alloc.c:2362-2440`), which sets `page->count_info = PGC_allocated | 1` and `page->owner = e` without taking an extra caller reference.
   - For PV domains (`!paging_mode_translate(e)`), `_get_gfn_type_access` returns `_mfn(gfn)` with no `get_page()` and no `p2m` lock, and `put_gfn()` is a no-op. `grant_read_lock(e->grant_table)` serializes only the grant table, not page allocation/freeing.
2. **Concurrent ABI-legal free via `XENMEM_decrease_reservation`:**
   - Between `assign_pages()` and `guest_physmap_add_page()`, a concurrent vCPU executing `guest_remove_page()` (`xen/common/memory.c:294-435`) on PV transferee `e` looks up `mfn = _mfn(gmfn)`, acquires `get_page(owner == e)` (`1 -> 2`), runs `put_page_alloc_ref()` (clears `PGC_allocated`, `2 -> 1`, passing `BUG_ON` cleanly), and drops the final reference (`1 -> 0`), returning `mfn` to Xen domheap so PV `dom0` (`CONFIG_XEN_PV_DOM0=y`) or another domain can reallocate it.
   - In `gnttab_transfer`, cooperating PV sender `d` already knows the real MFN before issuing the transfer and can share it with cooperating PV transferee `e`. *(By contrast, `memory_exchange` allocates a fresh unknown MFN from domheap, making a blind self-race impractical.)*
3. **Unchecked M2P write in `guest_physmap_add_page()` (`xen/arch/x86/mm/physmap.c:18-54`):**
   - For `!paging_mode_translate(d)` with `!need_iommu_pt_sync(d)` (true for PV stubdomains `sys-net-dm` / `sys-usb-dm`, which hold no PCI devices directly), lines `40-41` execute `/* nothing */` — performing **no** `get_page()` or ownership check — and line `47` unconditionally writes `set_gpfn_from_mfn(mfn, gfn)`. *(Even when `need_iommu_pt_sync(d)` is true, `put_page_and_type(page)` at line `43` releases the reference before line `47` writes M2P.)*
4. **Effect on PV `dom0` (`linux-6.18.63/arch/x86/xen/mmu_pv.c:376-390`):**
   - When PV `dom0` maps a reallocated MFN whose M2P entry has been overwritten, `mfn_to_pfn(mfn)` reads the corrupted entry. In default Qubes (v1 grant tables), 32-bit GFN values corrupt `dom0`'s PFN bookkeeping (instability/crash); with 64-bit `SHARED_M2P_ENTRY` (`0xfffffffffffffffe`) in the `memory_exchange` path, `pte_mfn_to_pfn()` clears `_PAGE_PRESENT` while keeping non-zero flag bits (turning a live present PTE into a bogus swap-like PTE).

### Harness verification ([Trace 17](../../traces/17-live-and-asan-xen-blkback-dom0-uaf-and-xen-physmap.txt))

Compiled with `clang -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -pthread`:

```text
=== 3. H10-02: Xen 4.19.6 guest_physmap_add_page M2P race (PRE-FIX, ASan/UBSan) ===
UNPATCHED: guest_physmap_add_page rc=0, dom0 page owner=0, corrupted M2P[17]=0xfffffffffffffffe (expected 5), dom0 linux_pte=0x62 (PRESENT=0, non-zero swap-like flags=0x62)

=== 4. H10-02: POST-FIX (-DFIX_APPLIED, ASan/UBSan) ===
PASS: FIX_APPLIED rejected freed/reallocated page (rc=-22), preserved dom0 M2P=5 and PTE=0x5063.
```

## Am I affected? (Safe `dom0` self-check)

```bash
# Check Xen version, grant-table capabilities, and active PV domains/stubdomains:
xl info | grep -E 'xen_version|virt_caps'
xl list -l | grep -E '"name"|"type":'
```

Default Qubes OS 4.3.2 runs `xen-hypervisor-4.19.6` with PV `dom0` and 1-vCPU PV stubdomains (`sys-net-dm`, `sys-usb-dm`); standard user AppVMs run as `PVH` and cannot issue `GNTTABOP_transfer`.

## Workaround, fix, and verification

- **Mitigation guidance:** Avoid creating untrusted multi-vCPU `virt_mode=pv` qubes (use default `PVH` or `HVM`). Full remediation requires patching Xen.
- **Permanent fix:** [`h10-02-xen-419-physmap-m2p-race.patch`](../../patches/verified/xen-qemu/h10-02-xen-419-physmap-m2p-race.patch) (compiled into Qubes `xen.gz` with `-Werror` and booted in [Trace 32](../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt); supersedes [`09-xen-4.19`](../../patches/third-pass/09-xen-4.19-physmap-add-page-m2p-race.patch)) acquires `get_page(page, d)` (or `get_page_and_type()` when `need_iommu_pt_sync(d)`) before `set_gpfn_from_mfn()` inside `guest_physmap_add_page()` and releases it only afterward, and holds an explicit `get_page()` reference across `assign_pages()` -> `guest_physmap_add_page()` in `gnttab_transfer()`, `memory_exchange()`, and `populate_physmap()`.
- **Verify:** Build and run `reproducers/H10-01-H10-02-xen-blkback-uaf-and-physmap/test_h10_02_xen_physmap_m2p_race.c` with and without `-DFIX_APPLIED` under `-Wall -Wextra -Werror -fsanitize=address,undefined -pthread`.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class C for Ring -1 Xen (`0` indirect calls across 18 functions, `PC_CONTROLLED = 0` pre & post); Class B on Qubes R4.3 for C `xenstored` (soft-reset blocked across guest→`dom0` by `XS_FLAG_PRIV` + `libxl` `0612`/`1003`/`0618`, `0` post-fix even standalone)
- **What the proof shows:** In plain English: none of these Xen 4.19.6 hypervisor bugs lets a guest control Xen's Ring -1 instruction pointer, and Qubes OS 4.3.2 blocks guests from reaching the C `xenstored` soft-reset bug. `elf_cfg_check.py` on `xen-syms` (`18` core functions / `22` symbols) and `pahole -E` ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md), [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md)) confirm **`0` dynamic indirect calls/jumps** (`11327-06/07/08` are deterministic `#NM`, `NULL+0x1e` data-read, and `ud2` `BUG_ON` traps; `11327-02` `vcpu_time_info` is a 32-byte numeric timestamp struct with `0` function pointers; `11327-05` updates shadow guest `regs->rip` only). In standalone *upstream* C `xenstored`, `talloc_chunk::destructor` at `-0x20` can be reached via soft-reset UAF (`canary_hits = 1`), **but on Qubes OS 4.3.2** `XS_INTRODUCE` requires `XS_FLAG_PRIV` (`EACCES`) and Qubes `libxl` patches `0612`/`1003`/`0618` abort `domain_soft_reset_cb()` before `xs_introduce_domain()` (`qubes_r43_cross_boundary_PC_CONTROLLED = 0`). Post-fix (`11327-01..09`, `h10-02`, `11327-xenstored` + `p1/0010,0017,0018`), all `11/11` subtests pass with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-04-11327-xen-ring-minus1.md`](../../verification/pc-control-proofs/proofs/lane-04-11327-xen-ring-minus1.md) (JSON verdict: [`lane-04-11327-xen-ring-minus1.json`](../../verification/pc-control-proofs/verdicts/lane-04-11327-xen-ring-minus1.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
  ```

