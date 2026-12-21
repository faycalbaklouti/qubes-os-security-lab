# Findings — Chunk X44-0066 (`xen/arch/x86/include/asm/guest_pt.h:1-455`)

## LEAD X44-0066-01 | xen/arch/x86/include/asm/guest_pt.h:174 | guest_l3_table_offset masks PAE L3 index with 511 instead of 3, reading past mapped CR3 page top_map

### Path from the guest to the defect
When an HVM or PVH guest vCPU runs with 32-bit PAE paging enabled (`CR0.PG = 1`, `CR4.PAE = 1`, `EFER.LMA = 0`), `hap_paging_get_mode()` (`xen/arch/x86/mm/hap/hap.c:774-778`) sets `v->arch.paging.mode = &hap_paging_pae_mode` (`hap.c:881-888`), whose `.gva_to_gfn` callback is `hap_gva_to_gfn_3_levels` and `.p2m_ga_to_gfn` callback is `hap_p2m_ga_to_gfn_3_levels` (`xen/arch/x86/mm/hap/guest_walk_3.c:1-2`, `xen/arch/x86/mm/hap/guest_walk.c:28-83`). Multiple guest-reachable paths pass a 64-bit `unsigned long va` with bits `38:32` non-zero into `guest_walk_tables_3_levels` (`xen/arch/x86/mm/guest_walk_3.c:1-2`, `xen/arch/x86/mm/guest_walk.c:71,221-226`) where `guest_l3_table_offset(va)` (`xen/arch/x86/include/asm/guest_pt.h:174`) is evaluated:

- **Path A (HVM/PVH instruction emulation of multi-page or page-straddling linear accesses):**
  1. VM exit into HVM instruction emulation: `_hvm_emulate_one()` (`xen/arch/x86/hvm/emulate.c:2746-2760`) -> `x86_emulate()` (`xen/arch/x86/x86_emulate/x86_emulate.c:1866-1879,2179-2184,2226-2230`) -> `hvmemul_rep_movs()` / `hvmemul_rep_outs()` / `hvmemul_rep_stos()` / `hvmemul_rep_ins()` (`xen/arch/x86/hvm/emulate.c:1904-1935,1945-2013`).
  2. `hvmemul_virtual_to_linear()` (`xen/arch/x86/hvm/emulate.c:987-1007`) computes a 32-bit `unsigned long addr` in `[0, 0xffffffffUL]` (including `*linear = 0` for a reverse `DF = 1` string operation whose effective address starts near `0` with a non-zero segment base, or `addr = 0xfffff000UL` for a forward `DF = 0` multi-page string operation).
  3. `hvmemul_linear_to_phys()` (`xen/arch/x86/hvm/emulate.c:896-912`) translates the first page, then advances the 64-bit `unsigned long addr` without 32-bit wrapping at line `910` (`addr += reverse ? -PAGE_SIZE : PAGE_SIZE`), producing `addr = 0xfffffffffffff000UL` (`reverse == 1` from `addr == 0`, so `guest_l3_table_offset(addr) == 511`) or `addr = 0x100000000UL .. 0x100fff000UL` (`reverse == 0`, so `guest_l3_table_offset(addr) == 4`), and calls `paging_gva_to_gfn(curr, addr, &pfec)` at line `911`. (Similarly, `linear_read()` at `emulate.c:1267-1276,1299`, `linear_write()` at `emulate.c:1338-1347,1359`, and `hvm_task_switch()` at `xen/arch/x86/hvm/hvm.c:3126,3183` advance a 64-bit linear address across `0x100000000UL` without 32-bit truncation.)
  4. `paging_gva_to_gfn()` (`xen/arch/x86/mm/p2m.c:1632,1680`) -> `hap_gva_to_gfn_3_levels()` (`xen/arch/x86/mm/hap/guest_walk.c:28-33`) -> `hap_p2m_ga_to_gfn_3_levels()` (`xen/arch/x86/mm/hap/guest_walk.c:35-82`) -> `guest_walk_tables_3_levels()` (`xen/arch/x86/mm/guest_walk.c:71,221-226`) -> `guest_l3_table_offset(va)` (`xen/arch/x86/include/asm/guest_pt.h:174`).

