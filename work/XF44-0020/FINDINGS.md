## LEAD X44-0020-01 | xen/common/sched/compat.c:29 | compat_poll widens 32-bit ports handle without 4 GiB check, triggering PAE guest_walk_tables_3_levels OOB host read

### Summary and Consequences

In `compat_poll()` (`xen/common/sched/compat.c:24-34`), the 32-bit guest pointer `compat->ports` (`compat_ptr_t`, `uint32_t`) is widened to a 64-bit `XEN_GUEST_HANDLE(evtchn_port_t)` via `guest_from_compat_handle()` with no check that the array `[compat->ports.c, compat->ports.c + compat->nr_ports * sizeof(evtchn_port_t))` stays below 4 GiB (`0x100000000ULL`), and passed directly to `do_poll(&native)`. On HVM and PVH guests (`paging_mode_external(d) == true`), `guest_handle_okay()` in `do_poll()` short-circuits to `true`, and `__copy_from_guest_offset()` / `__hvm_copy()` perform 64-bit address arithmetic without wrapping at 32 bits. When an HVM or PVH guest running in 32-bit PAE mode (`CR0.PG=1, CR4.PAE=1, EFER.LMA=0`) passes `ports.c` near `0xffffffff` (e.g., `0xfffffffc` with `nr_ports >= 2`, or `0xfffffffd..0xffffffff` with `nr_ports >= 1`), linear address `0x100000000UL` reaches `guest_walk_tables_3_levels()`. Because `guest_l3_table_offset(va)` (`xen/arch/x86/include/asm/guest_pt.h:174`) expands to `l3_table_offset(va)` (`((va) >> 30) & 511`) instead of masking with `GUEST_L3_PAGETABLE_ENTRIES - 1` (`3`), `guest_l3_table_offset(0x100000000UL)` evaluates to `4`. With `CR3 & 0xfe0 == 0xfe0` (a valid 32-byte-aligned PAE PDPT placed in the final 32 bytes of a guest page `top_mfn`), `((guest_l3e_t *)top_map)[4]` dereferences `mfn_to_virt(top_mfn) + 0x1000`, reading 8 bytes past the end of `top_mfn` into host physical page `top_mfn + 1`.

Consequences:
- **Out-of-bounds 8-byte hypervisor read past the mapped guest CR3 page into `mfn_to_virt(top_mfn) + 0x1000` (`top_mfn + 1`)** (`shown`): every step from `hvm_hypercall()` through `compat_poll()`, `do_poll()`, `copy_from_user_hvm()`, `hap_p2m_ga_to_gfn_3_levels()`, and `guest_walk_tables_3_levels()` is proved by the quoted code below.
- **Wrong PAE PDPT slot read (`top_map[4]` at `cr3 + 0x20`, outside the 4-entry PAE PDPT) when `CR3 & 0xfe0 < 0xfe0`** (`shown`): violates 32-bit x86 linear-address wrapping and reads guest memory outside the architectural 32-byte PDPT.
- **Host crash (fatal Xen supervisor `#PF`) when `top_mfn + 1` is unmapped in Xen's direct map** (`inferred`): Xen maps only valid E820 RAM ranges in the direct map (`xen/arch/x86/setup.c:1795`), so if the guest owns a RAM page whose MFN sits immediately before an unmapped E820 hole, top of physical RAM, or an unmapped PDX gap, reading `mfn_to_virt(top_mfn) + 0x1000` faults in Xen.
- **Cross-domain / hypervisor memory information-leak oracle when `top_mfn + 1` is mapped in Xen's direct map** (`shown` for reading the 8-byte word at `top_mfn + 1` offset 0 into `gw->l3e`, checking `_PAGE_PRESENT` and `guest_l3e_rsvd_bits()`, and looking up `guest_l3e_get_gfn(gw->l3e)` in the attacker's own P2M; `inferred` for observable return-code / port-poll distinguishability `-EFAULT` vs `-EINVAL` vs `0` when that adjacent host qword has bit 0 set, zero PAE PDPTE reserved bits, and bits 51:12 matching an attacker-populated GFN).

### Path from Attacker to the Line

