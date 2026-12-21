# Findings — Chunk X44-0117 (Fresh Review R2)

## LEAD X44-0117R2-01 | xen/arch/x86/mm/hap/hap.c:783 | hap_update_paging_modes() pre-populates 64-bit guest_cr[3] while vmx_load_pdptrs() truncates to 32-bit under paging_lock(), triggering PoD lock-order BUG() host panic

### Path from attacker to the line
1. Untrusted HVM or PVH guest modifies `CR0.PG` (`MOV CR0` VM-exit -> `vmx_cr_access` -> `hvm_set_cr0` at `xen/arch/x86/hvm/hvm.c:2400`) or `CR4.{PSE,PGE,PAE,SMEP}` (`MOV CR4` VM-exit -> `hvm_set_cr4` at `xen/arch/x86/hvm/hvm.c:2532`).
2. `paging_update_paging_modes(v)` (`xen/arch/x86/include/asm/paging.h:289`) dispatches to `hap_update_paging_modes(v)` (`xen/arch/x86/mm/hap/hap.c:780-812`).
3. `hap_update_paging_modes(v)` computes 64-bit `cr3_gfn` (`hap.c:783`), calls `(void)get_gfn(d, cr3_gfn, &t)` (`hap.c:790`, acquiring `p2m_lock(hostp2m)`, `MM_LOCK_ORDER_p2m = 16`), then acquires `paging_lock(d)` (`hap.c:791`, setting `this_cpu(mm_lock_level) = MM_LOCK_ORDER_paging = 64`).
4. Still holding `paging_lock(d)`, `hap_update_paging_modes(v)` calls `hap_update_cr3(v, false)` (`hap.c:807`) -> `hvm_update_guest_cr3(v, false)` (`hap.c:724`) -> `vmx_update_guest_cr(v, 3, 0)` (`xen/arch/x86/hvm/vmx/vmx.c:1868`) -> `vmx_load_pdptrs(v)` (`xen/arch/x86/hvm/vmx/vmx.c:1639-1650`).
5. `vmx_load_pdptrs(v)` truncates `v->arch.hvm.guest_cr[3]` to `uint32_t cr3` (`vmx.c:1641`) and calls `get_page_from_gfn(v->domain, cr3 >> PAGE_SHIFT, &p2mt, P2M_ALLOC)` (`vmx.c:1650`) -> `p2m_get_page_from_gfn()` slow path (`xen/arch/x86/mm/p2m.c:394,414`) -> `ept_get_entry()` (`xen/arch/x86/mm/p2m-ept.c:1064,1085`) -> `p2m_pod_demand_populate()` (`xen/arch/x86/mm/p2m-pod.c:1174`) -> `pod_lock(p2m)` (`MM_LOCK_ORDER_pod = 48`) -> `_check_lock_level()` (`xen/arch/x86/mm/mm-locks.h:61-69`).

### Attacker-controlled values, defect, and consequences
- Attacker controls 64-bit `v->arch.hvm.guest_cr[3]` (via `MOV CR3` in 64-bit long mode, synced into `v->arch.hvm.guest_cr[3]` on VM-exit at `vmx.c:4204-4206`, valid for any value below `maxphysaddr`) and `CR0`/`CR4`/`EFER` mode transitions.
- Quoted code (`xen/arch/x86/mm/hap/hap.c:780-812`):
```c
static void cf_check hap_update_paging_modes(struct vcpu *v)
{
    struct domain *d = v->domain;
    unsigned long cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT;
    p2m_type_t t;

    (void)get_gfn(d, cr3_gfn, &t);
    paging_lock(d);
    ...
    hap_update_cr3(v, false);

 unlock:
    paging_unlock(d);
    put_gfn(d, cr3_gfn);
}
```
- Quoted callee (`xen/arch/x86/hvm/vmx/vmx.c:1639-1651` and `xen/arch/x86/mm/mm-locks.h:61-70`):
```c
static void vmx_load_pdptrs(struct vcpu *v)
{
    uint32_t cr3 = v->arch.hvm.guest_cr[3];
    ...
    if ( !hvm_pae_enabled(v) || hvm_long_mode_active(v) )
        return;

    page = get_page_from_gfn(v->domain, cr3 >> PAGE_SHIFT, &p2mt, P2M_ALLOC);
```
```c
static inline void _check_lock_level(const struct domain *d, int l)
{
    int lvl = _lock_level(d, l);

    if ( unlikely(_get_lock_level() > lvl) )
    {
        printk("mm locking order violation: %i > %i\n", _get_lock_level(), lvl);
        BUG();
    }
}
```
- Consequences:
  - `shown`: When a guest retains non-zero bits in `guest_cr[3][maxphysaddr-1:32]` while entering or updating 32-bit PAE mode (`hvm_pae_enabled(v) && !hvm_long_mode_active(v)`) and the low 32-bit GFN `(uint32_t)guest_cr[3] >> PAGE_SHIFT` is a `p2m_populate_on_demand` entry, `hap_update_paging_modes()` pre-populates only the 64-bit GFN at `hap.c:790`, acquires `paging_lock(d)` (`MM_LOCK_ORDER_paging = 64`), and then `vmx_load_pdptrs()` demands-populates the truncated 32-bit GFN, invoking `pod_lock(p2m)` (`MM_LOCK_ORDER_pod = 48`). `_check_lock_level()` is always compiled in (including release builds with `CONFIG_DEBUG` unset) and executes unconditional `BUG()`, crashing the entire Xen host.

### Preconditions under Qubes defaults
- Host CPU: Intel VT-x with EPT (`vmx_load_pdptrs` is VMX-only; AMD SVM does not call it).
- Domain type: HVM or PVH guest on which Populate-on-Demand (PoD) has at least one remaining `p2m_populate_on_demand` GFN below 4 GiB. Under Qubes defaults, `qubes-core-admin/qubes/vm/qubesvm.py:2488-2489` disables `use_memory_hotplug` for all HVM qubes, `templates/libvirt/xen.xml:10-19` sets `<memory>` (`vm.maxmem`, default 4000 MiB) > `<currentMemory>` (`vm.memory`, default 400 MiB) for HVM qubes without PCI passthrough, and `tools/libs/guest/xg_dom_x86.c:1369-1370` enables `XENMEMF_populate_on_demand` whenever `nr_pages > target_pages`. Whether a guest's Linux balloon driver has already scrubbed all PoD entries below 4 GiB after boot vs before/without ballooning (e.g. standalone HVM, Windows HVM, or early-boot/custom kernel) could not be established statically.
- XSM: none required (standard guest VM-exit).

### Decisive observation for a lab test
- On an Intel Qubes OS host, in a PoD-backed HVM qube whose `p2m` still contains a `p2m_populate_on_demand` GFN below 4 GiB, transitioning a vCPU from 64-bit mode (with `CR3 = (1ULL << 32) | (pod_gfn << 12)`) into 32-bit PAE mode (`CR0.PG=1, CR4.PAE=1, EFER.LMA=0`) should emit `mm locking order violation: 64 > 48` followed by `Xen BUG at arch/x86/mm/mm-locks.h:68` on the Xen host console. After fixing `hap_update_paging_modes()` to truncate `cr3_gfn` to 32 bits when `!hvm_long_mode_active(v)` (or calling `vmx_load_pdptrs` / pre-populating outside `paging_lock`), no lock-order violation occurs and the host stays up.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `git log -L 780,812:xen/arch/x86/mm/hap/hap.c` confirms `hap_update_paging_modes()` still uses 64-bit `unsigned long cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT;` (last touched by `e71157d1ac`; `5cf6364289` added `>> PAGE_SHIFT` without 32-bit PAE truncation). Unfixed upstream.
- `xsa-history.tsv`: None of `XSA-77, 97, 173, 248, 397, 409, 410, 438` cover this lock-order violation.
- Tracker (`/srv/qubes-lab/tracker`): Not in `docs/submissions.md`. Tracked from the `vmx.c` side in `work/XF44-0059/FINDINGS.md` (`X44-0059-01`) and `work/XV-013/REDO.tsv`.