- **Path B (32-bit HVM/PVH hypercall argument copy across `4 GiB`):**
  1. `hvm_hypercall()` (`xen/arch/x86/hvm/hypercall.c:105,174-176`) dispatches 32-bit mode `VMCALL`/`VMMCALL` via `call_handlers_hvm32()`.
  2. Any handler copying a multi-byte structure or array from/to a 32-bit guest linear pointer near `0xffffffffU` (for example `do_hvm_op` at `xen/arch/x86/hvm/hvm.c:5100-5124` via `copy_from_guest`, or compat handlers widening a 32-bit `compat_ptr_t` without a 4 GiB range bound because `guest_handle_okay` at `xen/arch/x86/include/asm/guest_access.h:41-43` short-circuits to `true` when `paging_mode_external(current->domain)` is set) calls `copy_from_user_hvm()` / `copy_to_user_hvm()` (`xen/arch/x86/hvm/hvm.c:3453-3494`) -> `__hvm_copy()` (`hvm.c:3328-3409`).
  3. On the first iteration (`addr = 0xfffffffcUL`, `count = 4`), `__hvm_copy()` translates the page below `4 GiB`, then advances `addr += count` in 64-bit `paddr_t` arithmetic (`hvm.c:3401`) to `addr = 0x100000000ULL` and calls `hvm_translate_get_page()` (`hvm.c:3258`) -> `paging_gva_to_gfn()` -> `hap_gva_to_gfn_3_levels()` -> `hap_p2m_ga_to_gfn_3_levels()` -> `guest_walk_tables_3_levels()` -> `guest_l3_table_offset(va)` (`xen/arch/x86/include/asm/guest_pt.h:174`).

### What the guest controls and what goes wrong
In `xen/arch/x86/include/asm/guest_pt.h:86-95,172-177`:
```c
#if GUEST_PAGING_LEVELS == 3

#define GUEST_L1_PAGETABLE_ENTRIES      512
#define GUEST_L2_PAGETABLE_ENTRIES      512
#define GUEST_L3_PAGETABLE_ENTRIES        4

#define GUEST_L1_PAGETABLE_SHIFT         12
#define GUEST_L2_PAGETABLE_SHIFT         21
#define GUEST_L3_PAGETABLE_SHIFT         30
...
#define guest_l1_table_offset(a) l1_table_offset(a)
#define guest_l2_table_offset(a) l2_table_offset(a)
#define guest_l3_table_offset(a) l3_table_offset(a)
#define guest_l4_table_offset(a) l4_table_offset(a)

#endif /* GUEST_PAGING_LEVELS != 2 */
```
Whereas the 2-level branch (`guest_pt.h:79-82`) masks with `(GUEST_L{1,2}_PAGETABLE_ENTRIES - 1)`, the `GUEST_PAGING_LEVELS != 2` branch aliases `guest_l3_table_offset(a)` to Xen's own 4-level `l3_table_offset(a)` (`xen/arch/x86/include/asm/page.h:198-199`, `xen/arch/x86/include/asm/page-bits.h:6,12,15`):
```c
#define L3_PAGETABLE_SHIFT      30
#define PAGETABLE_ORDER         9
#define L3_PAGETABLE_ENTRIES    (1 << PAGETABLE_ORDER) /* 512 */
#define l3_table_offset(a)         \
    (((a) >> L3_PAGETABLE_SHIFT) & (L3_PAGETABLE_ENTRIES - 1))
```
Thus in 3-level PAE builds (`GUEST_PAGING_LEVELS == 3`), `guest_l3_table_offset(va)` masks `va >> 30` with `511` (`0x1ff`) instead of `GUEST_L3_PAGETABLE_ENTRIES - 1` (`3`), even though a PAE L3 table (PDPT) has only 4 entries (32 bytes) and can reside at any 32-byte-aligned offset `cr3 & 0xfe0` inside the 4 KiB page `top_mfn`.