1. **Entry point**: An HVM or PVH guest kernel running in 32-bit PAE mode (`CR0.PG=1`, `CR4.PAE=1`, `EFER.LMA=0`, CPL=0) executes `VMCALL` (Intel VMX) or `VMMCALL` (AMD SVM) with `EAX = __HYPERVISOR_sched_op` (29), `EBX = SCHEDOP_poll` (3), and `ECX` pointing to a `struct compat_sched_poll` (or invokes it inside `__HYPERVISOR_multicall`).
2. `xen/arch/x86/hvm/vmx/vmx.c:4204-4206` (Intel VMX) or `xen/arch/x86/hvm/svm/svm.c:2520-2521` (AMD SVM): on VMEXIT, Xen syncs the guest's `CR3` (including bits 11:5, e.g., `0xfe0`) into `v->arch.hvm.guest_cr[3]`.
3. `xen/arch/x86/hvm/hypercall.c:105-181` (`hvm_hypercall`) or `xen/arch/x86/hvm/hypercall.c:198-218` (`hvm_do_multicall_call`): `hvm_guest_x86_mode(curr)` returns `X86_MODE_32BIT` (`!= X86_MODE_64BIT`), `hvmemul_cache_disable(curr)` disables the emulation read cache (`hypercall.c:154`), `curr->hcall_compat = true`, and `call_handlers_hvm32()` dispatches `__HYPERVISOR_sched_op` to `compat_sched_op()` (per `xen/include/hypercall-defs.c:121,267`).
4. `xen/common/sched/core.c:1907,1961-1972` (compiled as `compat_sched_op` via `#define do_sched_op compat_sched_op`, `#define do_poll compat_poll`, `#define sched_poll compat_sched_poll`, and `#include "core.c"` in `xen/common/sched/compat.c:10,36-39`): `copy_from_guest(&sched_poll, arg, 1)` copies the guest's `struct compat_sched_poll` onto the stack and calls `compat_poll(&sched_poll)` (`core.c:1969`).
5. `xen/common/sched/compat.c:24-34` (`compat_poll`): `XLAT_sched_poll(&native, compat)` invokes `guest_from_compat_handle((_d_)->ports, (_s_)->ports)` (line 29), zero-extending 32-bit `compat->ports.c` into 64-bit `native.ports.p` without checking `compat_handle_okay()` or 4 GiB wraparound, and calls `do_poll(&native)` (line 33).
6. `xen/common/sched/core.c:1449-1503` (`do_poll`): checks `sched_poll->nr_ports > 128` (`core.c:1458`) and `guest_handle_okay(sched_poll->ports, sched_poll->nr_ports)` (`core.c:1461`), which returns `true` unconditionally for HVM/PVH (`paging_mode_external(current->domain)` in `xen/arch/x86/include/asm/guest_access.h:41-43`). In the loop (`core.c:1490-1494`), `__copy_from_guest_offset(&port, sched_poll->ports, i, 1)` computes `(const void *)(s_ + i * sizeof(evtchn_port_t))` in 64-bit unsigned arithmetic (`xen/include/xen/guest_access.h:148-155`).
7. `xen/arch/x86/include/asm/guest_access.h:32-35` -> `xen/arch/x86/hvm/hvm.c:3482-3494` (`copy_from_user_hvm`): `is_compat_arg_xlat_range(0x100000000UL, 4)` is false; calls `hvm_copy_from_guest_linear(&port, 0x100000000UL, 4, 0, NULL)` (`hvm.c:3492`).
8. `xen/arch/x86/hvm/hvm.c:3435-3442` -> `xen/arch/x86/hvm/hvm.c:3328-3409` (`__hvm_copy`): calls `hvm_translate_get_page(current, addr, true, PFEC_page_present, NULL, ...)` (`hvm.c:3359`), and for unaligned `ports.c` (`0xfffffffd..0xffffffff`) increments 64-bit `paddr_t addr += count` across `0x100000000UL` (`hvm.c:3401`).
9. `xen/arch/x86/hvm/hvm.c:3247-3258` (`hvm_translate_get_page`) -> `xen/arch/x86/mm/p2m.c:1632-1680` (`paging_gva_to_gfn`) -> `xen/arch/x86/mm/hap/hap.c:772-778,880-887` (`hap_paging_pae_mode.gva_to_gfn = hap_gva_to_gfn_3_levels`).
10. `xen/arch/x86/mm/hap/guest_walk.c:28-82` (compiled via `hap/guest_walk_3.c` with `GUEST_PAGING_LEVELS == 3`): maps guest CR3 page with `top_map = map_domain_page(top_mfn)` (which returns `mfn_to_virt(top_mfn)` for all HVM/PVH vCPUs at `xen/arch/x86/domain_page.c:77-78`), adds `cr3 & ~(PAGE_MASK | 31)` (`hap/guest_walk.c:78`, up to `0xfe0`), and calls `guest_walk_tables_3_levels(v, p2m, ga, &gw, *pfec, top_gfn, top_mfn, top_map)`.
11. `xen/arch/x86/mm/guest_walk.c:220-227` (compiled via `guest_walk_3.c` with `GUEST_PAGING_LEVELS == 3`): because the emulation cache is disabled during `hvm_hypercall()`, `hvmemul_read_cache()` returns `false`, and line 225 reads `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]`. By `xen/arch/x86/include/asm/guest_pt.h:174`, `xen/arch/x86/include/asm/page.h:198-199`, and `xen/arch/x86/include/asm/page-bits.h:6,12,15`, `guest_l3_table_offset(0x100000000UL)` is `((0x100000000UL) >> 30) & 511 == 4`, reading `*(uint64_t *)(mfn_to_virt(top_mfn) + 0xfe0 + 4 * 8) == *(uint64_t *)(mfn_to_virt(top_mfn) + 0x1000)`.