### Comparison with r43
- Present identically in `trees/r43/xen/arch/x86/mm/hap/hap.c:769-801` (`cr3_gfn` at line 772, `get_gfn` at line 779, `paging_lock` at line 780, `hap_update_cr3` at line 796).

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_update_paging_modes -k 10`: checked `_update_paging_modes` (`shadow/none.c:15`, stub), `paging_update_paging_modes` (`paging.h:287`, wrapper), `hap_update_cr3` (`hap.c:721`, does not hold `paging_lock`), `update_cr3` (`mm.c:559`, PV only), `paging_update_nestedmode` (`paging.c:932`, does not touch CR3/PoD). No other `paging_lock` -> `vmx_load_pdptrs` path found.
- `xenidx.py query --tree r44 'acquire p2m get_gfn before paging_lock for cr3 pdptr loading' -k 10`: checked `vmx_restore_cr0_cr3` (`vmx.c:993`, shadow-only `get_page_from_gfn` without `paging_lock`), `p2m_get_page_from_gfn` (`p2m.c:381`), `make_cr3` (`mm.c:514`), `new_guest_cr3` (`mm.c:3295`, PV only). None share the `paging_lock` -> `pod_lock` inversion.

### Optional features, modes, and Qubes defaults
- **Intel VT-x / EPT (HAP):** Enabled by default on Intel Qubes hosts (`CONFIG_HVM=y`, `CONFIG_SHADOW_PAGING` unset). Guest cannot change.
- **Populate-on-Demand (PoD):** Enabled by default in Qubes for HVM qubes without PCI passthrough when `maxmem > memory` (`qubes-core-admin/qubes/vm/qubesvm.py:2488-2489`, `templates/libvirt/xen.xml:10-19`, `tools/libs/guest/xg_dom_x86.c:1369-1370`), and for PVH qubes when `memory-hotplug` is absent (`qubesvm.py:2472-2501`). Guest cannot enable PoD itself, but can refrain from ballooning away PoD entries if its kernel/bootloader is untrusted or before ballooning completes.
- **32-bit PAE mode with retained 64-bit CR3:** Standard x86 architectural mode transition; fully controlled by any HVM/PVH guest kernel.

### Ratings
- `defect: high` — Unconditional release-build `BUG()` (`mm-locks.h:68`) caused by 64-bit vs 32-bit `cr3_gfn` mismatch under `paging_lock(d)`.
- `trigger under Qubes defaults: high` — Any Intel Qubes HVM qube without PCI passthrough (and PVH qubes without `memory-hotplug`) starts with PoD enabled (`maxmem > memory`) and can trigger the mode transition from guest kernel ring 0.

---

## LEAD X44-0117R2-02 | xen/arch/x86/mm/hap/guest_walk.c:78 | hap_p2m_ga_to_gfn_3_levels() offsets top_map up to 0xfe0 without bounding ga < 4 GiB, causing OOB read up to 4064 bytes into adjacent physical page top_mfn + 1

### Path from attacker to the line
1. Untrusted HVM or PVH guest enters 32-bit PAE paging mode (`CR0.PG=1, CR4.PAE=1, EFER.LMA=0`), setting `CR3` with non-zero bits `11:5` (e.g. `cr3 & 0xfe0 = 0xfe0`).
2. Guest triggers a linear-to-GFN translation with `ga >= 0x100000000UL` (4 GiB) via either:
   - Any HVM/PVH hypercall using `copy_from_guest_offset`/`copy_to_guest_offset` or multi-page `__hvm_copy`: `guest_handle_okay()` (`xen/arch/x86/include/asm/guest_access.h:41-43`) returns `true` unconditionally for `paging_mode_external(d)`, and 64-bit address arithmetic (`__hvm_copy` `addr += count` at `xen/arch/x86/hvm/hvm.c:3401`, or handle offset addition) produces `addr >= 0x100000000UL` -> `hvm_translate_get_page()` (`hvm.c:3258`) -> `paging_gva_to_gfn()` (`xen/arch/x86/mm/p2m.c:1680`);
   - Or emulated multi-page string I/O/MMIO crossing `0xffffffff`: `hvmemul_linear_to_phys()` (`xen/arch/x86/hvm/emulate.c:910-911`) increments 64-bit `addr += PAGE_SIZE` -> `paging_gva_to_gfn()`;
   - Or nested SVM NPT walk (`nsvm_hap_walk_L1_p2m()` at `xen/arch/x86/hvm/svm/nestedsvm.c:1135` -> `paging_ga_to_gfn_cr3()` at `paging.h:264`).
3. `hap_gva_to_gfn_3_levels()` (`xen/arch/x86/mm/hap/guest_walk.c:28-33`) -> `hap_p2m_ga_to_gfn_3_levels()` (`xen/arch/x86/mm/hap/guest_walk.c:35-125`).
4. `hap_p2m_ga_to_gfn_3_levels()` advances `top_map` by `cr3 & ~(PAGE_MASK | 31)` (`guest_walk.c:78`) and calls `guest_walk_tables_3_levels()` (`guest_walk.c:80-81`) with unmasked 64-bit `ga`.
5. `guest_walk_tables_3_levels()` (`xen/arch/x86/mm/guest_walk.c:225`) indexes `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]`, where `guest_l3_table_offset(va)` expands to `l3_table_offset(va)` = `(va >> 30) & 511` (`xen/arch/x86/include/asm/guest_pt.h:174`, `xen/arch/x86/include/asm/page.h:198-199`).

### Attacker-controlled values, defect, and consequences
- Attacker controls `cr3` bits `11:5` (`0..0xfe0`, 32-byte aligned offset inside `top_mfn`) and `ga` bits `38:30` (producing `l3_table_offset(ga)` in `0..511`, instead of the architectural PAE range `0..3`).
- Quoted code (`xen/arch/x86/mm/hap/guest_walk.c:76-82`):
```c
    top_map = map_domain_page(top_mfn);
#if GUEST_PAGING_LEVELS == 3
    top_map += (cr3 & ~(PAGE_MASK | 31));
#endif
    walk_ok = guest_walk_tables(v, p2m, ga, &gw, *pfec,
                                top_gfn, top_mfn, top_map);
    unmap_domain_page(top_map);
```
- Quoted callee (`xen/arch/x86/mm/guest_walk.c:220-227` and `xen/arch/x86/include/asm/guest_pt.h:174`, `page.h:198-199`):
```c
    l3gpa = gfn_to_gaddr(top_gfn) + ((unsigned long)top_map & ~PAGE_MASK) +
            guest_l3_table_offset(va) * sizeof(gw->l3e);
    if ( !hvmemul_read_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e)) )
    {
        gw->l3e = ((guest_l3e_t *)top_map)[guest_l3_table_offset(va)];
        hvmemul_write_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e));
    }
```
```c
#define guest_l3_table_offset(a) l3_table_offset(a)
#define l3_table_offset(a) (((a) >> L3_PAGETABLE_SHIFT) & (L3_PAGETABLE_ENTRIES - 1))
```
- Consequences:
  - `shown`: `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` reads 8 bytes at directmap offset `(cr3 & 0xfe0) + (((ga >> 30) & 511) * 8)` from `mfn_to_virt(top_mfn)`. With `cr3 & 0xfe0 = 0xfe0` (4064) and `l3_table_offset(ga)` in `4..511`, the read offset ranges from `4096` to `8152` bytes, reading up to 4,064 bytes out-of-bounds past `top_mfn` directly from adjacent physical host page `top_mfn + 1`.
  - `inferred`: If `top_mfn + 1` belongs to another domain, dom0, or Xen heap, the out-of-bounds qword is interpreted as a PAE PDPTE (present/reserved-bit/L2-GFN walk outcome), exposing a hypervisor/cross-domain memory information-leak oracle; if `top_mfn + 1` lies in an unmapped directmap hole (e.g. end of a physical RAM bank), the dereference causes a fatal Xen host `#PF` panic.

### Preconditions under Qubes defaults
- Domain type: Any standard unprivileged HVM or PVH qube on Intel or AMD (both use HAP `hap_p2m_ga_to_gfn_3_levels`).
- Guest kernel must be able to switch a vCPU to 32-bit PAE mode and invoke an HVM/PVH hypercall with a buffer/offset crossing 4 GiB or an emulated string access crossing `0xffffffff`.
- XSM: none required.
- Not established statically: whether Xen's directmap on typical Qubes hardware leaves unmapped pages immediately after allocatable domheap RAM banks (for the host `#PF` consequence), vs always mapping adjacent RAM owned by another domain/Xen (for the info-leak consequence).