In `hap_p2m_ga_to_gfn_3_levels()` (`xen/arch/x86/mm/hap/guest_walk.c:76-82`):
```c
    top_map = map_domain_page(top_mfn);
#if GUEST_PAGING_LEVELS == 3
    top_map += (cr3 & ~(PAGE_MASK | 31));
#endif
    walk_ok = guest_walk_tables(v, p2m, ga, &gw, *pfec,
                                top_gfn, top_mfn, top_map);
```
And in `guest_walk_tables_3_levels()` (`xen/arch/x86/mm/guest_walk.c:220-227`):
```c
    /* Get the l3e and check its flag */
    l3gpa = gfn_to_gaddr(top_gfn) + ((unsigned long)top_map & ~PAGE_MASK) +
            guest_l3_table_offset(va) * sizeof(gw->l3e);
    if ( !hvmemul_read_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e)) )
    {
        gw->l3e = ((guest_l3e_t *)top_map)[guest_l3_table_offset(va)];
        hvmemul_write_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e));
    }
```
The guest controls `cr3` (specifically `top_gfn = cr3 >> 12`, choosing which guest RAM MFN `top_mfn` is mapped, and the 32-byte in-page offset `cr3 & 0xfe0` in `[0, 0xfe0]`) and the linear address `va` reaching `guest_walk_tables_3_levels()` (yielding `guest_l3_table_offset(va)` in `4..511`). Because `map_domain_page(top_mfn)` (`xen/arch/x86/domain_page.c:71-78`) returns the Xen 1:1 directmap pointer `mfn_to_virt(mfn_x(top_mfn))` for all HVM/PVH vCPUs in release (`NDEBUG`) and non-PV builds, `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` reads 8 bytes at `mfn_to_virt(top_mfn) + (cr3 & 0xfe0) + guest_l3_table_offset(va) * 8`. Whenever `(cr3 & 0xfe0) + guest_l3_table_offset(va) * 8 >= 0x1000`, this offset falls in `[0x1000, 0x1fd8]`, reading outside the mapped 4 KiB page `top_mfn` into the adjacent machine frame `mfn_x(top_mfn) + 1`:

- **Consequence 1 (`shown`):** Out-of-bounds 8-byte hypervisor memory read past the mapped 4 KiB guest `CR3` frame (`top_mfn`) into adjacent host physical memory `mfn_x(top_mfn) + 1` at any 8-byte-aligned offset in `[0, 0xfd8]` (`guest_walk.c:225`).
- **Consequence 2 (`shown`):** Cross-boundary information leak into guest-observable state:
  - During instruction emulation (where `v->arch.hvm.hvm_io.cache` is active, `emulate.c:2746-2750`), `guest_walk.c:226` writes the 8 out-of-bounds bytes from `mfn_x(top_mfn) + 1` into the per-vCPU emulation cache keyed by guest physical address `l3gpa = gfn_to_gaddr(top_gfn + 1) + offset` (`emulate.c:3145-3185`). In `guest_walk.c:229-237`, `guest_l3e_get_flags(gw->l3e)` and `guest_l3e_rsvd_bits(v, gw->l3e)` also branch on bit `0` (`_PAGE_PRESENT`) and reserved bits (`63:maxphysaddr`, `8:5`, `2:1`) of the out-of-bounds 8-byte value, recording `PFEC_reserved_bit | PFEC_page_present` vs `0` in `gw->pfec` (injected to the guest via `x86_emul_pagefault` at `emulate.c:926,1307,1367` or `hvm_inject_page_fault` at `hvm.c:3132,3188`).
  - Furthermore (`inferred` from `emulate.c:2759,3113-3143` and `hvm.c:3380`), if the same emulated instruction subsequently reads guest RAM at guest physical address `top_gfn + 1` with `hvmemul_cache` still active (for example when an `ops->rep_*` callback returns `X86EMUL_UNHANDLEABLE` after `hvmemul_linear_to_phys` populates `hvmemul_cache`, falling back to `read_ulong` in `x86_emulate.c:1881-1885,2182-2188`), `__hvm_copy()` (`hvm.c:3380`) hits `hvmemul_read_cache()` on `l3gpa` and returns the cached 8 bytes of `mfn_x(top_mfn) + 1` directly as guest data.
- **Consequence 3 (`inferred`):** Whole-host Xen crash (hypervisor `#PF` panic) if `mfn_x(top_mfn)` sits immediately below an unmapped E820 hole or the end of a RAM range in Xen's directmap (`xen/arch/x86/setup.c:1545-1566,1753-1799`, which maps only `E820_RAM` pages and module/crash ranges into the directmap), so `mfn_to_virt(mfn_x(top_mfn) + 1)` is unmapped in Xen's page tables.