### Attacker-Controlled Values and Quoted Code

Attacker controls:
- Guest paging mode (`CR0.PG=1, CR4.PAE=1, EFER.LME=0`) and `CR3 = (valid_guest_ram_gfn << 12) | 0xfe0`.
- `struct compat_sched_poll`: `ports.c = 0xfffffffc` and `nr_ports = 2` (with page `0xfffff000` mapped and containing a valid non-pending `evtchn_port_t` at `0xfffffffc`), OR unaligned `ports.c = 0xfffffffd..0xffffffff` and `nr_ports = 1` (with page `0xfffff000` mapped), and `timeout = 0`.

`xen/common/sched/compat.c:24-34`:
```c
static int compat_poll(const struct compat_sched_poll *compat)
{
    struct sched_poll native;

#define XLAT_sched_poll_HNDL_ports(_d_, _s_) \
    guest_from_compat_handle((_d_)->ports, (_s_)->ports)
    XLAT_sched_poll(&native, compat);
#undef XLAT_sched_poll_HNDL_ports

    return do_poll(&native);
}
```

`xen/common/sched/core.c:1458-1462,1490-1495`:
```c
    if ( sched_poll->nr_ports > 128 )
        return -EINVAL;

    if ( !guest_handle_okay(sched_poll->ports, sched_poll->nr_ports) )
        return -EFAULT;
...
    for ( i = 0; i < sched_poll->nr_ports; i++ )
    {
        rc = -EFAULT;
        if ( __copy_from_guest_offset(&port, sched_poll->ports, i, 1) )
            goto out;
```

`xen/include/xen/guest_access.h:148-155`:
```c
#define __copy_from_guest_offset(ptr, hnd, off, nr) ({          \
    unsigned long s_ = (unsigned long)(hnd).p;                  \
    typeof(*(ptr)) *_d = (ptr);                                 \
    (void)((hnd).p == _d);                                      \
    __raw_copy_from_guest(_d,                                   \
                          (const void *)(s_ + (off) * sizeof(*_d)), \
                          (nr) * sizeof(*_d));                  \
})
```

`xen/arch/x86/hvm/hvm.c:3482-3494`:
```c
unsigned int copy_from_user_hvm(void *to, const void *from, unsigned int len)
{
    int rc;

    if ( current->hcall_compat && is_compat_arg_xlat_range(from, len) )
    {
        memcpy(to, from, len);
        return 0;
    }

    rc = hvm_copy_from_guest_linear(to, (unsigned long)from, len, 0, NULL);
    return rc ? len : 0; /* fake a copy_from_user() return code */
}
```

`xen/arch/x86/mm/hap/guest_walk.c:76-82`:
```c
    top_map = map_domain_page(top_mfn);
#if GUEST_PAGING_LEVELS == 3
    top_map += (cr3 & ~(PAGE_MASK | 31));
#endif
    walk_ok = guest_walk_tables(v, p2m, ga, &gw, *pfec,
                                top_gfn, top_mfn, top_map);
    unmap_domain_page(top_map);
```