### Decisive observation for a lab test
- In a 32-bit PAE HVM/PVH qube with `cr3` aligned to offset `0xfe0` inside a guest page and a hypercall or emulated linear access crossing `0x100000000UL`, the guest walk reads `top_mfn + 1` instead of faulting or wrapping at 32 bits; placing a known non-zero pattern (with bit 0 set and valid/reserved bits) in the adjacent MFN `top_mfn + 1` changes the returned `#PF` error code (`PFEC_reserved_bit` vs not-present) or follows the leaked GFN from `top_mfn + 1`. After masking `ga` to 32 bits in `hap_p2m_ga_to_gfn_3_levels()` (and/or masking `guest_l3_table_offset` to `GUEST_L3_PAGETABLE_ENTRIES - 1 = 3`), the read stays within `[cr3 & 0xfe0, (cr3 & 0xfe0) + 32)`.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `xen/arch/x86/mm/hap/guest_walk.c` is byte-identical to `r44`. Unfixed upstream.
- `xsa-history.tsv`: `XSA-173` (`4c5d78a10dc8`) touched `hap/guest_walk.c` and `mm/guest_walk.c` but did not restrict `guest_l3_table_offset` to `GUEST_L3_PAGETABLE_ENTRIES - 1` or bound `ga` in 3-level PAE.
- Tracker (`/srv/qubes-lab/tracker`): Not in `docs/submissions.md`. Related wrap-around path into `hap_p2m_ga_to_gfn_3_levels()` noted in `work/XV-011/VERIFY.md` (`X44-0095-02` from the `grant_table.c` / `guest_handle_okay` side) and `work/XV-013/VARIANTS.md` (`X44-0116-08`).