*(Note: `guest_walk_tables_3_levels` only reads `top_map` and never writes to L3 entries—PAE PDPTEs have no Accessed/Dirty bits, and `set_ad_bits` on `l3p`/`l4p` at `guest_walk.c:485-499` is compiled under `#if GUEST_PAGING_LEVELS == 4`—so this defect does not corrupt host memory.)*

### Preconditions under Qubes defaults and `scope.tsv` verification
- **Domain types reaching this code under Qubes defaults:** Any untrusted PVH qube (default Qubes AppVM / TemplateVM) or HVM qube (such as `sys-net`, `sys-usb`, or standalone HVM qubes). A PV64 stubdomain cannot trigger it directly because PV64 uses Xen's PV paging paths rather than `hap_p2m_ga_to_gfn_3_levels`, though a compromised stubdomain for an HVM qube could trigger emulation exits in collaboration with or if controlling guest state; any HVM or PVH guest kernel can trigger it directly on its own vCPU without stubdomain involvement.
- **Config and XSM preconditions:** Requires only standard `CONFIG_HVM=y` (`xen/.config`), HAP enabled (default on all Qubes hardware), and PAE allowed (default for all HVM and PVH qubes). Does not depend on XSM (`# CONFIG_XSM is not set` in `xen/.config`), nested virtualization, shadow paging, or any PCI passthrough device.
- **Check of `scope.tsv` reachability note:** `scope.tsv` states: *"HVM/PVH emulation and VM exit handling (VMX and SVM), guest CPUID/MSR/FPU state and the instruction emulator, reached by every HVM or PVH qube; nested virtualisation and vPMU are off by default"* (class `G`). This note is accurate for `guest_pt.h` (all built functions except `guest_walk_to_page_order`'s non-NULL `page_order` caller in `nestedsvm.c:1135` are reached by every HVM or PVH qube via `paging_gva_to_gfn`, including HVM hypercall linear copies in `hvm.c:3453-3494` as well as instruction emulation).
- **What could not be established from source alone:** How frequently the physical page allocator assigns a guest RAM page `top_mfn` immediately adjacent to a host Xen heap page, another domain's page, or an unmapped E820 hole on a live Qubes OS host.

### Decisive observation for a lab test
In a temporary debug or instrumented Xen build (for example adding a warning or trace in `guest_walk_tables` at `xen/arch/x86/mm/guest_walk.c:221` logging `va`, `cr3 & 0xfe0`, and `guest_l3_table_offset(va)` whenever `GUEST_PAGING_LEVELS == 3 && guest_l3_table_offset(va) >= GUEST_L3_PAGETABLE_ENTRIES`), boot a throwaway PVH or HVM qube in 32-bit PAE mode and invoke either a 32-bit HVM hypercall whose linear argument straddles `0xffffffff` -> `0x100000000` or an emulated multi-page/page-straddling access crossing `0` / `4 GiB`. The decisive observation confirming the defect is `guest_walk_tables_3_levels` observing `guest_l3_table_offset(va) >= 4` (for example `4` or `511`) and computing a byte offset `(cr3 & 0xfe0) + guest_l3_table_offset(va) * 8 >= 4096` past the start of `top_mfn`. After changing `guest_l3_table_offset` (and/or truncating 32-bit linear addresses), the index stays within `0..3` (`< 32` bytes) and never crosses the `top_mfn` page boundary.

### Duplicate search
- **Newest upstream Xen (`/srv/qubes-lab/repos/xen`, commit `119f9b8f47`):**
  - `git log -n 5 --oneline -L 172,176:xen/arch/x86/include/asm/guest_pt.h` shows line `174` (`#define guest_l3_table_offset(a) l3_table_offset(a)`) has been unchanged since commit `c7b0916019` (*"x86: Move guest_l*e definitions into common code"*), while line `90` defines `#define GUEST_L3_PAGETABLE_ENTRIES 4`. The defect is still present at upstream HEAD.
- **XSA history (`xsa-history.tsv`):**
  - Lists only `XSA-173` (`8b17648339ba`, *"x86: limit GFNs to 32 bits for shadowed superpages"*), which modified `_PAGE_INVALID_BITS` for maxphysaddr enforcement and did not touch `guest_l3_table_offset` or 32-bit PAE L3 indexing.
- **Submissions and `JUDGE-QUEUE` on `aws`:**
  - Searched `/srv/qubes-lab/tracker/docs/submissions.md` and `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE/` for `guest_l3_table_offset`, `guest_pt`, `PAE`, and `top_map`: zero public or queued submissions exist.
- **Tracker search (`/srv/qubes-lab/tracker` on `aws`):**
  - No published advisory in `advisories/` covers this defect.
  - Parallel xenwave finder lane `XF44-0020` (`/srv/qubes-lab/tracker/work/XF44-0020/FINDINGS.md`, auditing `xen/common/sched/compat.c`) independently identified the `compat_poll` (`Path B`) caller side of this same bug reaching `guest_l3_table_offset(va)` at `xen/arch/x86/include/asm/guest_pt.h:174` with index `4`. Because `xen/arch/x86/include/asm/guest_pt.h:174` lives in this chunk (`X44-0066`) and is also reachable independently of `compat_poll` (via HVM instruction emulation `Path A` with indices up to `511` + `hvmemul_write_cache`, `linear_read`/`linear_write`, `hvm_task_switch`, and native `do_hvm_op` 32-bit calls), it is recorded here at its root definition site and cross-referenced to `XF44-0020`.

### Comparison with `r43`
- `diff -u /srv/lanes/xenwave/trees/r43/xen/arch/x86/include/asm/guest_pt.h /srv/lanes/xenwave/trees/r44/xen/arch/x86/include/asm/guest_pt.h` shows only the removal of the unused `gfn_to_paddr()` helper (`r43` lines `23-27`) and replacing `(gfn_x(gfn) << PAGE_SHIFT)` with `gfn_to_gaddr(gfn)` in `guest_walk_to_gpa()`.
- Both `r43` (`xen/arch/x86/include/asm/guest_pt.h:96,180` and `xen/arch/x86/mm/guest_walk.c:221-226`) and `r44` (`guest_pt.h:90,174` and `guest_walk.c:221-226`) have identical `GUEST_L3_PAGETABLE_ENTRIES` (`4`), `#define guest_l3_table_offset(a) l3_table_offset(a)` (mask `511`), and `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` PAE walk code. `r43` (Qubes OS 4.3, Xen 4.19.6) is identically affected.

### Variants checked
- Ran `xenidx.py similar r44:xen/arch/x86/include/asm/guest_pt.h:guest_l3e_rsvd_bits -k 15`, `xenidx.py similar r44:xen/arch/x86/include/asm/guest_pt.h:guest_l3e_get_gfn -k 15`, `xenidx.py query --tree r44 "PAE 3-level guest page table walk indexing L3 PDPT entry offset with 512 instead of 4 entries" -k 20`, and grepped all `*_table_offset(` definitions across `r44`:
  - `guest_l1_table_offset` / `guest_l2_table_offset` (2-level, `guest_pt.h:79-82`): mask with `GUEST_L{1,2}_PAGETABLE_ENTRIES - 1` (`1023`), matching the 4 KiB (1024 x 4B) tables. Clean.
  - `guest_l1_table_offset`, `guest_l2_table_offset`, `guest_l4_table_offset` (3/4-level, `guest_pt.h:172,173,175`): mask with `511` (`0x1ff`), matching 512 x 8B = 4 KiB tables (`l4_table_offset` is only compiled when `GUEST_PAGING_LEVELS >= 4`). Clean.
  - `shadow_l3_table_offset(a)` (`xen/arch/x86/mm/shadow/types.h:30,106`): exhibits the same macro pattern (`SHADOW_L3_PAGETABLE_ENTRIES` is `4` when `SHADOW_PAGING_LEVELS == 3`, while `#define shadow_l3_table_offset(a) l3_table_offset(a)` masks with `511`). However, `# CONFIG_SHADOW_PAGING is not set` in Qubes `xen/.config` (and even with shadow paging enabled on 64-bit Xen, `types.h:15-16` only sets `SHADOW_PAGING_LEVELS = 3` for 3-level shadow guests where `sh_walk_guest_tables` uses `guest_l3_table_offset`). Not built in Qubes.
  - `ept_lvl_table_offset` (`xen/arch/x86/mm/hap/nested_ept.c:132-136`) and `nept_rsv_bits_check` (`nested_ept.c:45-68`): EPT tables always have 512 8-byte entries (`EPT_PAGETABLE_ENTRIES - 1 == 511`) per 4 KiB page at all 4 levels. Clean.
  - `adjust_guest_l3e` / `unadjust_guest_l3e` (`xen/arch/x86/pv/mm.h:142-160`), `get_page_from_l3e` / `promote_l3_table` / `demote_l3_table` / `virt_to_xen_l3e` (`xen/arch/x86/mm.c:1142,1505,1914,5253`), and `init_xen_pae_l2_slots` (`xen/arch/x86/pv/mm.c:99-104`, `#ifdef CONFIG_PV32`): operate on 4-level 512-entry PV/Xen L3 page tables (or unbuilt `CONFIG_PV32` L2 slots bounded by `COMPAT_L2_PAGETABLE_XEN_SLOTS`). Clean.
  - `nsvm_hap_walk_L1_p2m` (`xen/arch/x86/hvm/svm/nestedsvm.c:1121-1141`): passes a 64-bit `L2_gpa` directly into `paging_ga_to_gfn_cr3` -> `hap_p2m_ga_to_gfn_3_levels` when an L1 SVM guest runs in 32-bit PAE mode with nested NPT, which reaches the same `guest_l3_table_offset` defect in `guest_pt.h:174` (nested virtualization is off by default in Qubes).

### Optional features, modes, and parameters
- **`virt_mode` (`pvh` / `hvm`):** Qubes default is `pvh` for AppVMs/TemplateVMs without PCI devices and `hvm` for qubes with PCI devices (`qubes-core-admin/qubes/vm/qubesvm.py:261-269`, `_default_virt_mode`). Guest cannot change its domain `virt_mode`, and both `pvh` and `hvm` reach this path.
- **HAP (`c_info->hap` / `PG_HAP_enable`):** Enabled by default for all non-PV domains in `libxl` (`tools/libs/light/libxl_create.c:70-72`, `libxl_defbool_setdefault(&c_info->hap, true)` when `info->cap_hap`), and `CONFIG_SHADOW_PAGING` is unset in Qubes `xen/.config`. Guest cannot change HAP mode.
- **PAE (`b_info->u.hvm.pae` / `<pae/>` / `CR4.PAE`):** Enabled by default for all non-PV qubes (`vm.virt_mode != 'pv'`) in `qubes-core-admin/templates/libvirt/xen.xml:79-80` (`<pae/>`) and `tools/libs/light/libxl_create.c:352` (`libxl_defbool_setdefault(&b_info->u.hvm.pae, true)`). Guest kernel freely controls `CR0.PG`, `CR4.PAE`, `EFER.LME`, and `CR3` on its own vCPUs at runtime, allowing any 64-bit HVM or PVH guest kernel to switch a vCPU into 32-bit PAE mode.
- **Shadow paging (`CONFIG_SHADOW_PAGING`) and PV32 (`CONFIG_PV32`):** Both disabled (`is not set`) in Qubes `xen/.config`. Guest cannot change them; neither is needed to trigger this defect.
- **Nested virtualization (`b_info->nested_hvm`):** Disabled by default in `tools/libs/light/libxl_create.c:468` (`false`) and omitted in `qubes-core-admin/templates/libvirt/xen.xml`. Guest cannot enable it; not needed for Path A or Path B.

### Ratings
- `defect: high` — `guest_pt.h:90` explicitly defines `GUEST_L3_PAGETABLE_ENTRIES` as `4` for `GUEST_PAGING_LEVELS == 3`, yet `guest_pt.h:174` uses 9-bit `l3_table_offset(a)` (mask `511`) instead of `GUEST_L3_PAGETABLE_ENTRIES - 1` (`3`), causing deterministic out-of-bounds reads up to `4088` bytes past `top_map` (crossing into adjacent host physical page `mfn_x(top_mfn) + 1`) whenever `va` has bits `38:32` set.
- `trigger under Qubes defaults: high` — Every default Qubes PVH or HVM qube has HAP and PAE enabled and can switch a vCPU into 32-bit PAE mode and reach `guest_walk_tables_3_levels` with `va >= 0x100000000UL` (or `0xfffffffffffff000UL`) via standard HVM instruction emulation or 32-bit HVM hypercalls without needing any special permissions, XSM policy, stubdomain compromise, or non-default VM feature.