`xen/arch/x86/mm/guest_walk.c:218-238` (with `GUEST_PAGING_LEVELS == 3`):
```c
#else /* PAE only... */

    /* Get the l3e and check its flag */
    l3gpa = gfn_to_gaddr(top_gfn) + ((unsigned long)top_map & ~PAGE_MASK) +
            guest_l3_table_offset(va) * sizeof(gw->l3e);
    if ( !hvmemul_read_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e)) )
    {
        gw->l3e = ((guest_l3e_t *)top_map)[guest_l3_table_offset(va)];
        hvmemul_write_cache(v, l3gpa, &gw->l3e, sizeof(gw->l3e));
    }

    gflags = guest_l3e_get_flags(gw->l3e);
    if ( !(gflags & _PAGE_PRESENT) )
        goto out;

    if ( guest_l3e_rsvd_bits(v, gw->l3e) )
    {
        gw->pfec |= PFEC_reserved_bit | PFEC_page_present;
        goto out;
    }
```

`xen/arch/x86/include/asm/guest_pt.h:86-94,172-176` and `xen/arch/x86/include/asm/page.h:198-199`:
```c
#if GUEST_PAGING_LEVELS == 3
...
#define GUEST_L3_PAGETABLE_ENTRIES        4
...
#define GUEST_L3_PAGETABLE_SHIFT         30
...
#define guest_l3_table_offset(a) l3_table_offset(a)
```
```c
#define l3_table_offset(a)         \
    (((a) >> L3_PAGETABLE_SHIFT) & (L3_PAGETABLE_ENTRIES - 1))
```
(`L3_PAGETABLE_ENTRIES` is `1 << PAGETABLE_ORDER` = `512` in `xen/arch/x86/include/asm/page-bits.h:12,15`.)

### Preconditions Under Qubes Defaults and What Could Not Be Established

- **Domain types**: Any HVM or PVH qube kernel (including default PVH AppVMs and HVM qubes such as `sys-net` and `sys-usb`). Does not apply to PV64 stub domains (`CONFIG_PV32` is disabled).
- **Xen config**: `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_XSM` not set (all match Qubes `xen/.config`).
- **Guest features**: HAP paging and PAE CPUID bit are enabled by default for all HVM and PVH qubes (`libxl_create.c:70-72`, `qubes-core-admin/templates/libvirt/xen.xml:79-80`).
- **Privilege / XSM**: None beyond guest ring 0 (kernel). `SCHEDOP_poll` has no XSM restriction.
- **Could not be established from source alone**: Whether on a given Qubes host an unprivileged qube can reliably obtain a guest page whose `top_mfn + 1` is unmapped in Xen's direct map (causing an immediate host `#PF` panic) vs. mapped to another domain's or Xen's RAM (causing a cross-domain/Xen qword read oracle). That depends on host E820 layout, PDX compression, and Xen page-allocator placement.

### Decisive Observation for a Lab Test

In a throwaway HVM or PVH guest whose vCPU runs in 32-bit PAE mode with `CR3` placed at offset `0xfe0` of a guest RAM page `top_mfn`:
1. Set `compat_sched_poll` to `ports.c = 0xfffffffc`, `nr_ports = 2`, `timeout = 0` (with a valid, non-pending event-channel port stored at guest linear address `0xfffffffc`), and invoke `__HYPERVISOR_sched_op(SCHEDOP_poll, &poll)`.
2. Observe either:
   - With a synthetic `top_mfn` whose adjacent host frame `top_mfn + 1` holds a valid PAE PDPTE pointing to a guest-owned L2 GFN (at offset 0 of `top_mfn + 1`), `HYPERVISOR_sched_op(SCHEDOP_poll, ...)` follows that out-of-bounds PDPTE from `top_mfn + 1` into the guest's L2/L1 and returns `0` or `-EINVAL` (matching the port placed in that L2/L1 target page) instead of `-EFAULT` (or wrapping to linear address `0x00000000`).
   - Or, when `top_mfn` is the last MFN before an unmapped directmap boundary (or under a hypervisor instrumented with bounds checks on `guest_l3_table_offset(va) < GUEST_L3_PAGETABLE_ENTRIES`), the call triggers a Xen page fault / assertion failure at `guest_walk.c:225` with `guest_l3_table_offset(va) == 4`.