### Comparison with r43
- Byte-identical in `trees/r43/xen/arch/x86/mm/hap/guest_walk.c:76-82` (and `guest_pt.h:174`, `mm/guest_walk.c:225`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/guest_walk.c:hap_p2m_ga_to_gfn -k 10` and `xenidx.py query --tree r44 'PAE 3-level guest page table walk offset top_map by cr3 and index l3 table with unmasked virtual address' -k 10`:
  - `guest_walk_tables` (`xen/arch/x86/mm/guest_walk.c:225`): the direct array-dereference site consuming `top_map` and `guest_l3_table_offset(va)` — same root defect.
  - `shadow/multi.c:217,221,1121`: also uses `guest_l3_table_offset(va)` (with `v->arch.paging.shadow.gl3e[4]`!), but `CONFIG_SHADOW_PAGING` is disabled in Qubes `r44`.
  - `paging_ga_to_gfn_cr3` (`paging.h:257`): passes 64-bit `paddr_t ga` straight into `hap_p2m_ga_to_gfn_3_levels` for nested SVM PAE L1.
  - `show_page_walk` (`traps.c:320`) and `do_page_walk` (`x86_64/mm.c:62`): walk 4-level host/PV page tables only (not 3-level PAE offset pointers).

### Optional features, modes, and Qubes defaults
- **HAP (EPT/NPT):** Enabled by default for all HVM and PVH qubes on Intel and AMD (`CONFIG_HVM=y`).
- **32-bit PAE mode:** Standard x86 guest paging mode; any HVM/PVH guest kernel can switch a vCPU into 32-bit PAE mode at will.
- **Compat/HVM hypercalls (`CONFIG_COMPAT=y`, `CONFIG_HVM=y`):** Enabled in Qubes `r44` `.config`.

### Ratings
- `defect: high` — Direct out-of-bounds read of up to 4,064 bytes into adjacent physical host page `top_mfn + 1` via unmasked `guest_l3_table_offset` on an offset `top_map` pointer.
- `trigger under Qubes defaults: high` — Reachable from any default unprivileged HVM or PVH qube on Intel or AMD with no optional hypervisor features enabled.

---

## LEAD X44-0117R2-03 | xen/arch/x86/mm/hap/guest_walk.c:67 | hap_p2m_ga_to_gfn() !top_page exit leaves synthetic PFEC_implicit (bit 18) unmasked in *pfec, causing VMX ASSERT panic (debug) or VM-entry failure domain_crash (release)

### Path from attacker to the line
1. Untrusted HVM or PVH guest triggers emulation of a system-segment access (`GDT`, `LDT`, `IDT`, or `TR`) whose linear address resolves to MMIO (via `__hvmemul_read` at `xen/arch/x86/hvm/emulate.c:1396-1397`, `hvmemul_write` at `1489-1490`, `hvmemul_rmw` at `1543-1544`, `hvmemul_blk` at `1600-1601`, or `hvmemul_cmpxchg` at `1744-1745`, all setting `pfec |= PFEC_implicit`, where `PFEC_implicit = (1U << 18) = 0x40000` at `xen/arch/x86/include/asm/processor.h:46`).
2. `linear_read()` (`emulate.c:1295-1316`) or `linear_write()` (`emulate.c:1355-1373`) invokes `hvmemul_linear_mmio_read/write()` -> `hvmemul_linear_mmio_access()` (`emulate.c:1205`, when `!known_gla`) -> `hvmemul_linear_to_phys()` (`emulate.c:896` or `911`).
3. `hvmemul_linear_to_phys()` calls `paging_gva_to_gfn(curr, addr, &pfec)` (`p2m.c:1680`) -> `hap_gva_to_gfn()` (`hap/guest_walk.c:32`) -> `hap_p2m_ga_to_gfn()` (`hap/guest_walk.c:35-125`).
4. If the guest's `CR3` GFN is unmapped (e.g., removed concurrently by a second vCPU via `XENMEM_decrease_reservation` while vCPU1 is parked awaiting MMIO replay so `linear_read:1296` skips `hvm_copy_from_guest_linear`), `p2m_get_page_from_gfn()` returns `NULL` and `hap_p2m_ga_to_gfn()` takes the `!top_page` branch (`hap/guest_walk.c:67-71`).
5. `hvmemul_linear_to_phys()` (`emulate.c:901,926`) passes the returned `pfec` unmasked to `x86_emul_pagefault(pfec, addr, &hvmemul_ctxt->ctxt)` -> `handle_mmio()` (`xen/arch/x86/hvm/io.c:72`) -> `hvm_inject_event()` (`hvm.c:1767`) -> `vmx_inject_event()` (`vmx.c:2141`) -> `__vmx_inject_exception()` (`vmx.c:2010-2015`) or `svm_inject_event()` (`svm.c:1338`).

### Attacker-controlled values, defect, and consequences
- Attacker controls the system-segment descriptor base (mapping it to MMIO so emulation enters `hvmemul_linear_mmio_access`) and removes the vCPU's `CR3` GFN from its P2M (e.g., from a second vCPU while vCPU1 is paused for MMIO completion).
- Quoted code (`xen/arch/x86/mm/hap/guest_walk.c:67-71, 114-125`):
```c
    if ( !top_page )
    {
        *pfec &= ~PFEC_page_present;
        goto out_tweak_pfec;
    }
...
    *pfec = gw.pfec;

 out_tweak_pfec:
    if ( !hvm_nx_enabled(v) && !hvm_smep_enabled(v) )
        *pfec &= ~PFEC_insn_fetch;

    return gfn_x(INVALID_GFN);
```
- Compare normal walk failure (`xen/arch/x86/mm/guest_walk.c:112`): `gw->pfec = walk & (PFEC_user_mode | PFEC_write_access);` (strips `PFEC_implicit`). Compare `hvm_translate_get_page()` (`hvm.c:3271`): `pfinfo->ec = pfec & ~PFEC_implicit;` (worked around there, but NOT in `hvmemul_linear_to_phys()` at `emulate.c:901,926`).
- Quoted sink (`xen/arch/x86/hvm/vmx/vmx.c:2010-2015`):
```c
    if ( error_code != X86_EVENT_NO_EC )
    {
        ASSERT(error_code == (uint16_t)error_code);
        __vmwrite(VM_ENTRY_EXCEPTION_ERROR_CODE, error_code);
        intr_fields |= INTR_INFO_DELIVER_CODE_MASK;
    }
```
- Consequences:
  - `shown`: On `!top_page`, `*pfec` retains `PFEC_implicit` (`0x40000`), violating the invariant that `paging_gva_to_gfn()` returns only architectural PFEC bits (or `PFEC_page_paged`/`PFEC_page_shared`).
  - `shown`: On Intel VMX debug builds, `__vmx_inject_exception()` (`vmx.c:2012`) fails `ASSERT(error_code == (uint16_t)error_code)`, panicking the host.
  - `shown`: On Intel VMX release builds (Qubes `r44` has `CONFIG_DEBUG` unset), `__vmwrite(VM_ENTRY_EXCEPTION_ERROR_CODE, 0x40000)` writes reserved bit 18, causing `VMLAUNCH`/`VMRESUME` to fail with `VMX_INSN_INVALID_CONTROL_STATE` -> `vmx_vmentry_failure()` (`vmcs.c:1845-1849`) -> full VMCS dump to Xen console + `domain_crash(curr->domain)`.
  - `shown`: On AMD SVM (`svm.c:1338`), `eventinj.ec = 0x40000` injects a non-architectural `#PF` error code leaking Xen's internal `PFEC_implicit` flag into the guest.

### Preconditions under Qubes defaults
- Domain type: Any multi-vCPU HVM or PVH qube (Qubes defaults give AppVMs 2 vCPUs). On a 1-vCPU qube, cannot unmap `CR3` concurrently during MMIO replay.
- XSM: none required (`XENMEM_decrease_reservation` on self is permitted to every guest).
- Host impact under Qubes release builds (`CONFIG_DEBUG` unset): guest self-crash plus VMCS dump (no host panic on release builds; host panic only on debug builds).

### Decisive observation for a lab test
- In a 2-vCPU HVM/PVH qube on Intel, triggering an emulated system-segment read/write targeting an MMIO address while vCPU2 removes vCPU1's `CR3` GFN during stubdom/MMIO replay should produce `VMRESUME error: 0x7` (`VMX_INSN_INVALID_CONTROL_STATE`) and a VMCS dump showing `VM_ENTRY_EXCEPTION_ERROR_CODE` with bit 18 (`0x40000`) set on release Xen (or `Assertion 'error_code == (uint16_t)error_code' failed at vmx.c:2012` on debug Xen). After masking `*pfec &= ~(PFEC_page_present | PFEC_synth_mask)` at `hap/guest_walk.c:69`, the guest cleanly receives a normal architectural `#PF` (`ec = 0` or `2`).

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `xen/arch/x86/mm/hap/guest_walk.c` is byte-identical to `r44`. Unfixed upstream.
- `xsa-history.tsv`: `XSA-173` (`4c5d78a10dc8`) refactored `guest_walk_tables()` to stop synthetic PFEC bits leaking, but missed the `!top_page` early exit in `hap/guest_walk.c:67-71`.
- Tracker (`/srv/qubes-lab/tracker`): Not in `docs/submissions.md`. Verified in `work/XV-013/VERIFY.md` (`X44-0117-01`).

### Comparison with r43
- Byte-identical in `trees/r43/xen/arch/x86/mm/hap/guest_walk.c:67-71, 116-124`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/guest_walk.c:hap_p2m_ga_to_gfn -k 10` and `xenidx.py query --tree r44 'page fault error code pfec cleared on missing top page without masking synthetic bits' -k 10`:
  - Checked all `paging_gva_to_gfn()` callers: `hvm_translate_get_page()` (`hvm.c:3271`) explicitly masks `pfec & ~PFEC_implicit`; `hvm_map_entry()` (`hvm.c:2826`) passes `PFEC_page_present` only; `hvm/monitor.c:151` and `gdbsx.c:37` do not inject `#PF`; only `hvmemul_linear_to_phys()` (`emulate.c:896,911`) injects the returned `pfec` without masking.
  - `sh_gva_to_gfn` (`shadow/multi.c:3006`) always gets `gw.pfec` from `sh_walk_guest_tables` (and shadow is not built in Qubes).
  - `nvmx_update_pfec` (`vvmx.c:757`) only writes VMCS mask/match fields.

### Optional features, modes, and Qubes defaults
- **Multi-vCPU HVM/PVH qube:** Qubes defaults configure 2 vCPUs for standard AppVMs (`qubes-core-admin`), controllable by dom0 (not guest).
- **Release vs debug build:** Qubes ships `# CONFIG_DEBUG is not set` (`r44` and `r43` `xen/.config`), so release impact is VM-entry failure + VMCS dump + `domain_crash`, whereas debug builds panic the host.

### Ratings
- `defect: medium` — Synthetic `PFEC_implicit` bit leaks into injected `#PF` error code, violating `paging_gva_to_gfn()` contract and `__vmx_inject_exception()` invariant (debug host panic, release VM-entry failure).
- `trigger under Qubes defaults: medium` — Reachable by a default 2-vCPU HVM qube on Intel via system-segment MMIO replay + concurrent `XENMEM_decrease_reservation` on CR3, though release impact is guest self-crash + console VMCS dump rather than host panic.

---

## LEAD X44-0117R2-04 | xen/arch/x86/mm/hap/guest_walk.c:49 | hap_p2m_ga_to_gfn() maps top_page writable without checking p2m_ram_ro or p2m_ioreq_server, allowing set_ad_bits() to mutate read-only and write-protected pages

### Path from attacker to the line
1. Untrusted HVM or PVH guest points its `CR3` (4-level PML4 or 2-level PD) at a guest frame whose P2M type is `p2m_ram_ro` (read-only RAM where writes must be discarded) or `p2m_ioreq_server` (write-protected RAM whose writes must trap to an ioreq server).
2. Guest triggers a software guest page-table walk via instruction emulation, `hvm_copy_*`, or even an EPT write violation when hardware tries to set the Accessed bit on that `p2m_ram_ro`/`p2m_ioreq_server` page (`hvm_hap_nested_page_fault` at `hvm.c:1995-2002` -> `handle_mmio_with_translation` -> `hvm_emulate_one` -> `paging_gva_to_gfn` -> `hap_gva_to_gfn` -> `hap_p2m_ga_to_gfn`).
3. `hap_p2m_ga_to_gfn()` (`xen/arch/x86/mm/hap/guest_walk.c:49-83`) resolves `top_page = p2m_get_page_from_gfn(p2m, top_gfn, &p2mt, NULL, P2M_ALLOC | P2M_UNSHARE)`, maps it writable via `map_domain_page(top_mfn)` (`line 76`), and calls `guest_walk_tables()` (`line 80`).
4. On a successful walk, `guest_walk_tables()` (`xen/arch/x86/mm/guest_walk.c:478,494`) calls `set_ad_bits(&l4p[...].l4, ...)` (4-level) or `set_ad_bits(&l2p[...].l2, ...)` (2-level), which executes `cmpxchg(guest_p, old, new)` (`mm/guest_walk.c:41`) directly into `top_map`.

### Attacker-controlled values, defect, and consequences
- Attacker controls `CR3` (pointing to a `p2m_ram_ro` or `p2m_ioreq_server` GFN) and the virtual address `ga` (selecting which 8-byte slot in `top_map` is walked, provided that slot's existing bits form a valid present entry pointing to guest-controlled lower tables).
- Quoted code (`xen/arch/x86/mm/hap/guest_walk.c:48-83`):
```c
    top_gfn = _gfn(cr3 >> PAGE_SHIFT);
    top_page = p2m_get_page_from_gfn(p2m, top_gfn, &p2mt, NULL,
                                     P2M_ALLOC | P2M_UNSHARE);
    if ( p2m_is_paging(p2mt) ) { ... }
    if ( p2m_is_shared(p2mt) ) { ... }
    if ( !top_page ) { ... }
    top_mfn = page_to_mfn(top_page);

    ASSERT(mfn_valid(top_mfn));
    top_map = map_domain_page(top_mfn);
    ...
    walk_ok = guest_walk_tables(v, p2m, ga, &gw, *pfec,
                                top_gfn, top_mfn, top_map);
```
- `get_page_from_mfn_and_type()` (`xen/arch/x86/mm/p2m.c:356-363`) succeeds for all `P2M_RAM_TYPES`, which includes `p2m_ram_ro` (`p2m.h:83`) and `p2m_ioreq_server` (`p2m.h:88`), as well as `p2m_map_foreign` (`p2m.c:364`). Neither `hap_p2m_ga_to_gfn()` nor `guest_walk_tables()` checks `p2m_is_discard_write(p2mt)` (`p2m_ram_ro`) or `p2mt == p2m_ioreq_server` (unlike `__hvm_copy()` at `hvm.c:3364,3389`).
- Consequences:
  - `shown`: `set_ad_bits()` sets bit 5 (`_PAGE_ACCESSED`) — and in 2-level PSE, bit 6 (`_PAGE_DIRTY`) — via `cmpxchg` directly inside a `p2m_ram_ro` or `p2m_ioreq_server` page, bypassing EPT read-only write-discard semantics (`p2m_ram_ro`) and bypassing ioreq-server write interception (`p2m_ioreq_server`).
  - `inferred`: Security impact is limited to mutating bits 5/6 of 8-byte words that already have bit 0 (`_PAGE_PRESENT`) set and pass reserved-bit checks within the guest's own read-only ROM / ioreq-server-monitored pages (e.g. VGA/emulated device shadow tracking if an ioreq server relies on `HVMMEM_ioreq_server` write-protection). Note `p2m_grant_map_ro` is NOT affected because `get_page_from_mfn_and_type()` returns `NULL` for `P2M_GRANT_TYPES`.

### Preconditions under Qubes defaults
- Domain type: HVM guest whose device model (QEMU in stubdom) or toolstack marks guest pages `HVMMEM_ram_ro` or `HVMMEM_ioreq_server` via `XEN_DMOP_set_mem_type`.
- XSM: none required by the HVM guest itself.
- Not established statically: whether Qubes' default stubdom QEMU currently marks any guest GFNs as `HVMMEM_ram_ro` or `HVMMEM_ioreq_server` at runtime (QEMU's `xen_set_mem_type` uses `HVMMEM_ram_ro` for read-only ROMs when enabled; `HVMMEM_ioreq_server` is mainly used by vGPU/GVT-g or custom ioreq servers).

### Decisive observation for a lab test
- In an HVM guest with a page marked `HVMMEM_ram_ro` or `HVMMEM_ioreq_server` containing a present PTE with bit 5 (`_PAGE_ACCESSED`) clear, pointing `CR3` at that page and triggering an emulated access through that entry causes bit 5 in the read-only/write-protected page to flip from 0 to 1 without discarding the write or notifying the ioreq server.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `hap/guest_walk.c` and `mm/guest_walk.c` are unchanged from `r44`. Unfixed upstream.
- `xsa-history.tsv`: Not covered by `XSA-173` or any other XSA in `xsa-history.tsv`.
- Tracker (`/srv/qubes-lab/tracker`): Not in `docs/submissions.md` or any existing finding.

### Comparison with r43
- Byte-identical in `trees/r43/xen/arch/x86/mm/hap/guest_walk.c:48-83` (and `mm/guest_walk.c:463-502,548`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/guest_walk.c:hap_p2m_ga_to_gfn -k 10` and `xenidx.py query --tree r44 'map guest page table write accessed dirty bits readonly p2m' -k 10`:
  - `map_domain_gfn()` (`xen/arch/x86/mm/guest_walk.c:534-577`): **same variant** for lower-level guest page tables (`l3p`, `l2p`, `l1p`), which also calls `p2m_get_page_from_gfn()` without rejecting or reporting `p2m_ram_ro`/`p2m_ioreq_server` before `set_ad_bits()` writes bits 5 and 6!
  - `set_ad_bits()` (`xen/arch/x86/mm/guest_walk.c:27-45`): unconditionally performs `cmpxchg` without knowing whether the backing P2M type is read-only/ioreq_server.
  - `__hvm_copy()` (`xen/arch/x86/hvm/hvm.c:3364,3389`): properly checks both `p2mt == p2m_ioreq_server` and `!p2m_is_discard_write(p2mt)`.

### Optional features, modes, and Qubes defaults
- **`HVMMEM_ram_ro` / `HVMMEM_ioreq_server`:** Set only by a device model / stubdom via `XEN_DMOP_set_mem_type` (`dm.c:229,232`); guest cannot set these P2M types itself. Whether Qubes' default stubdom QEMU sets `HVMMEM_ram_ro` on BIOS/ROM ranges is `unknown` without inspecting stubdom QEMU binary/runtime.

### Ratings
- `defect: medium` — Bypasses `p2m_ram_ro` write-discard and `p2m_ioreq_server` write-interception invariants during software guest page walks (same pattern in `map_domain_gfn`).
- `trigger under Qubes defaults: low` — Limited to mutating A/D bits inside the guest's own `p2m_ram_ro`/`p2m_ioreq_server` pages (does not affect cross-domain `p2m_grant_map_ro`), and `HVMMEM_ioreq_server` is not used by default in Qubes.

---

## LEAD X44-0117R2-05 | xen/arch/x86/mm/hap/guest_walk.c:49 | hap_p2m_ga_to_gfn() calls p2m_get_page_from_gfn() on nestedp2m, whose slow path locks nestedp2m and unlocks hostp2m

### Path from attacker to the line
1. Untrusted L1 HVM guest with `nestedhvm=1` runs an L2 guest (`nestedhvm_is_n2(v)` true) and triggers a linear-to-GFN walk during L2 instruction emulation or `hvm_copy_*`.
2. `paging_gva_to_gfn()` (`xen/arch/x86/mm/p2m.c:1639-1657`) sets `p2m = p2m_get_nestedp2m(v)` and calls `mode->gva_to_gfn(v, p2m, va, pfec)` -> `hap_gva_to_gfn()` (`hap/guest_walk.c:32`) -> `hap_p2m_ga_to_gfn()` (`hap/guest_walk.c:35-125`).
3. `hap_p2m_ga_to_gfn()` calls `p2m_get_page_from_gfn(p2m, top_gfn, &p2mt, NULL, P2M_ALLOC | P2M_UNSHARE)` (`hap/guest_walk.c:49-50`, and again for leaf `gfn` at `hap/guest_walk.c:91-92`) with `p2m == nestedp2m`.
4. Inside `p2m_get_page_from_gfn()` (`xen/arch/x86/mm/p2m.c:394-418`), if the fast path fails while `p2m_is_ram(*t)` holds (e.g. concurrent page unmap/free racing `get_page()` in `nestedp2m`) or `p2m_locked_by_me(p2m)` is true, execution enters the slow path (`p2m.c:414-416`):
   - `get_gfn_type_access(p2m, ...)` acquires `p2m_lock(nestedp2m)`.
   - `put_gfn(p2m->domain, ...)` unlocks **`hostp2m`** (`p2m_put_gfn(p2m_get_hostp2m(d), ...)` at `p2m.h:523`), NOT `nestedp2m`!

### Attacker-controlled values, defect, and consequences
- L1 guest controls nested EPT/NPT mappings and L2 `CR3`/page tables and can concurrently call `XENMEM_decrease_reservation` on a frame cached in `nestedp2m` so `get_page_from_mfn_and_type()` returns `NULL` on the fast path while `*t` is `p2m_ram_rw`.
- Quoted code (`xen/arch/x86/mm/hap/guest_walk.c:48-50, 91-92` and `xen/arch/x86/mm/p2m.c:413-418`):
```c
    top_gfn = _gfn(cr3 >> PAGE_SHIFT);
    top_page = p2m_get_page_from_gfn(p2m, top_gfn, &p2mt, NULL,
                                     P2M_ALLOC | P2M_UNSHARE);
```
```c
    /* Slow path: take the write lock and do fixups */
    mfn = get_gfn_type_access(p2m, gfn_x(gfn), t, a, q, NULL);
    page = get_page_from_mfn_and_type(p2m->domain, mfn, *t);
    put_gfn(p2m->domain, gfn_x(gfn));
```
- Consequences:
  - `shown`: `nestedp2m->lock` remains permanently write-locked (`recurse_count` never decremented, `locker` stays set) while `hostp2m->lock` is unlocked without having been locked (underflowing `hostp2m->lock.recurse_count` / failing `ASSERT(gfn_locked_by_me(hostp2m, gfn))` at `p2m.c:341` on debug builds, or corrupting `hostp2m` lock state and deadlocking `nestedp2m` on release builds).
  - `inferred`: Subsequent `p2m_lock(nestedp2m)` from another vCPU or domain teardown (`hap_teardown`) spins forever, hanging host pCPUs / wedging domain teardown.

### Preconditions under Qubes defaults
- Requires `nestedhvm=1` (`nestedhvm_enabled(d)`). Under Qubes OS defaults, nested virtualization is explicitly disabled in `qubes-core-admin/templates/libvirt/xen.xml:25-27` (`<feature name='vmx' policy='disable'/>`, `<feature name='svm' policy='disable'/>`) and `libxl` defaults `nestedhvm = false`.
- XSM: none required once `nestedhvm=1` is enabled for the domain.

### Decisive observation for a lab test
- With `nestedhvm=1` enabled on a multi-vCPU HVM guest running L2, forcing `p2m_get_page_from_gfn(nestedp2m, ...)` into the slow path from `hap_p2m_ga_to_gfn()` triggers `ASSERT(gfn_locked_by_me(p2m, gfn))` at `p2m.c:341` on debug builds, or leaves `nestedp2m` permanently locked and underflows `hostp2m->lock.recurse_count` on release builds.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): both `hap/guest_walk.c:49,91` and `p2m.c:414-416` are unchanged from `r44`. Unfixed upstream.
- `xsa-history.tsv`: Not covered by any XSA in `xsa-history.tsv`.
- Tracker (`/srv/qubes-lab/tracker`): Not in `docs/submissions.md`. Tracked from the `p2m.c` side in `work/XV-013/VARIANTS.md` (`X44-0124-01`, noting `hap_p2m_ga_to_gfn` and `map_domain_gfn` as the nested-walk callers) and `work/XF44-0108/CHECKLIST.md`.

### Comparison with r43
- Present identically in `trees/r43/xen/arch/x86/mm/hap/guest_walk.c:49,91` and `trees/r43/xen/arch/x86/mm/p2m.c`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/guest_walk.c:hap_p2m_ga_to_gfn -k 10` and `xenidx.py query --tree r44 'look up gfn in p2m take write lock and unlock hostp2m' -k 10`:
  - `map_domain_gfn()` (`xen/arch/x86/mm/guest_walk.c:548`): same caller pattern passing `p2m` (`nestedp2m`) to `p2m_get_page_from_gfn()`.
  - `p2m_change_altp2m_gfn()` (`altp2m.c:521`) and `p2m_get_mem_access()` (`mem_access.c:424`): properly lock and unlock the specific `altp2m` / `p2m`.
  - Root fix site is `p2m_get_page_from_gfn()` (`p2m.c:416`: `p2m_put_gfn(p2m, gfn)` instead of `put_gfn(p2m->domain, gfn_x(gfn))`).

### Optional features, modes, and Qubes defaults
- **Nested HVM (`nestedhvm`):** Disabled by default in Qubes (`qubes-core-admin/templates/libvirt/xen.xml:25-27`, `libxl_create.c`). Guest cannot enable it.

### Ratings
- `defect: high` — Definite lock/unlock mismatch (`nestedp2m` locked, `hostp2m` unlocked) leading to lock corruption, debug `ASSERT`, and permanent `nestedp2m` deadlock.
- `trigger under Qubes defaults: low` — Requires `nestedhvm=1`, which is disabled by default in Qubes OS.

---

## LEAD X44-0117R2-06 | xen/arch/x86/mm/hap/hap.c:72 | hap_track_dirty_vram() omits locked d->is_dying check, leaking d->arch.hvm.dirty_vram.hap permanently when racing hap_teardown()

### Path from attacker to the line
1. Compromised PV64 stub domain invokes `HYPERVISOR_dm_op` with `XEN_DMOP_track_dirty_vram` targeting its HVM domain `d`: `do_dm_op()` (`xen/arch/x86/hvm/dm.c:355-365`, holding only `rcu_lock_remote_domain_by_id` and authorized by `xsm_dm_op(XSM_DM_PRIV, d)`) -> `dm.c:447-459` -> `track_dirty_vram()` (`dm.c:47-65`).
2. `track_dirty_vram()` checks `if ( d->is_dying ) return -ESRCH;` (`dm.c:54`) without any lock, then calls `hap_track_dirty_vram()` (`xen/arch/x86/mm/hap/hap.c:54-163`).
3. `hap_track_dirty_vram()` calls `dirty_bitmap = vzalloc(size)` (`hap.c:68`), widening the race window, then acquires `paging_lock(d)` (`hap.c:72`) without re-checking `d->is_dying`.
4. Concurrently, dom0 destroys `d` (`domain_kill()` -> `domain_relinquish_resources()` -> `paging_teardown()` -> `hap_teardown()` at `hap.c:624-641`), which sets `d->is_dying`, drains `d->arch.paging.total_pages` to `0`, and executes `XFREE(d->arch.hvm.dirty_vram.hap)` (`hap.c:638`) under `paging_lock(d)`.
5. `hap_track_dirty_vram()` then enters the `paging_lock(d)` critical section (`hap.c:72-85`), sees `d->arch.hvm.dirty_vram.hap == NULL`, allocates a fresh `struct hap_dirty_vram` via `xzalloc()` (`hap.c:78`), and stores it in `d->arch.hvm.dirty_vram.hap` (`hap.c:84`).
6. Later, `paging_final_teardown()` (`xen/arch/x86/mm/paging.c:819-832`) calls `hap_final_teardown()` (`hap.c:543-557`, which does NOT free `dirty_vram.hap`) and skips `hap_teardown()` because `d->arch.paging.total_pages == 0`.

### Attacker-controlled values, defect, and consequences
- Compromised stub domain controls timing and frequency of `XEN_DMOP_track_dirty_vram` calls (with `nr_frames > 0`, e.g. `nr_frames = 262144` so `vzalloc(32768)` widens the window) during target domain shutdown/destruction.
- Quoted code (`xen/arch/x86/mm/hap/hap.c:68-86, 543-557, 624-641`):
```c
        dirty_bitmap = vzalloc(size);
        if ( !dirty_bitmap )
            goto out;

        paging_lock(d);

        dirty_vram = d->arch.hvm.dirty_vram.hap;
        if ( !dirty_vram )
        {
            rc = -ENOMEM;
            if ( (dirty_vram = xzalloc(struct hap_dirty_vram)) == NULL )
            {
                paging_unlock(d);
                goto out;
            }

            d->arch.hvm.dirty_vram.hap = dirty_vram;
        }
```
```c
/* hap_teardown (hap.c:638) */
    XFREE(d->arch.hvm.dirty_vram.hap);
```
- Consequences:
  - `shown`: When `hap_track_dirty_vram()` acquires `paging_lock(d)` after `hap_teardown()` has freed `dirty_vram.hap` and reduced `total_pages` to 0, the newly allocated `struct hap_dirty_vram` (16 bytes + slab overhead in Xen heap) is never freed by `hap_final_teardown()` or `paging_final_teardown()` and leaks permanently.
  - `shown`: `hap_track_dirty_vram()` also proceeds to call `p2m_change_type_range()` (`hap.c:110`) / `p2m_log_dirty_range()` (`hap.c:127`) on the dying domain whose P2M has been torn down (kept from crashing only because XSA-410 preserves the root PT until `paging_final_teardown()` and `hap_alloc()` checks `d->is_dying` at `hap.c:240`).

### Preconditions under Qubes defaults
- Attacker: Compromised PV64 stub domain (1 vCPU is sufficient; races against dom0 destroying the target HVM qube, e.g., `sys-net`, `sys-usb`, or any HVM AppVM).
- XSM: `xsm_dm_op(XSM_DM_PRIV, d)` permits a stub domain to call `XEN_DMOP_track_dirty_vram` on its target HVM domain under Qubes dummy XSM policy.
- Impact per domain destruction is small (one `struct hap_dirty_vram` Xen heap object per raced destruction), requiring repeated HVM shutdown/restart cycles to accumulate significant leak.

### Decisive observation for a lab test
- Issuing `XEN_DMOP_track_dirty_vram` from a stubdom while dom0 destroys its target HVM domain (instrumenting or pausing between `dm.c:54` and `hap.c:72`) results in `d->arch.hvm.dirty_vram.hap != NULL` at the end of `paging_final_teardown()` (`paging.c:844`), confirming the permanent xenheap leak. Checking `if ( unlikely(d->is_dying) )` under `paging_lock(d)` in `hap_track_dirty_vram()` (and `XFREE(d->arch.hvm.dirty_vram.hap)` in `hap_final_teardown()`) prevents the leak.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `hap_track_dirty_vram()` (`hap.c:54-163`) and `hap_final_teardown()` (`hap.c:543-557`) are identical to `r44`. Unfixed upstream.
- `xsa-history.tsv`: `XSA-397` (`4f4db53784d9`) and `XSA-410` (`1df52a270225`) touched `hap_track_dirty_vram()` and `hap_teardown()`/`hap_final_teardown()`, but did not add a locked `d->is_dying` check or free `dirty_vram.hap` in `hap_final_teardown()`.
- Tracker (`/srv/qubes-lab/tracker`): Not in `docs/submissions.md`. Verified in `work/XV-013/VERIFY.md` (`X44-0117-02`).

### Comparison with r43
- Present identically in `trees/r43/xen/arch/x86/mm/hap/hap.c:49-158` (allocation at `r43:67-80`, `hap_final_teardown` at `r43:536-548`, `hap_teardown` at `r43:627`).

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_track_dirty_vram -k 10` and `xenidx.py query --tree r44 'allocate dirty vram tracking structure under paging lock without checking domain dying' -k 10`:
  - `shadow_track_dirty_vram()` (`shadow/hvm.c:998`): shares the same unlocked `dm.c:54` check, though shadow paging is not built in Qubes `r44`.
  - `hap_alloc()` (`hap.c:240`): properly checks `if ( unlikely(d->is_dying) ) return NULL;` under `paging_lock(d)`.
  - `paging_teardown()` (`paging.c:784`) / `hvm_domain_destroy()` (`hvm.c:777`): ioreq-server DMOPs get cleaned up idempotently on final destroy, unlike `dirty_vram.hap`.

### Optional features, modes, and Qubes defaults
- **HVM qube with PV64 Linux stub domain:** Default in Qubes OS for `sys-net`, `sys-usb`, and HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196-205`).
- **HAP:** Default (`CONFIG_HVM=y`, `CONFIG_SHADOW_PAGING` unset).

### Ratings
- `defect: medium` — Cleanly confirmed teardown race causing a permanent xenheap allocation leak (`struct hap_dirty_vram`) and post-teardown P2M range manipulation.
- `trigger under Qubes defaults: medium` — Reachable by a default 1-vCPU Qubes PV64 stubdom during target HVM destruction, though each win leaks only one small slab allocation.

---

## LEAD X44-0117R2-07 | xen/arch/x86/mm/hap/hap.c:96 | hap_track_dirty_vram() drops paging_lock() before p2m_change_type_range(), allowing concurrent calls to leak unbounded p2m->logdirty_ranges heap entries (and lacks begin_pfn + nr_frames wrap check)

### Path from attacker to the line
1. Compromised stub domain (or concurrent DMOP callers targeting HVM domain `d`) invokes `XEN_DMOP_track_dirty_vram` (`dm.c:447-459`) -> `track_dirty_vram()` (`dm.c:47-65`) -> `hap_track_dirty_vram()` (`xen/arch/x86/mm/hap/hap.c:54-163`).
2. Call 1 updates `dirty_vram->begin_pfn = P1`, `dirty_vram->end_pfn = P1 + N1` under `paging_lock(d)` and then releases `paging_lock(d)` at `hap.c:96` BEFORE calling `p2m_change_type_range(d, ostart, oend, p2m_ram_logdirty, p2m_ram_rw)` (`hap.c:103`) and `p2m_change_type_range(d, P1, P1 + N1, p2m_ram_rw, p2m_ram_logdirty)` (`hap.c:110`).
3. Call 2 concurrently acquires `paging_lock(d)`, reads `ostart = P1, oend = P1 + N1` (or runs the `nr_frames == 0` branch at `hap.c:138-157`), updates/frees `dirty_vram`, releases `paging_lock(d)` at `hap.c:96` or `153`, and executes `p2m_change_type_range(d, P1, P1 + N1, p2m_ram_logdirty, p2m_ram_rw)` (`rangeset_remove_range` at `p2m.c:917`) BEFORE Call 1 executes `p2m_change_type_range(d, P1, P1 + N1, p2m_ram_rw, p2m_ram_logdirty)` (`rangeset_add_range` at `p2m.c:921`).

### Attacker-controlled values, defect, and consequences
- Caller controls `begin_pfn`, `nr_frames` (0 to 262144), and concurrency across multiple vCPUs.
- Quoted code (`xen/arch/x86/mm/hap/hap.c:87-116, 138-158`):
```c
        if ( begin_pfn != dirty_vram->begin_pfn ||
             begin_pfn + nr_frames != dirty_vram->end_pfn )
        {
            unsigned long ostart = dirty_vram->begin_pfn;
            unsigned long oend = dirty_vram->end_pfn;

            dirty_vram->begin_pfn = begin_pfn;
            dirty_vram->end_pfn = begin_pfn + nr_frames;

            paging_unlock(d);

            domain_pause(d);
            p2m_enable_hardware_log_dirty(d);
            domain_unpause(d);

            if ( oend > ostart )
                p2m_change_type_range(d, ostart, oend,
                                      p2m_ram_logdirty, p2m_ram_rw);

            p2m_change_type_range(d, begin_pfn, begin_pfn + nr_frames,
                                  p2m_ram_rw, p2m_ram_logdirty);
```
- Consequences:
  - `shown`: Out-of-order execution of `rangeset_remove_range` before `rangeset_add_range` leaves disjoint ranges permanently inserted in `p2m->logdirty_ranges` (allocated via `rangeset_new(d, "log-dirty", 0)` at `p2m.c:52` with no `rangeset_limit`) and leaves stale `p2m_ram_logdirty` mappings after `dirty_vram.hap` has moved on or been freed. Repeating with non-adjacent single-page ranges accumulates unbounded `struct range` allocations in Xen heap until domain destruction (or until `alloc_range` returns `-ENOMEM` and `p2m.c:930` crashes `d`).
  - `shown`: Additionally, `begin_pfn + nr_frames` (`hap.c:88,94,110,156`) has no wrap-around check (contrast `shadow_track_dirty_vram()` at `shadow/hvm.c:1012` which checks `end_pfn < begin_pfn`). Wrap-around stores `end_pfn < begin_pfn` in `dirty_vram`, though `change_type_range()` (`p2m.c:877`) and `p2m_log_dirty_range()` (`p2m.c:2211`) guard `start > end` and skip the wrapped range without memory corruption.

### Preconditions under Qubes defaults
- Requires >= 2 concurrent callers of `XEN_DMOP_track_dirty_vram` on the same target HVM domain `d` (e.g. a stubdom with >= 2 vCPUs).
- Under Qubes defaults, `tools/libs/light/libxl_dm.c:2085` hardcodes `dm_config->b_info.max_vcpus = 1` for stub domains, so a default Qubes stubdom has only 1 vCPU and cannot self-race two concurrent `XEN_DMOP_track_dirty_vram` hypercalls.

### Decisive observation for a lab test
- With a 2-vCPU stubdom issuing interleaved `XEN_DMOP_track_dirty_vram` calls (alternating disjoint ranges and `nr_frames=0`), inspecting `p2m->logdirty_ranges` shows stale ranges accumulating even after `nr_frames=0` stops tracking. Serializing `hap_track_dirty_vram()` range transitions (or rejecting concurrent calls) eliminates the stale `logdirty_ranges` entries.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `hap_track_dirty_vram()` (`hap.c:87-158`) is identical to `r44`. Unfixed upstream.
- `xsa-history.tsv`: `XSA-397` (`4f4db53784d9`) removed `paging_log_dirty_enable()` from `hap_track_dirty_vram()` but did not serialize concurrent `hap_track_dirty_vram()` range changes.
- Tracker (`/srv/qubes-lab/tracker`): Not in `docs/submissions.md`. Related PML lock-order concurrency in `hap_track_dirty_vram` was noted in `work/XF44-0057/FINDINGS.md`.

### Comparison with r43
- Present identically in `trees/r43/xen/arch/x86/mm/hap/hap.c:82-153`.

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_track_dirty_vram -k 10`: checked `shadow_track_dirty_vram()` (`shadow/hvm.c:1012-1017`), which DOES check `end_pfn < begin_pfn` and holds `p2m_lock` + `paging_lock` continuously across the entire operation (not vulnerable to this race; shadow paging is not built in Qubes).
- `hap_enable_log_dirty` / `hap_disable_log_dirty` / `hap_clean_dirty_bitmap` (`hap.c:175-229`): dom0-only and serialized by `domctl_lock`.

### Optional features, modes, and Qubes defaults
- **Stubdom vCPU count:** Hardcoded to `1` in `tools/libs/light/libxl_dm.c:2085` (`dm_config->b_info.max_vcpus = 1`). Guest/stubdom cannot change it.

### Ratings
- `defect: medium` — Missing serialization across `paging_unlock(d)` -> `p2m_change_type_range()` allows unbounded `p2m->logdirty_ranges` Xen heap growth on multi-vCPU DMOP callers.
- `trigger under Qubes defaults: low` — Default Qubes stubdoms have only 1 vCPU (`libxl_dm.c:2085`), preventing self-concurrency from a compromised stubdom.

---

## LEAD X44-0117R2-08 | xen/arch/x86/mm/hap/hap.c:127 | hap_track_dirty_vram() calls non-preemptible p2m_log_dirty_range() for up to 262,144 GFNs under domain_pause() and p2m_lock()

### Path from attacker to the line
1. Compromised PV64 stub domain invokes `XEN_DMOP_track_dirty_vram` (`dm.c:447-459`) -> `track_dirty_vram()` (`dm.c:47-65`) with `nr_frames = GB(1) >> PAGE_SHIFT` (`262144`, the maximum allowed by `dm.c:51`) twice on the same range covering 1 GiB of its target HVM domain's RAM.
2. On the second call (`begin_pfn` and `begin_pfn + nr_frames` match `dirty_vram`), `hap_track_dirty_vram()` (`xen/arch/x86/mm/hap/hap.c:117-130`) drops `paging_lock(d)`, calls `domain_pause(d)` (`hap.c:121`), `p2m_flush_hardware_cached_dirty(d)` (`hap.c:124`), and `p2m_log_dirty_range(d, begin_pfn, nr_frames, dirty_bitmap)` (`hap.c:127`).
3. `p2m_log_dirty_range()` (`xen/arch/x86/mm/p2m.c:2192-2218`) acquires `p2m_lock(p2m)` (`p2m.c:2209`) and runs a tight loop over all `nr` frames (`p2m.c:2211-2213`) calling `p2m_change_type_one(d, pfn, p2m_ram_rw, p2m_ram_logdirty)` up to 262,144 times with zero `hypercall_preempt_check()` calls.

### Attacker-controlled values, defect, and consequences
- Compromised stub domain controls `begin_pfn` (can aim at 1 GiB of active 4 KiB-mapped guest RAM, e.g. in a driver domain with `iommu_use_hap_pt(d)` where `atomic_write_ept_entry()` also runs `iommu_sync_cache()` on every entry) and `nr_frames` up to 262,144 (`dm.c:51`).
- Quoted code (`xen/arch/x86/mm/hap/hap.c:117-130` and `xen/arch/x86/mm/p2m.c:2209-2215`):
```c
        else
        {
            paging_unlock(d);

            domain_pause(d);

            /* Flush dirty GFNs potentially cached by hardware. */
            p2m_flush_hardware_cached_dirty(d);

            /* get the bitmap */
            p2m_log_dirty_range(d, begin_pfn, nr_frames, dirty_bitmap);

            domain_unpause(d);
        }
```
```c
    p2m_lock(p2m);

    for ( i = 0, pfn = begin_pfn; pfn < begin_pfn + nr; i++, pfn++ )
        if ( !p2m_change_type_one(d, pfn, p2m_ram_rw, p2m_ram_logdirty) )
            dirty_bitmap[i >> 3] |= (1 << (i & 7));

    p2m_unlock(p2m);
```
- Consequences:
  - `shown`: A single hypercall executes up to 262,144 iterations of `p2m_change_type_one()` (two 4-level EPT/NPT walks, `epte_get_entry_emt()`, `atomic_write_ept_entry()`, and `iommu_sync_cache()` for IOMMU-enabled HVM domains) under `p2m_lock(p2m)` (spin-rwlock with preemption disabled) and `domain_pause(d)` with no hypercall continuation or preemption check (contrast `dm.c:285`, which preempts `set_mem_type`'s `p2m_change_type_one()` loop every 256 iterations). Similarly, `hap.c:103,110,156` run `p2m_change_type_range()` for up to 262,144 frames without preemption.
  - `inferred`: Sustained pCPU monopolization / scheduling latency spike (and potential soft-lockup / watchdog risk on slower or non-coherent-IOMMU hardware when repeated in a tight loop by a compromised stubdom). Note `p2m_lock()` sets `defer_flush++` (`mm-locks.h:320`), so TLB flushes are deferred until `p2m_unlock()`, and `nr_frames` is bounded to 262,144 (`dm.c:51`), limiting per-call duration.

### Preconditions under Qubes defaults
- Attacker: Compromised PV64 stub domain (1 vCPU sufficient) targeting its HVM qube (`sys-net`, `sys-usb`, or HVM AppVM with >= 1 GiB RAM).
- XSM: `xsm_dm_op(XSM_DM_PRIV, d)` permits the stub domain to invoke `XEN_DMOP_track_dirty_vram`.
- Not established statically: exact wall-clock duration of 262,144 `p2m_change_type_one()` iterations on Intel/AMD bare metal (whether it stays in tens/hundreds of milliseconds or can exceed the 5-second Xen watchdog on non-coherent VT-d / AMD NPT).

### Decisive observation for a lab test
- Measuring the wall-clock execution time of one `XEN_DMOP_track_dirty_vram(d, first_pfn=0, nr=262144, buf)` call from a stubdom after its target HVM qube dirties 1 GiB of 4K-mapped RAM (especially on a passthrough HVM domain with IOMMU enabled) shows whether a single unpreemptible call causes multi-hundred-millisecond pCPU stall or trips the Xen watchdog.

### Duplicate search
- Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `hap_track_dirty_vram()` (`hap.c:127`) and `p2m_log_dirty_range()` (`p2m.c:2192-2218`) are identical to `r44`. Unfixed upstream.
- `xsa-history.tsv`: `XSA-77`/`XSA-97` (`95e6d8222468`) added preemption to domctl log-dirty operations, and `dm.c:51` capped `nr_frames` at `GB(1) >> PAGE_SHIFT` without adding preemption to `p2m_log_dirty_range()`.
- Tracker (`/srv/qubes-lab/tracker`): Not in `docs/submissions.md`. Tracked in `work/XV-013/variants_run.py` (`X44-0117-03`).

### Comparison with r43
- Present identically in `trees/r43/xen/arch/x86/mm/hap/hap.c:122` (calling `paging_log_dirty_range()`, renamed to `p2m_log_dirty_range()` in `r44` by commit `240bde75cb`, with the same unpreempted loop).

### Variants
- `xenidx.py similar r44:xen/arch/x86/mm/hap/hap.c:hap_track_dirty_vram -k 10` and `xenidx.py query --tree r44 'loop over guest pfns changing p2m type to logdirty without hypercall preemption check' -k 10`:
  - `p2m_log_dirty_range()` (`xen/arch/x86/mm/p2m.c:2192-2218`): the direct unpreempted loop body called by `hap_track_dirty_vram()`.
  - `p2m_finish_type_change()` / `finish_type_change()` (`p2m.c:980-1050`): bounded by callers in small batches (`256` GFNs in `dm.c` continuation).
  - `set_mem_type()` (`dm.c:257-285`): calls `p2m_change_type_one()` with `hypercall_preempt_check()` every 256 iterations.

### Optional features, modes, and Qubes defaults
- **HVM qube with PV64 Linux stub domain:** Default in Qubes OS (`qubes-core-admin/templates/libvirt/xen.xml:196-205`).
- **IOMMU (`iommu_use_hap_pt`):** Enabled for HVM driver domains with PCI passthrough (`sys-net`, `sys-usb`).

### Ratings
- `defect: low` — Bounded to 262,144 iterations (`dm.c:51`) with deferred TLB flushes (`p2m_lock`), so it is a pCPU latency / missing-preemption defect rather than an unbounded loop.
- `trigger under Qubes defaults: medium` — Directly triggerable by any compromised 1-vCPU Qubes stubdom whose target HVM qube has >= 1 GiB RAM.