3. After fixing `guest_l3_table_offset` to mask by `GUEST_L3_PAGETABLE_ENTRIES - 1` (and/or enforcing 32-bit linear-address bounds/wrapping in `compat_poll` / `copy_from_user_hvm`), the OOB read into `top_mfn + 1` no longer occurs.

### Duplicate Search

- **Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`)**:
  - `git blame -L 24,44 xen/common/sched/compat.c`: `compat_poll` body is unchanged since `2942f45e09f` (2007-01-05, `const` added in `d9fe1d743fd` on 2024-02-22). Not fixed upstream.
  - `git grep -n guest_l3_table_offset xen/arch/x86/include/asm/guest_pt.h`: still `#define guest_l3_table_offset(a) l3_table_offset(a)` at line 174. Not fixed upstream.
  - `git log -n 5 --oneline -S guest_l3_table_offset -- xen/arch/x86/mm/guest_walk.c`: last touched by `8e85181cf8` (`x86/mm: use cache in guest_walk_tables()`) and `8bbb3c689c`. Not fixed upstream.
- **`xsa-history.tsv`**:
  - `xen/common/sched/compat.c`: `-` (no XSAs).
  - `xen/arch/x86/include/asm/guest_pt.h`: `XSA-173` (`8b17648339ba`); `xen/arch/x86/mm/guest_walk.c`: `XSA-173`, `XSA-176` (`46699c7393bd`). Neither addressed `guest_l3_table_offset` masking on 32-bit linear-address wraparound.
- **Public tracker (`ssh aws` `/srv/qubes-lab/tracker`)**:
  - `git grep -n "compat_poll\|compat_set_timer_op\|compat_sched_poll\|guest_l3_table_offset\|guest_walk_tables_3\|hap_gva_to_gfn_3"` returned no advisories, issues, or prior findings (only raw diff lines in `work/EXP-U56/src/diffs/mm.diff` and xenwave setup TSVs).

### Comparison with `r43`

- `diff -u trees/r43/xen/common/sched/compat.c trees/r44/xen/common/sched/compat.c`: identical code (only a 5-line top banner comment was removed in `r44`).
- `diff -u trees/r43/xen/arch/x86/include/asm/guest_pt.h trees/r44/xen/arch/x86/include/asm/guest_pt.h` and `guest_walk.c`: identical `guest_l3_table_offset(a)` macro and PAE `((guest_l3e_t *)top_map)[guest_l3_table_offset(va)]` read. `r43` (Qubes OS 4.3, Xen 4.19.6) is affected identically.

### Variants

- `xenidx.py similar r44:xen/common/sched/compat.c:compat_poll -k 20` top hits checked:
  - `xen/common/sched/core.c:do_poll` (rank 2): native callee; skips `guest_handle_okay` under `paging_mode_external` and performs 64-bit `__copy_from_guest_offset`.
  - `xen/arch/x86/compat.c:do_sched_op_compat` (rank 3) and `do_event_channel_op_compat` (rank 20): PV-only (`-` in `hvm32` column of `hypercall-defs.c`), unreachable from HVM/PVH.
  - `xen/arch/x86/x86_64/cpu_idle.c:copy_from_compat_state` (rank 5): platform_op, hardware domain only.
  - `xen/arch/x86/pv/callback.c:compat_callback_op` (rank 14): PV-only (`-` in `hvm32`).
- `xenidx.py query --tree r44 "compat hypercall translates 32-bit guest handle to 64-bit guest handle without checking 32-bit wraparound" -k 20` top hits checked:
  - `xen/arch/x86/hvm/hypercall.c:hvm_hypercall` (rank 2) and `xen/arch/x86/mm/hap/guest_walk.c:hap_gva_to_gfn` (rank 9): directly on this call chain.
- Direct grep of `guest_from_compat_handle` and HVM32 compat handlers in `r44` revealed broader variants sharing the exact same mechanism (`copy_from_user_hvm` / `__hvm_copy` / `compat_handle_okay` not rejecting or wrapping `>= 4 GiB` addresses for 32-bit HVM/PVH guests, combined with `guest_l3_table_offset`):
  - `compat_sched_op` (`xen/common/sched/core.c:1930,1946,1966,1980,2002`, instantiated by `xen/common/sched/compat.c:39`): `copy_from_guest(..., arg, 1)` with `arg = 0xfffffffd..0xffffffff` advances `addr` across `0x100000000UL` inside `__hvm_copy()`.
  - `compat_memory_op` (`xen/common/compat/memory.c:282-314`): `compat_handle_okay()` returns `true` for `paging_mode_external`, and `__copy_from_compat_offset()` / `guest_from_compat_handle()` advance in 64-bit arithmetic past `0x100000000UL` (up to `nr_extents`/`size` entries).
  - `compat_grant_table_op` (`xen/common/compat/grant_table.c`, reachable via `hvm_grant_table_op` for `GNTTABOP_setup_table` etc.) and `compat_dm_op` (`xen/arch/x86/hvm/dm.c:673-686`, requires `XSM_DM_PRIV`): use `guest_from_compat_handle()` / `copy_from_guest_offset()` on 32-bit guest handles.
  - Note: in compat hypercalls accepting larger 32-bit array counts/offsets (beyond `do_poll`'s 128-entry cap), `va` can advance well past `0x100000000UL`, allowing `guest_l3_table_offset(va)` to take values `4..511` (up to `511 * 8 = 4088` bytes past `top_map`, covering virtually the entire adjacent host page `top_mfn + 1` even when `cr3 & 0xfe0 != 0xfe0`).

### Optional Features, Modes, and Parameters

| Feature / Mode / Parameter | Qubes Default | Source | Guest Can Change? |
|---|---|---|---|
| `CONFIG_COMPAT` | `y` | `trees/r44/xen/.config` (`CONFIG_COMPAT=y`) | No (hypervisor build config) |
| `CONFIG_HVM` | `y` | `trees/r44/xen/.config` (`CONFIG_HVM=y`) | No (hypervisor build config) |
| `CONFIG_PV32` | off | `trees/r44/xen/.config` (`# CONFIG_PV32 is not set`) | No (hypervisor build config) |
| `CONFIG_XSM` | off (dummy policy) | `trees/r44/xen/.config` (`# CONFIG_XSM is not set`) | No (hypervisor build config) |
| HAP paging (`paging_mode_hap` / `paging_mode_external`) | enabled for HVM and PVH | `tools/libs/light/libxl_create.c:70-72` (`libxl_defbool_setdefault(&c_info->hap, true)`); shadow paging disabled in `xen/.config` | No (toolstack/Xen domain creation) |
| Guest PAE CPUID (`<pae/>`) | enabled for all HVM and PVH qubes | `qubes-core-admin/templates/libvirt/xen.xml:79-80` (`{% if vm.virt_mode != 'pv' %} <pae/>`) | Guest kernel chooses whether to enter 32-bit PAE mode (`CR0.PG=1, CR4.PAE=1, EFER.LME=0`) |
| 32-bit PAE `CR3` offset `0xfe0` | architecturally valid in PAE | `xen/arch/x86/hvm/vmx/vmx.c:1663,4204-4206`; `svm/svm.c:2520-2521`; `hap/guest_walk.c:78` | Yes (guest kernel writes `CR3`) |
| `SCHEDOP_poll` / 32-bit hypercall mode | enabled for all HVM/PVH guests | `xen/arch/x86/hvm/hypercall.c:105-181`, `xen/include/hypercall-defs.c:267` | Yes (guest kernel switches vCPU to 32-bit mode and executes `VMCALL`/`VMMCALL`) |

### Ratings

- `defect: high` — Clear, deterministic out-of-bounds 8-byte read past the mapped guest CR3 page in Xen (`guest_walk_tables_3_levels()` reading `((guest_l3e_t *)top_map)[4]` at `mfn_to_virt(top_mfn) + 0x1000`), caused directly by widening 32-bit `compat->ports` to a 64-bit guest handle without a 4 GiB boundary check in `compat_poll` / `copy_from_user_hvm` combined with `guest_l3_table_offset()` masking by `511` instead of `3` in PAE mode.
- `trigger under Qubes defaults: high` — Reachable by any unprivileged HVM or PVH qube kernel (including default PVH AppVMs and HVM qubes) under stock Qubes OS 4.3 and 4.4 defaults with zero special configuration, no XSM privilege, and only standard guest control of `CR0`/`CR3`/`CR4`/`EFER` and `SCHEDOP_poll`.
